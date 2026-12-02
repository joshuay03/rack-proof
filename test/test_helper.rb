# frozen_string_literal: true

$LOAD_PATH.unshift File.expand_path("../lib", __dir__)
require "minitest/autorun"
require "rack_proof"

module RackProofTest
  ORACLE = RackProof::Oracle.new
  ORACLE.requirements
  Minitest.after_run { ORACLE.close }

  AUTHORED = RackProof::Scenario.load_dir(File.join(RackProof::ROOT, "scenarios")).freeze
  SEED = 20_261_202
  GENERATED = RackProof::Generator.new(seed: SEED).take(600).freeze

  def oracle = ORACLE

  def crlf(text)
    text.gsub("\n", "\r\n")
  end

  # Run scenarios against a freshly started server and return the results.
  # With +until_violated+, stop as soon as that requirement has been violated.
  def run_against(server_spec, scenarios, quiet: 0.1, until_violated: nil)
    server = RackProof::Server.new(RackProof::Adapters.fetch(server_spec)).start
    harness = RackProof::Harness.new(oracle: ORACLE, server: server,
                                     timeouts: RackProof::Harness::Timeouts.new(accept: 2.0, reject: 1.0, quiet: quiet))
    results = []
    scenarios.each do |scenario|
      results << harness.run_one(scenario)
      break if until_violated && results.last.failures.any? { |f| f.requirement == until_violated }
    end
    results
  ensure
    server&.stop
  end

  def describe_failures(results)
    report = RackProof::Report.new(results: results, requirements: ORACLE.requirements, server: "test")
    report.to_text
  end
end
