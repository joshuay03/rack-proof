# frozen_string_literal: true

require "json"
require "securerandom"

module RackProof
  # The controlled Rack application the server under test is asked to run.
  #
  # It records what it observes for every invocation — the string-valued
  # entries of the Rack environment and the whole request body, hex-encoded so
  # that nothing is lost — in a line appended to the file named by
  # RACK_PROOF_LOG. The record is also its default response body. The file
  # lets the harness tell "the application was not invoked" from "the response
  # did not arrive", and covers responses that carry no body. The record is
  # written only after the body has been read in full, so a request whose body
  # never completes leaves no record.
  #
  # If the file named by RACK_PROOF_RESPOND exists, it holds the response to
  # return instead: {"status", "headers": [[hex name, hex value]], "body": hex
  # or null, "reads_body": bool}. Repeated header names become an Array value,
  # as the Rack specification provides for several field lines.
  #
  # This file depends only on the standard library so that any server can load
  # it. The server needs no modification.
  class ProbeApp
    SYNC_PREFIX = "/__rack_proof__/"

    # Bodies the probe application can return instead of an Array, each
    # recording which of its methods the server calls. When the server is
    # done with a body it reports the calls in a late record, which the
    # harness merges into the invocation's facts.
    class RecordingBody
      def initialize(content, late)
        @content = content
        @late = late
        @calls = []
      end

      def close
        record("close")
      end

      private

      # Every call is reported, so one made after close is seen too; the
      # last report wins.
      def record(call)
        @calls << call
        @late.call("body.calls" => @calls.join(","))
      end
    end

    # An Enumerable Body (each and close, no to_ary).
    class EnumerableBody < RecordingBody
      def each
        record("each")
        yield @content unless @content.empty?
      end
    end

    # A body that responds to both each and call: the server must use each.
    class EachAndCallBody < EnumerableBody
      def call(stream)
        record("call")
        stream.write(@content)
        stream.close
      end
    end

    STREAM_METHODS = %w[<< close close_read close_write closed? flush read write].freeze

    # A Streaming Body: call(stream) and close, no each.
    class StreamingBody < RecordingBody
      def call(*args)
        record("call")
        stream = args.first
        @late.call("call.args" => args.length.to_s,
                   "stream.responds" => STREAM_METHODS.select { |m| stream.respond_to?(m) }.join(","))
        # Half with <<, half with write: both must reach the client.
        half = @content.bytesize / 2
        stream << @content.byteslice(0, half) if half.positive?
        stream.write(@content.byteslice(half..)) unless @content.byteslice(half..).empty?
        stream.close
      end
    end

    # The octets a hijacking application writes itself: a whole response.
    def self.hijack_octets(status, headers, content)
      lines = headers.map { |name, value| "#{name}: #{value}\r\n" }.join
      "HTTP/1.1 #{status} Hijacked\r\n#{lines}content-length: #{content.bytesize}\r\nconnection: close\r\n\r\n".b + content.b
    end

    def initialize(log_path = ENV.fetch("RACK_PROOF_LOG"), respond_path = ENV["RACK_PROOF_RESPOND"])
      @log_path = log_path
      @respond_path = respond_path
    end

    def call(env)
      directive = load_directive(env)
      id = SecureRandom.hex(8)
      # Facts known only later (how the server used the body, whether it
      # called back) go into a late record the harness merges by id.
      late = ->(more) { append("late" => id, "facts" => more.transform_values { |v| v.b.unpack1("H*") }) }
      facts = facts_before(env)
      kind = directive&.fetch("body_kind", "array") || "array"
      hijack = kind.start_with?("hijack") && env["rack.hijack?"] && env["rack.hijack"].respond_to?(:call)
      facts["hijack"] = hijack ? kind.delete_prefix("hijack_") : "unsupported" if kind.start_with?("hijack")
      protocol = directive && directive["protocol"] && [directive["protocol"]].pack("H*")
      offered = protocol && Array(env["rack.protocol"]).any? { |p| p.to_s.casecmp?(protocol) }
      facts["protocol"] = offered ? "offered" : "not-offered" if protocol
      if directive&.fetch("response_finished", false) && (finished = env["rack.response_finished"]).is_a?(Array)
        calls = 0
        # Offered: the fact says no call yet until the server calls back.
        facts["response_finished"] = "0:0"
        finished << ->(*args) { calls += 1; late.call("response_finished" => "#{calls}:#{args.length}") }
      end
      reads = !(directive && !directive["reads_body"])
      body = reads ? env["rack.input"]&.read.to_s : ""
      facts.merge!(facts_at_eof(env["rack.input"])) if reads && env.key?("rack.input")
      # The environment as it stands once the body has been read: a server
      # that adds trailer fields to it while the body is read is caught.
      observed = env.each_with_object({}) do |(key, value), out|
        out[key] = value.b.unpack1("H*") if key.is_a?(String) && value.is_a?(String)
      end
      record = JSON.generate("id" => id, "env" => observed, "body" => body.b.unpack1("H*"),
                             "facts" => facts.transform_values { |v| v.b.unpack1("H*") })
      File.open(@log_path, File::WRONLY | File::APPEND | File::CREAT) { |f| f.syswrite("#{record}\n") }
      return [200, { "content-type" => "application/json", "content-length" => record.bytesize.to_s }, [record]] unless directive

      # Early hints go through the server, one call per field list, before
      # the response (Rack SPEC, rack.early_hints).
      if (hints = directive["early_hints"]) && env["rack.early_hints"].respond_to?(:call)
        hints.each do |fields|
          env["rack.early_hints"].call(fields.to_h { |name, value| [[name].pack("H*"), [value].pack("H*")] })
        end
      end
      headers = {}
      directive.fetch("headers").each do |name, value|
        name = [name].pack("H*")
        value = [value].pack("H*")
        headers[name] = headers.key?(name) ? Array(headers[name]) + [value] : value
      end
      content = directive["body"] ? [directive["body"]].pack("H*") : record
      status = directive.fetch("status")
      if hijack && kind == "hijack_full"
        io = env["rack.hijack"].call
        io.write(ProbeApp.hijack_octets(status, headers, content))
        io.flush if io.respond_to?(:flush)
        io.close
        return [status, {}, []]
      end
      if hijack && kind == "hijack_partial"
        headers["rack.hijack"] = lambda do |io|
          io.write(content)
          io.flush if io.respond_to?(:flush)
          io.close
        end
        return [status, headers, ["the body a server must ignore"]]
      end
      if offered
        headers["rack.protocol"] = protocol
        return [status, headers, StreamingBody.new("".b, late)]
      end
      body = case kind
             when "enumerable" then EnumerableBody.new(content, late)
             when "each_and_call" then EachAndCallBody.new(content, late)
             when "streaming" then StreamingBody.new(content, late)
             else content.empty? ? [] : [content]
             end
      [status, headers, body]
    end

    def append(record)
      File.open(@log_path, File::WRONLY | File::APPEND | File::CREAT) { |f| f.syswrite("#{JSON.generate(record)}\n") }
    end

    private

    # What the Rack specification says about the environment beyond its
    # string values, reported as strings for the oracle to judge.
    def facts_before(env)
      facts = {
        "env.hash" => env.is_a?(Hash).to_s,
        "env.frozen" => env.frozen?.to_s,
        "env.string_keys" => env.keys.all?(String).to_s,
        "cgi.binary" => env.all? { |k, v| !k.is_a?(String) || k.include?(".") || !v.is_a?(String) || v.ascii_only? || v.encoding == Encoding::BINARY }.to_s,
        "cgi.strings" => env.all? { |k, v| !k.is_a?(String) || k.include?(".") || v.is_a?(String) }.to_s,
        "cgi.keys" => env.keys.select { |k| k.is_a?(String) && !k.include?(".") }.sort.join(",")
      }
      if (input = env["rack.input"])
        facts["rack.input.responds"] = %w[each gets read].select { |m| input.respond_to?(m) }.join(",")
        encoding = input.respond_to?(:external_encoding) && input.external_encoding
        facts["rack.input.encoding"] = encoding.name if encoding
      end
      errors = env["rack.errors"]
      facts["rack.errors.responds"] = %w[flush puts write].select { |m| errors.respond_to?(m) }.join(",") if errors
      if (logger = env["rack.logger"])
        facts["rack.logger.responds"] = %w[debug error fatal info warn].select { |m| logger.respond_to?(m) }.join(",")
      end
      facts["rack.hijack.callable"] = env["rack.hijack"].respond_to?(:call).to_s if env.key?("rack.hijack")
      facts["rack.early_hints.callable"] = env["rack.early_hints"].respond_to?(:call).to_s if env.key?("rack.early_hints")
      if env.key?("rack.response_finished")
        finished = env["rack.response_finished"]
        facts["rack.response_finished.callables"] = (finished.is_a?(Array) && finished.all? { |c| c.respond_to?(:call) }).to_s
      end
      if env.key?("rack.protocol")
        protocol = env["rack.protocol"]
        facts["rack.protocol"] = protocol.is_a?(Array) && protocol.all?(String) ? protocol.join(",") : "not an Array of String: #{protocol.inspect}"
      end
      facts
    end

    # How rack.input behaves once the body has been read in full.
    def facts_at_eof(input)
      {
        "rack.input.gets_at_eof" => probe { input.gets },
        "rack.input.read_length_at_eof" => probe { input.read(1) },
        "rack.input.read_at_eof" => probe { input.read }
      }
    end

    def probe
      yield.inspect
    rescue StandardError => e
      "raised #{e.class}"
    end

    def load_directive(env)
      return nil unless @respond_path && File.exist?(@respond_path)
      return nil if env["PATH_INFO"].to_s.start_with?(SYNC_PREFIX)

      directive = JSON.parse(File.read(@respond_path))
      directive.is_a?(Array) ? directive.fetch([next_index, directive.length - 1].min) : directive
    rescue JSON::ParserError, SystemCallError
      nil
    end

    # Which response of a list this invocation gives: invocations are counted
    # in a file, under a lock, so that every worker process of a server
    # shares the count.
    def next_index
      File.open("#{@respond_path}.count", File::RDWR | File::CREAT) do |f|
        f.flock(File::LOCK_EX)
        n = f.read.to_i
        f.rewind
        f.write((n + 1).to_s)
        f.flush
        f.truncate(f.pos)
        n
      end
    end
  end
end
