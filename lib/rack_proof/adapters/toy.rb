# frozen_string_literal: true

require_relative "../toy_server"

module RackProof
  module Adapters
    # The toy server, optionally with one deliberate defect. It exists to test
    # the conformance suite itself: every defect must be detected.
    class Toy
      def initialize(mutation = nil)
        if mutation && !ToyServer::MUTATIONS.key?(mutation)
          raise UnknownServer, "unknown toy mutation #{mutation.inspect} " \
                               "(known: #{ToyServer::MUTATIONS.keys.join(", ")})"
        end
        @mutation = mutation
      end

      def name = @mutation ? "toy:#{@mutation}" : "toy"
      def version = RackProof::VERSION
      def env = {}
      def dynamic_port? = true

      def command(port:, rackup:)
        _ = rackup # the toy server always runs the probe application
        argv = [RbConfig.ruby, File.expand_path("../toy_server.rb", __dir__), "--port", port.to_s]
        argv += ["--mutation", @mutation] if @mutation
        argv
      end
    end

    register("toy") { |option| Toy.new(option) }
  end
end
