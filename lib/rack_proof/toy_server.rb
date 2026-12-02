# frozen_string_literal: true

require "socket"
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
      "missing-version" => "accepts a request line without an HTTP version"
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
      head = read_head(client) or return
      env = parse(head)
      status, headers, body = @app.call(env)
      chunks = []
      body.each { |part| chunks << part }
      payload = env["REQUEST_METHOD"] == "HEAD" ? "" : chunks.join
      lines = headers.map { |name, value| "#{name}: #{value}\r\n" }.join
      client.write("HTTP/1.1 #{status} OK\r\n#{lines}connection: close\r\n\r\n#{payload}")
    rescue BadRequest
      client.write("HTTP/1.1 400 Bad Request\r\ncontent-length: 0\r\nconnection: close\r\n\r\n")
    end

    # Read up to the end of the head. Returns nil if the client goes away or
    # stalls first.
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
      buffer.byteslice(0, index)
    end

    def eager_head(buffer)
      return nil unless mutant?("eager-dispatch")

      index = buffer.rindex("\r\n")
      index && buffer.byteslice(0, index)
    end

    def parse(head)
      raise BadRequest if head.match?(/\r(?!\n)|(?<!\r)\n/n)

      request_line, *field_lines = head.split("\r\n", -1)
      method, target, minor = parse_request_line(request_line.to_s)
      fields = parse_fields(field_lines)
      check_fields(fields, minor)
      build_env(method, target, minor, fields)
    end

    def parse_request_line(line)
      if mutant?("missing-version") && (m = line.match(/\A([#{TCHAR}]+) ([^ ]+)\z/n))
        return [m[1], m[2], "1"]
      end

      m = line.match(%r{\A([#{TCHAR}]+) ([^ ]+) HTTP/1\.([01])\z}n) or raise BadRequest
      method, target, minor = m.captures
      raise BadRequest unless target.start_with?("/")
      raise BadRequest if target.match?(/[\x00-\x20\x7f]/n) && !mutant?("control-in-target")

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
        raise BadRequest if value.match?(/[\x00-\x08\x0a-\x1f\x7f]/n)

        value = value.sub(/\A[ \t]+/n, "")
        value = value.sub(/[ \t]+\z/n, "") unless mutant?("keep-trailing-ows")
        [name.downcase, value]
      end
    end

    def check_fields(fields, minor)
      hosts = fields.count { |name, _| name == "host" }
      raise BadRequest if hosts > 1 && !mutant?("duplicate-host")
      raise BadRequest if hosts.zero? && minor == "1" && !mutant?("no-host-check")

      lengths = fields.select { |name, _| name == "content-length" }.map(&:last)
      return if mutant?("lenient-content-length")
      raise BadRequest unless lengths.all? { |v| v.match?(/\A[0-9]+\z/) }
      raise BadRequest if lengths.map(&:to_i).uniq.length > 1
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
