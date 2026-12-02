# frozen_string_literal: true

module RackProof
  module Adapters
    # Unmodified Pitchfork: prefork, one request per process at a time.
    class Pitchfork
      def name = "pitchfork"
      def version = Gem::Specification.find_by_name("pitchfork").version.to_s
      def env = {}

      def command(port:, rackup:)
        [RbConfig.ruby, "-S", "pitchfork", "--listen", "127.0.0.1:#{port}", "--env", "production", rackup]
      end
    end

    register("pitchfork") { |_option| Pitchfork.new }
  end
end
