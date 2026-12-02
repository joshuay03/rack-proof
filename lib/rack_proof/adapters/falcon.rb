# frozen_string_literal: true

module RackProof
  module Adapters
    # Unmodified Falcon: fiber-based, asynchronous.
    class Falcon
      def name = "falcon"
      def version = Gem::Specification.find_by_name("falcon").version.to_s
      def env = {}

      def command(port:, rackup:)
        [RbConfig.ruby, "-S", "falcon", "serve", "--bind", "http://127.0.0.1:#{port}",
         "--count", "1", "--config", rackup]
      end
    end

    register("falcon") { |_option| Falcon.new }
  end
end
