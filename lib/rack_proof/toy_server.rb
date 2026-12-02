# frozen_string_literal: true

require "socket"
require "stringio"
require_relative "probe_app"

module RackProof
  # A small HTTP/1 server used to test the conformance suite, not a reference
  # implementation. It is an ordinary server under test: the harness reaches
  # it only through its socket, and the Lean oracle judges it like any other.
  #
  # Run without a mutation it is meant to conform. Each mutation switches on
  # one deliberate defect of a kind real servers have had. The mutation test
  # asserts that the suite passes the unmutated server and catches every
  # mutant.
  class ToyServer
    MUTATIONS = {
      "ws-before-colon" => "accepts whitespace between a field name and the colon",
      "no-host-check" => "accepts an HTTP/1.1 request without Host",
      "duplicate-host" => "accepts more than one Host field line",
      "last-field-wins" => "keeps only the last of several field lines with the same name",
      "keep-trailing-ows" => "leaves trailing whitespace on field values",
      "drop-query" => "always reports an empty QUERY_STRING",
      "path-includes-query" => "leaves the query in PATH_INFO",
      "decode-path" => "percent-decodes PATH_INFO",
      "http-content-length" => "also sets HTTP_CONTENT_LENGTH",
      "lenient-content-length" => "accepts a Content-Length that is not a number",
      "protocol-always-1.1" => "reports HTTP/1.1 for every request",
      "eager-dispatch" => "invokes the application before the head is complete",
      "split-crlf" => "loses a CR that arrives at the end of a read",
      "control-in-target" => "accepts control octets in the request-target",
      "ignore-bad-field-line" => "silently skips field lines without a colon",
      "missing-version" => "accepts a request line without an HTTP version",
      "upcase-method" => "upcases the request method",
      "absolute-form-raw" => "puts the whole absolute-form target in PATH_INFO",
      "reject-absolute-form" => "rejects a request-target in absolute-form",
      "underscore-collision" => "treats underscores in field names like hyphens",
      "unfold-without-space" => "joins folded field lines with nothing between them",
      "keep-nul" => "leaves NUL octets in field values",
      "short-body" => "loses the last octet of a request body",
      "raw-chunked-body" => "delivers a chunked body without decoding it",
      "content-length-over-chunked" => "frames by Content-Length when Transfer-Encoding is also present",
      "ignore-transfer-coding" => "treats a request whose final transfer coding is not chunked as having no body",
      "ignore-connection-close" => "keeps the connection open after a request with Connection: close",
      "http10-keep-open" => "keeps an HTTP/1.0 connection open without keep-alive",
      "head-body" => "sends the application's body in response to HEAD",
      "chunked-to-http10" => "answers HTTP/1.0 requests with a chunked response",
      "length-in-204" => "sends Content-Length: 0 in 204 responses",
      "unread-body-desync" => "does not skip a body the application left unread",
      "lenient-chunk-line" => "accepts whitespace after a chunk size",
      "merge-trailers" => "merges trailer fields into the environment",
      "host-not-validated" => "accepts any Host value",
      "chunk-size-wrap" => "reads chunk sizes modulo 2^32",
      "truncated-body" => "hands the application a body that never fully arrived",
      "host-header-over-target" => "puts the Host field, not the absolute-form authority, in HTTP_HOST",
      "frozen-env" => "hands the application a frozen environment",
      "no-rack-errors" => "provides no rack.errors",
      "input-eof-empty" => "returns an empty string, not nil, from rack.input.read(1) at end of input",
      "text-input" => "gives rack.input a UTF-8 external encoding",
      "scheme-from-target" => "copies the scheme of an absolute-form target into rack.url_scheme as written",
      "naive-host-split" => "splits Host at its first colon into SERVER_NAME and SERVER_PORT",
      "protocol-string" => "sets rack.protocol to the Upgrade field as a String",
      "uncallable-hijack" => "sets rack.hijack to an object that does not respond to call",
      "connect-length" => "keeps Content-Length in a 2xx response to CONNECT",
      "deliver-asterisk" => "delivers a GET request for *",
      "connect-any-port" => "delivers a CONNECT request whose port is empty",
      "expect-400" => "refuses an unknown expectation with 400 rather than 417",
      "accept-empty-host" => "delivers an http URI target whose host is empty",
      "accept-https-target" => "delivers an https target received over plain TCP",
      "strict-list" => "rejects empty elements in Transfer-Encoding",
      "connect-keep-open" => "keeps the connection open after a CONNECT the application refuses",
      "carry-fields" => "keeps the previous request's header variables on a persistent connection",
      "content-length-zero" => "sets CONTENT_LENGTH to 0 for a request without a body",
      "upgrade-in-1.0" => "honors Upgrade in an HTTP/1.0 request",
      "symbol-cgi-value" => "sets a CGI variable to a Symbol",
      "undotted-key" => "adds a REQUEST_URI key of its own",
      "bad-logger" => "sets rack.logger to an object without logging methods",
      "loose-ipv6" => "accepts any hexadecimal digits, colons and dots in brackets as a Host",
      "deliver-userinfo" => "delivers an absolute-form target with userinfo",
      "deliver-chunked-params" => "delivers a chunked body whose coding has parameters",
      "strict-http10-line" => "rejects an HTTP/1.0 request line with extra whitespace",
      "unknown-coding-400" => "refuses an unknown transfer coding with 400 rather than 501",
      "short-request-line" => "refuses request lines longer than 1024 octets",
    }.freeze

    # A rack.input whose read(length) at end of input wrongly returns "".
    class EmptyAtEofInput < StringIO
      def read(length = nil, buffer = nil)
        result = super
        length && result.nil? ? +"" : result
      end
    end

    TCHAR = "!#$%&'*+\\-.^_`|~0-9A-Za-z"
    TOKEN = /\A[#{TCHAR}]+\z/n
    REG_NAME = /\A(?:[A-Za-z0-9\-._~!$&'()*+,;=]|%\h\h)*\z/n
    BadRequest = Class.new(StandardError)
    NotImplemented = Class.new(StandardError)
    Closed = Class.new(StandardError)

    def initialize(port:, mutation: nil, app: ProbeApp.new)
      @port = port
      @mutation = mutation
      @app = app
    end

    def mutant?(name) = @mutation == name

    def run
      server = TCPServer.new("127.0.0.1", @port)
      loop do
        client = server.accept
        Thread.new(client) do |c|
          serve(c)
        rescue StandardError
          nil
        ensure
          c.close unless c.closed?
        end
      end
    end

    # Serve requests on one connection until it must close.
    def serve(client)
      @buffer = String.new(encoding: Encoding::BINARY)
      @previous_http = {}
      loop do
        @buffer = @buffer.sub(/\A(?:\r\n)+/n, "") # RFC 9112 §2.2: ignore empty lines before a request
        head = read_head(client) or return
        keep = handle(client, head)
        return unless keep
      end
    rescue BadRequest
      client.write("HTTP/1.1 400 Bad Request\r\ncontent-length: 0\r\nconnection: close\r\n\r\n")
    rescue NotImplemented
      client.write("HTTP/1.1 501 Not Implemented\r\ncontent-length: 0\r\nconnection: close\r\n\r\n")
    rescue Closed
      nil
    end

    # Handle one request. Returns whether the connection may stay open.
    def handle(client, head)
      @authority = nil
      @scheme = nil
      env, framing = parse(head)
      body = read_body(client, env, framing)
      body = body.byteslice(0, [body.bytesize - 1, 0].max) if mutant?("short-body")
      env["rack.input"] = input_for(body)
      env["CONTENT_LENGTH"] = body.bytesize.to_s if framing[:chunked] && !mutant?("raw-chunked-body")
      env = @previous_http.merge(env) if mutant?("carry-fields")
      @previous_http = env.select { |k, _| k.start_with?("HTTP_") }
      env.freeze if mutant?("frozen-env")
      status, headers, response_body = @app.call(env)
      # A defective server that leaves an unread body in the stream.
      @buffer = body + @buffer if mutant?("unread-body-desync") && env["rack.input"].pos.zero? && !framing[:chunked]
      persist = persistent?(env, framing)
      # A refused CONNECT may be followed by tunnel octets (RFC 9931 §8).
      persist = false if env["REQUEST_METHOD"] == "CONNECT" && !status.between?(200, 299) && !mutant?("connect-keep-open")
      write_response(client, env, status, headers, response_body, persist)
      persist
    end

    def input_for(body)
      return EmptyAtEofInput.new(body) if mutant?("input-eof-empty")
      return StringIO.new(body.dup.force_encoding(Encoding::UTF_8)) if mutant?("text-input")

      StringIO.new(body)
    end

    def persistent?(env, framing)
      options = env["HTTP_CONNECTION"].to_s.downcase.split(",").map(&:strip)
      return true if mutant?("ignore-connection-close") && options.include?("close")
      return false if options.include?("close") || framing[:close]
      return true if mutant?("http10-keep-open")

      env["SERVER_PROTOCOL"] != "HTTP/1.0" || options.include?("keep-alive")
    end

    def write_response(client, env, status, headers, response_body, persist)
      content = String.new(encoding: Encoding::BINARY)
      response_body.each { |part| content << part.b }
      response_body.close if response_body.respond_to?(:close)
      head_request = env["REQUEST_METHOD"] == "HEAD"
      no_content = head_request || status == 204 || status == 304 || status < 200
      http10 = env["SERVER_PROTOCOL"] == "HTTP/1.0"
      connect_ok = env["REQUEST_METHOD"] == "CONNECT" && status.between?(200, 299) && !mutant?("connect-length")
      headers = headers.reject { |name, _| %w[content-length transfer-encoding].include?(name.downcase) } if connect_ok
      no_content ||= connect_ok
      lines = headers.flat_map { |name, value| Array(value).map { |v| "#{name}: #{v}\r\n" } }.join
      framing = ""
      if status == 204 && mutant?("length-in-204")
        framing = "content-length: 0\r\n"
      elsif !no_content && !headers.keys.any? { |k| k.casecmp?("content-length") }
        if http10 && !mutant?("chunked-to-http10")
          persist = false
        else
          framing = "transfer-encoding: chunked\r\n"
          content = "#{content.bytesize.to_s(16)}\r\n#{content}\r\n0\r\n\r\n".b unless content.empty?
          content = "0\r\n\r\n".b if content.empty?
        end
      end
      connection = persist ? (http10 ? "connection: keep-alive\r\n" : "") : "connection: close\r\n"
      payload = no_content && !(head_request && mutant?("head-body")) ? "" : content
      client.write("HTTP/1.1 #{status} OK\r\n#{lines}#{framing}#{connection}\r\n#{payload}")
    end

    # Read up to the end of the next head. Returns the head, or nil if the
    # client goes away or stalls first.
    def read_head(client)
      until (index = @buffer.index("\r\n\r\n"))
        unless client.wait_readable(mutant?("eager-dispatch") ? 0.05 : 10)
          return eager_head
        end

        chunk = read_more(client) or return nil
        @buffer.chomp!("\r") if mutant?("split-crlf")
        @buffer << chunk
        raise BadRequest if @buffer.bytesize > 65_536
      end
      head = @buffer.byteslice(0, index)
      @buffer = @buffer.byteslice(index + 4..)
      head
    end

    def eager_head
      return nil unless mutant?("eager-dispatch")

      index = @buffer.rindex("\r\n")
      return nil unless index

      head = @buffer.byteslice(0, index)
      @buffer = "".b
      head
    end

    def read_more(client)
      client.read_nonblock(65_536)
    rescue IO::WaitReadable
      ""
    rescue EOFError, SystemCallError
      nil
    end

    # Make sure at least +n+ octets are buffered; raise Closed if the client
    # goes away first.
    def fill(client, n)
      while @buffer.bytesize < n
        raise Closed unless client.wait_readable(10)

        chunk = read_more(client)
        raise Closed if chunk.nil?

        @buffer << chunk
      end
    end

    # Read the request body. The octets of the body are removed from the
    # buffer, so the next request starts after it.
    def read_body(client, env, framing)
      if framing[:chunked]
        mutant?("raw-chunked-body") ? raw_chunked(client) : dechunk(client, env)
      else
        length = framing[:length]
        if mutant?("truncated-body")
          client.wait_readable(0.3)
          @buffer << (read_more(client) || "")
          length = [length, @buffer.bytesize].min
        end
        fill(client, length)
        body = @buffer.byteslice(0, length)
        @buffer = @buffer.byteslice(length..)
        body
      end
    end

    def chunk_line(client)
      until (index = @buffer.index("\r\n"))
        raise BadRequest if @buffer.include?("\n")

        fill(client, @buffer.bytesize + 1)
      end
      line = @buffer.byteslice(0, index)
      @buffer = @buffer.byteslice(index + 2..)
      raise BadRequest if line.match?(/[\r\n]/n)

      line
    end

    CHUNK_EXT = /\A(?:[ \t]*;[ \t]*[#{TCHAR}]+(?:[ \t]*=[ \t]*(?:[#{TCHAR}]+|"(?:[^"\\\x00-\x08\x0a-\x1f\x7f]|\\[\t \x21-\x7e\x80-\xff])*"))?)*\z/n

    def dechunk(client, env)
      out = String.new(encoding: Encoding::BINARY)
      loop do
        line = chunk_line(client)
        line = line.rstrip if mutant?("lenient-chunk-line")
        size_text = line[/\A\h+/n]
        raise BadRequest unless size_text && line.byteslice(size_text.bytesize..).match?(CHUNK_EXT)

        size = size_text.to_i(16)
        size %= 2**32 if mutant?("chunk-size-wrap")
        if size.zero?
          trailers(client, env)
          return out
        end
        fill(client, size + 2)
        raise BadRequest unless @buffer.byteslice(size, 2) == "\r\n"

        out << @buffer.byteslice(0, size)
        @buffer = @buffer.byteslice(size + 2..)
      end
    end

    def trailers(client, env)
      loop do
        line = chunk_line(client)
        return if line.empty?

        name, value = line.split(":", 2)
        raise BadRequest unless value && name.match?(TOKEN)

        env["HTTP_#{name.upcase.tr("-", "_")}"] = value.strip if mutant?("merge-trailers")
      end
    end

    def raw_chunked(client)
      start = String.new(encoding: Encoding::BINARY)
      loop do
        index = @buffer.index("0\r\n\r\n")
        if index && (index.zero? || @buffer.byteslice(index - 2, 2) == "\r\n")
          start << @buffer.byteslice(0, index + 5)
          @buffer = @buffer.byteslice(index + 5..)
          return start
        end
        fill(client, @buffer.bytesize + 1)
      end
    end

    def parse(head)
      raise BadRequest if head.match?(/\r(?!\n)|(?<!\r)\n/n)

      request_line, *field_lines = head.split("\r\n", -1)
      raise BadRequest if mutant?("short-request-line") && request_line.to_s.bytesize > 1024
      method, target, minor = parse_request_line(request_line.to_s)
      fields = parse_fields(unfold(field_lines))
      raise BadRequest if mutant?("expect-400") && fields.any? { |n, v| n == "expect" && !v.casecmp?("100-continue") }
      framing = check_fields(fields, minor)
      [build_env(method, target, minor, fields), framing]
    end

    def unfold(lines)
      return lines unless mutant?("unfold-without-space")

      lines.each_with_object([]) do |line, out|
        line.match?(/\A[ \t]/n) && !out.empty? ? out.last << line.sub(/\A[ \t]+/n, "") : out << line.dup
      end
    end

    def parse_request_line(line)
      if mutant?("missing-version") && (m = line.match(/\A([#{TCHAR}]+) ([^ ]+)\z/n))
        return [m[1], m[2], "1"]
      end

      m = line.match(%r{\A([#{TCHAR}]+) ([^ ]+) HTTP/1\.(\d)\z}n)
      # RFC 1945 Appendix B: be tolerant of whitespace in an HTTP/1.0 request line.
      m ||= line.match(%r{\A[ \t\v\f]*([#{TCHAR}]+)[ \t\v\f]+([^ \t\v\f]+)[ \t\v\f]+HTTP/1\.(0)[ \t\v\f]*\z}n) unless mutant?("strict-http10-line")
      raise BadRequest unless m
      method, target, minor = m.captures
      minor = "1" if minor.to_i > 1
      raise BadRequest if target.match?(/[\x00-\x20\x7f]/n) && !mutant?("control-in-target")
      raise BadRequest if target.include?("#")

      if (absolute = target.match(%r{\A(https?)://([^/?@]*@)?([^/?]+)(.*)\z}in))
        raise BadRequest if mutant?("reject-absolute-form")
        raise BadRequest if absolute[3].start_with?(":") && !mutant?("accept-empty-host")
        raise BadRequest if absolute[1].casecmp?("https") && !mutant?("accept-https-target")
        raise BadRequest if absolute[2] && !mutant?("deliver-userinfo")

        absolute = [absolute[1], absolute[3], absolute[4]]

        @scheme = absolute[0] if mutant?("scheme-from-target")
        @authority = absolute[1]
        path = absolute[2]
        target = path.start_with?("/") ? path : "/#{path}" unless mutant?("absolute-form-raw")
      elsif target == "*"
        raise BadRequest unless method == "OPTIONS" || mutant?("deliver-asterisk")
      elsif method == "CONNECT"
        raise BadRequest unless target.match?(mutant?("connect-any-port") ? /\A[A-Za-z0-9.\-]+:\d*\z/n : /\A[A-Za-z0-9.\-]+:\d+\z/n)
      else
        raise BadRequest unless target.start_with?("/")
      end
      raise BadRequest if target.match?(/%(?!\h\h)/n)

      method = method.upcase if mutant?("upcase-method")
      [method, target, minor]
    end

    def parse_fields(lines)
      lines.filter_map do |line|
        name, value = line.split(":", 2)
        if value.nil?
          next if mutant?("ignore-bad-field-line")

          raise BadRequest
        end
        name = name.sub(/[ \t]+\z/, "") if mutant?("ws-before-colon")
        raise BadRequest unless name.match?(TOKEN)
        raise BadRequest if name.include?("_") && !mutant?("underscore-collision")
        raise BadRequest if value.match?(mutant?("keep-nul") ? /[\x01-\x08\x0a-\x1f\x7f]/n : /[\x00-\x08\x0a-\x1f\x7f]/n)

        value = value.sub(/\A[ \t]+/n, "")
        value = value.sub(/[ \t]+\z/n, "") unless mutant?("keep-trailing-ows")
        [name.downcase, value]
      end
    end

    # Validate Host and the framing fields. Returns the body framing.
    def check_fields(fields, minor)
      hosts = fields.select { |name, _| name == "host" }.map(&:last)
      raise BadRequest if hosts.length > 1 && !mutant?("duplicate-host")
      raise BadRequest if hosts.empty? && minor == "1" && !mutant?("no-host-check")
      raise BadRequest if hosts.length == 1 && !valid_host?(hosts.first) && !mutant?("host-not-validated")

      lengths = fields.select { |name, _| name == "content-length" }.map(&:last)
      codings = fields.select { |name, _| name == "transfer-encoding" }.map(&:last)
      unless mutant?("lenient-content-length")
        raise BadRequest if lengths.length > 1 || !lengths.all? { |v| v.match?(/\A[0-9]+\z/) }
      end
      if codings.empty? || (mutant?("content-length-over-chunked") && !lengths.empty?)
        return { chunked: false, length: lengths.first.to_i, close: false }
      end
      return { chunked: false, length: 0, close: false } if mutant?("ignore-transfer-coding") && codings.map(&:downcase) != ["chunked"] && minor == "1"
      members = codings.flat_map { |c| c.split(",", -1) }.map(&:strip)
      raise BadRequest if mutant?("strict-list") && members.any?(&:empty?)

      members = members.reject(&:empty?)
      names = members.map { |m| m[/\A[#{TCHAR}]*/n].downcase }
      raise BadRequest unless names.last == "chunked" && minor == "1" && lengths.empty?
      raise BadRequest if !members.last.match?(TOKEN) && !mutant?("deliver-chunked-params")
      raise(mutant?("unknown-coding-400") ? BadRequest : NotImplemented) if names.length > 1

      { chunked: true, length: nil, close: false }
    end

    H16 = /\A\h{1,4}\z/n
    DEC_OCTET = /\A(?:25[0-5]|2[0-4]\d|1\d\d|[1-9]?\d)\z/n

    # IPv6address or IPvFuture (RFC 3986 §3.2.2).
    def ip_literal?(inner)
      return inner.match?(/\A[vV]\h+\.[A-Za-z0-9\-._~!$&'()*+,;=:]+\z/n) if inner.match?(/\A[vV]/n)

      left, right, extra = inner.split("::", -1)
      return false if extra

      pieces = lambda do |part, last|
        return 0 if part.nil? || part.empty?

        groups = part.split(":", -1)
        tail = groups.last
        ipv4 = last && tail.include?(".") && tail.split(".", -1).then { |o| o.length == 4 && o.all? { |x| x.match?(DEC_OCTET) } }
        return nil unless groups[0...-1].all? { |g| g.match?(H16) } && (ipv4 || tail.match?(H16))

        groups.length + (ipv4 ? 1 : 0)
      end
      if right.nil?
        pieces.call(left, true) == 8
      else
        a = pieces.call(left, false)
        b = pieces.call(right, true)
        !a.nil? && !b.nil? && a + b <= 7
      end
    end

    def valid_host?(value)
      if value.start_with?("[")
        return value.match?(/\A\[[0-9A-Fa-f:.]+\](?::\d*)?\z/n) if mutant?("loose-ipv6")

        m = value.match(/\A\[([^\]]*)\](?::\d*)?\z/n)
        !m.nil? && ip_literal?(m[1])
      else
        host, port = value.split(":", 2)
        host.to_s.match?(REG_NAME) && (port.nil? || port.match?(/\A\d*\z/))
      end
    end

    def build_env(method, target, minor, fields)
      path, query = target.split("?", 2)
      path = target if mutant?("path-includes-query")
      path = path.gsub(/%([0-9a-fA-F]{2})/n) { [Regexp.last_match(1)].pack("H2") } if mutant?("decode-path")
      env = {
        "REQUEST_METHOD" => method,
        "SCRIPT_NAME" => "",
        "PATH_INFO" => path,
        "QUERY_STRING" => mutant?("drop-query") ? "" : query.to_s,
        "SERVER_NAME" => "127.0.0.1",
        "SERVER_PORT" => @port.to_s,
        "SERVER_PROTOCOL" => mutant?("protocol-always-1.1") ? "HTTP/1.1" : "HTTP/1.#{minor}",
        "rack.url_scheme" => @scheme || "http"
      }
      env["CONTENT_LENGTH"] = "0" if mutant?("content-length-zero") && fields.none? { |n, _| %w[content-length transfer-encoding].include?(n) }
      env["GATEWAY_INTERFACE"] = :"CGI/1.1" if mutant?("symbol-cgi-value")
      env["REQUEST_URI"] = target if mutant?("undotted-key")
      env["rack.logger"] = Object.new if mutant?("bad-logger")
      fields.each do |name, value|
        key = name.upcase.tr("-", "_")
        next if key == "CONTENT_LENGTH" && env.key?("CONTENT_LENGTH") && !mutant?("lenient-content-length")

        env["HTTP_CONTENT_LENGTH"] = value if key == "CONTENT_LENGTH" && mutant?("http-content-length")
        key = "HTTP_#{key}" unless %w[CONTENT_TYPE CONTENT_LENGTH].include?(key)
        env[key] = env.key?(key) && !mutant?("last-field-wins") ? "#{env[key]},#{value}" : value
      end
      env["HTTP_HOST"] = @authority if @authority && !mutant?("host-header-over-target")
      env["rack.errors"] = $stderr unless mutant?("no-rack-errors")
      if (upgrade = env["HTTP_UPGRADE"]) && (minor == "1" || mutant?("upgrade-in-1.0"))
        tokens = upgrade.split(",").map(&:strip).reject(&:empty?)
        env["rack.protocol"] = mutant?("protocol-string") ? upgrade : tokens
      end
      env["rack.hijack"] = Object.new if mutant?("uncallable-hijack")
      if mutant?("naive-host-split") && (host = env["HTTP_HOST"])
        env["SERVER_NAME"], env["SERVER_PORT"] = host.split(":", 2)
        env.delete("SERVER_PORT") if env["SERVER_PORT"].nil?
      end
      env
    end
  end
end

if $PROGRAM_NAME == __FILE__
  port = ARGV[ARGV.index("--port") + 1].to_i
  mutation = (i = ARGV.index("--mutation")) && ARGV[i + 1]
  RackProof::ToyServer.new(port: port, mutation: mutation).run
end
