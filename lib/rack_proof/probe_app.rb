# frozen_string_literal: true

require "json"

module RackProof
  # The controlled Rack application the server under test is asked to run.
  #
  # It records what it observes for every invocation — the string-valued
  # entries of the Rack environment and the whole request body, hex-encoded so
  # that nothing is lost — and
  # reports the same record in two places: the response body, and a line
  # appended to the file named by RACK_PROOF_LOG. The file lets the harness
  # tell "the application was not invoked" from "the response did not arrive",
  # and covers responses that carry no body. The server needs no modification.
  #
  # This file depends only on the standard library so that any server can load
  # it.
  class ProbeApp
    SYNC_PREFIX = "/__rack_proof__/"

    def initialize(log_path = ENV.fetch("RACK_PROOF_LOG"))
      @log_path = log_path
    end

    def call(env)
      observed = env.each_with_object({}) do |(key, value), out|
        out[key] = value.b.unpack1("H*") if key.is_a?(String) && value.is_a?(String)
      end
      body = env["rack.input"]&.read.to_s
      record = JSON.generate("env" => observed, "body" => body.b.unpack1("H*"))
      File.open(@log_path, File::WRONLY | File::APPEND | File::CREAT) { |f| f.syswrite("#{record}\n") }
      [200, { "content-type" => "application/json", "content-length" => record.bytesize.to_s }, [record]]
    end
  end
end
