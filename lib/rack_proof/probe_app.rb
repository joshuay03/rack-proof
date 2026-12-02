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
      observed = env.each_with_object({}) do |(key, value), out|
        out[key] = value.b.unpack1("H*") if key.is_a?(String) && value.is_a?(String)
      end
      body = directive && !directive["reads_body"] ? "" : env["rack.input"]&.read.to_s
      record = JSON.generate("env" => observed, "body" => body.b.unpack1("H*"))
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

    def load_directive(env)
      return nil unless @respond_path && File.exist?(@respond_path)
      return nil if env["PATH_INFO"].to_s.start_with?(SYNC_PREFIX)

      JSON.parse(File.read(@respond_path))
    rescue JSON::ParserError, SystemCallError
      nil
    end
  end
end
