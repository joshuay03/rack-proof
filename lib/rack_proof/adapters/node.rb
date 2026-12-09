# frozen_string_literal: true

require "open3"

module RackProof
  module Adapters
    # Node.js built-in `http` module (backed by llhttp), run as an HTTP-only
    # probe server.
    class Node
      SCRIPT = File.expand_path("../../../probes/node/server.mjs", __dir__)

      def name = "node"
      def scope = :http
      def env = {}
      def dynamic_port? = true

      def version
        @version ||= begin
          out, status = Open3.capture2("node", "-p",
                                       "process.versions.node + ' (llhttp ' + process.versions.llhttp + ')'")
          status.success? ? out.strip : "unknown"
        end
      end

      def command(port:, rackup:)
        _ = rackup
        ["node", SCRIPT, "--port", port.to_s]
      end
    end

    register("node") { |_option| Node.new }
  end
end
