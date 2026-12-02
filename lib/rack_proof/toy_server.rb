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
      "ignore-transfer-coding" => "treats a request whose final transfer coding is not chunked as having no body"
    }.freeze

    TCHAR = "!#$%&'*+\\-.^_`|~0-9A-Za-z"
    TOKEN = /\A[#{TCHAR}]+\z/n
    BadRequest = Class.new(StandardError)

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
        begin
          serve(client)
        rescue StandardError
          nil
        ensure
          client.close unless client.closed?
        end
      end
    end

    def serve(client)
      head, rest = read_head(client)
      return unless head

      env = parse(head)
      body = read_body(client, env, rest) or return
      body = body.byteslice(0, [body.bytesize - 1, 0].max) if mutant?("short-body")
      env["rack.input"] = StringIO.new(body)
      env["CONTENT_LENGTH"] = body.bytesize.to_s if env.delete("toy.chunked")
      status, headers, response_body = @app.call(env)
      chunks = []
      response_body.each { |part| chunks << part }
      payload = env["REQUEST_METHOD"] == "HEAD" ? "" : chunks.join
      lines = headers.map { |name, value| "#{name}: #{value}\r\n" }.join
      client.write("HTTP/1.1 #{status} OK\r\n#{lines}connection: close\r\n\r\n#{payload}")
    rescue BadRequest
      client.write("HTTP/1.1 400 Bad Request\r\ncontent-length: 0\r\nconnection: close\r\n\r\n")
    end

    # Read up to the end of the head. Returns the head and whatever arrived
    # after it, or nil if the client goes away or stalls first.
    def read_head(client)
      buffer = String.new(encoding: Encoding::BINARY)
      until (index = buffer.index("\r\n\r\n"))
        unless client.wait_readable(mutant?("eager-dispatch") ? 0.05 : 10)
          return eager_head(buffer)
        end

        begin
          chunk = client.read_nonblock(65_536)
        rescue EOFError, SystemCallError
          return nil
        end
        buffer.chomp!("\r") if mutant?("split-crlf")
        buffer << chunk
        return nil if buffer.bytesize > 65_536
      end
      [buffer.byteslice(0, index), buffer.byteslice(index + 4..)]
    end

    def eager_head(buffer)
      return nil unless mutant?("eager-dispatch")

      index = buffer.rindex("\r\n")
      index && [buffer.byteslice(0, index), "".b]
    end

    # Read the request body, given what already arrived after the head.
    def read_body(client, env, buffer)
      if env["toy.chunked"] && !mutant?("content-length-over-chunked")
        loop do
          decoded = dechunk(buffer)
          return mutant?("raw-chunked-body") ? buffer : decoded if decoded
          return nil unless more(client, buffer)
        end
      end
      length = env["CONTENT_LENGTH"].to_i
      (return nil unless more(client, buffer)) while buffer.bytesize < length
      buffer.byteslice(0, length)
    end

    def more(client, buffer)
      return false unless client.wait_readable(10)

      buffer << client.read_nonblock(65_536)
      true
    rescue EOFError, SystemCallError
      false
    end

    # The content of a complete chunked body, or nil if it is not complete.
    def dechunk(data)
      out = String.new(encoding: Encoding::BINARY)
      at = 0
      loop do
        line_end = data.index("\r\n", at) or return nil
        raise BadRequest unless (m = data.byteslice(at, line_end - at).match(/\A(\h+)(;.*)?\z/n))

        size = m[1].to_i(16)
        at = line_end + 2
        return data.index("\r\n\r\n", at - 2) && out if size.zero?
        return nil if data.bytesize < at + size + 2
        raise BadRequest unless data.byteslice(at + size, 2) == "\r\n"

        out << data.byteslice(at, size)
        at += size + 2
      end
    end

    def parse(head)
      raise BadRequest if head.match?(/\r(?!\n)|(?<!\r)\n/n)

      request_line, *field_lines = head.split("\r\n", -1)
      method, target, minor = parse_request_line(request_line.to_s)
      fields = parse_fields(unfold(field_lines))
      chunked = check_fields(fields, minor)
      env = build_env(method, target, minor, fields)
      env["toy.chunked"] = true if chunked
      env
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

      m = line.match(%r{\A([#{TCHAR}]+) ([^ ]+) HTTP/1\.([01])\z}n) or raise BadRequest
      method, target, minor = m.captures
      raise BadRequest if target.match?(/[\x00-\x20\x7f]/n) && !mutant?("control-in-target")

      if (absolute = target.match(%r{\Ahttps?://[^/?]+(.*)\z}in))
        raise BadRequest if mutant?("reject-absolute-form")

        target = absolute[1].start_with?("/") ? absolute[1] : "/#{absolute[1]}" unless mutant?("absolute-form-raw")
      else
        raise BadRequest unless target.start_with?("/")
      end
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

    # Validate Host and the framing fields. Returns whether the body is chunked.
    def check_fields(fields, minor)
      hosts = fields.count { |name, _| name == "host" }
      raise BadRequest if hosts > 1 && !mutant?("duplicate-host")
      raise BadRequest if hosts.zero? && minor == "1" && !mutant?("no-host-check")

      lengths = fields.select { |name, _| name == "content-length" }.map(&:last)
      codings = fields.select { |name, _| name == "transfer-encoding" }.map(&:last)
      unless mutant?("lenient-content-length")
        raise BadRequest if lengths.length > 1 || !lengths.all? { |v| v.match?(/\A[0-9]+\z/) }
      end
      return false if codings.empty?
      return true if mutant?("content-length-over-chunked") && !lengths.empty?
      return false if mutant?("ignore-transfer-coding") && codings != ["chunked"] && minor == "1"
      raise BadRequest unless codings.map(&:downcase) == ["chunked"] && minor == "1" && lengths.empty?

      true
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
        "SERVER_PROTOCOL" => mutant?("protocol-always-1.1") ? "HTTP/1.1" : "HTTP/1.#{minor}"
      }
      fields.each do |name, value|
        key = name.upcase.tr("-", "_")
        next if key == "CONTENT_LENGTH" && env.key?("CONTENT_LENGTH") && !mutant?("lenient-content-length")
        env["HTTP_CONTENT_LENGTH"] = value if key == "CONTENT_LENGTH" && mutant?("http-content-length")
        key = "HTTP_#{key}" unless %w[CONTENT_TYPE CONTENT_LENGTH].include?(key)
        env[key] = env.key?(key) && !mutant?("last-field-wins") ? "#{env[key]},#{value}" : value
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
