# frozen_string_literal: true

module RackProof
  module Adapters
    # Unmodified Puma, started through its own command-line interface, with
    # early hints (rack.early_hints) switched on so that they can be tested.
    class Puma
      def name = "puma"
      def version = Gem::Specification.find_by_name("puma").version.to_s
      def env = {}

      def command(port:, rackup:)
        [RbConfig.ruby, "-S", "puma", "--bind", "tcp://127.0.0.1:#{port}",
         "--threads", "1:4", "--workers", "0", "--environment", "production", "--early-hints", rackup]
      end
    end

    register("puma") { |_option| Puma.new }
  end
end
