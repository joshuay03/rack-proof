# frozen_string_literal: true

require "json"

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

    def initialize(log_path = ENV.fetch("RACK_PROOF_LOG"), respond_path = ENV["RACK_PROOF_RESPOND"])
      @log_path = log_path
      @respond_path = respond_path
    end

    def call(env)
      directive = load_directive(env)
      facts = facts_before(env)
      reads = !(directive && !directive["reads_body"])
      body = reads ? env["rack.input"]&.read.to_s : ""
      facts.merge!(facts_at_eof(env["rack.input"])) if reads && env.key?("rack.input")
      # The environment as it stands once the body has been read: a server
      # that adds trailer fields to it while the body is read is caught.
      observed = env.each_with_object({}) do |(key, value), out|
        out[key] = value.b.unpack1("H*") if key.is_a?(String) && value.is_a?(String)
      end
      record = JSON.generate("env" => observed, "body" => body.b.unpack1("H*"),
                             "facts" => facts.transform_values { |v| v.b.unpack1("H*") })
      File.open(@log_path, File::WRONLY | File::APPEND | File::CREAT) { |f| f.syswrite("#{record}\n") }
      return [200, { "content-type" => "application/json", "content-length" => record.bytesize.to_s }, [record]] unless directive

      headers = {}
      directive.fetch("headers").each do |name, value|
        name = [name].pack("H*")
        value = [value].pack("H*")
        headers[name] = headers.key?(name) ? Array(headers[name]) + [value] : value
      end
      content = directive["body"] ? [directive["body"]].pack("H*") : record
      [directive.fetch("status"), headers, content.empty? ? [] : [content]]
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

      JSON.parse(File.read(@respond_path))
    rescue JSON::ParserError, SystemCallError
      nil
    end
  end
end
