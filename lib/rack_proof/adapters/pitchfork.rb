# frozen_string_literal: true

module RackProof
  module Adapters
    # Unmodified Pitchfork: prefork, one request per process at a time. Its
    # configuration file switches on early hints (rack.early_hints) so that
    # they can be tested.
    class Pitchfork
      def name = "pitchfork"
      def version = Gem::Specification.find_by_name("pitchfork").version.to_s
      def env = {}

      def command(port:, rackup:)
        [RbConfig.ruby, "-S", "pitchfork", "--listen", "127.0.0.1:#{port}", "--env", "production",
         "--config-file", File.expand_path("pitchfork.conf.rb", __dir__), rackup]
      end
    end

    register("pitchfork") { |_option| Pitchfork.new }
  end
end
