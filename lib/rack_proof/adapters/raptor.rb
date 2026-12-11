# frozen_string_literal: true

module RackProof
  module Adapters
    # Unmodified Raptor, started through its own command-line interface.
    class Raptor
      def name = "raptor"
      def version = Gem::Specification.find_by_name("raptor").version.to_s
      def env = {}

      def command(port:, rackup:)
        [RbConfig.ruby, "-S", "raptor", "--bind", "tcp://127.0.0.1:#{port}",
         "--threads", "1", "--max-threads", "4", "--workers", "0", "--environment", "production", rackup]
      end
    end

    register("raptor") { |_option| Raptor.new }
  end
end
