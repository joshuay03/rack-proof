# frozen_string_literal: true

require "json"
require "rack_proof"

# Step definitions for the audits in docs/inventory/ and docs/http11probe.md.
#
# The inventory lists every normative statement of every pinned source and
# says what becomes of it. These steps check that each statement is quoted
# word for word from its section, that a requirement said to enforce it
# really quotes it, and that every other disposition is one of the few the
# audit allows. docs/http11probe.md does the same for every Http11Probe test.
module AuditSteps
  PARTIES = %w[client user-agent sender intermediary cache application cgi-script websocket-endpoint
               spec-author recipient-of-responses].freeze
  PROBE = JSON.parse(File.read(File.join(RackProof::ROOT, "audits", "http11probe-tests.json"), encoding: "UTF-8"))

  module_function

  def oracle = RackProofTest::ORACLE
  def squeeze(text) = RackProof::Sources.squeeze(text)

  def scenarios
    @scenarios ||= RackProof::Scenario.load_dir(File.join(RackProof::ROOT, "scenarios"))
  end
end

steps(-> { {} }) do
  stimulus("{string} section {string} states:") do |state, document, section, text|
    passage = AuditSteps.squeeze(text)
    unless RackProof::Sources.quoted?(document, section, passage)
      raise "not word for word in #{document} section #{section}"
    end
    unless RackProof::Sources.normative_passages(document).any? { |p| p.section == section && p.text == passage }
      raise "not one of the normative statements of #{document} section #{section}"
    end

    state.merge(document: document, section: section, passage: passage)
  end

  sensor("It is enforced by {string}.") do |state, id|
    requirement = AuditSteps.oracle.requirements.fetch(id) { raise "the Lean registry has no requirement #{id}" }
    passage = state.fetch(:passage)
    quoted = requirement.quotes.any? do |q|
      next false unless q.document == state[:document] && q.section == state[:section]

      quote = AuditSteps.squeeze(q.text)
      passage.include?(quote) || quote.include?(passage)
    end
    quoted ? id : "#{id}, which does not quote this statement"
  end

  sensor("It binds {string}, not the server.") do |_state, party|
    AuditSteps::PARTIES.include?(party) ? party : "#{party} (not a party the audit recognizes)"
  end

  sensor("It is not a conformance requirement.") { |_state| nil }

  sensor("It is outside the charter: {string}.") do |_state, reason|
    reason.strip.empty? ? "(no reason given)" : reason
  end

  sensor("It cannot be observed from outside the server: {string}.") do |_state, reason|
    reason.strip.empty? ? "(no reason given)" : reason
  end

  # A grammar rule, quoted word for word from its section.
  stimulus("{string} section {string} defines:") do |state, document, section, text|
    unless RackProof::Sources.quoted?(document, section, text)
      raise "not word for word in #{document} section #{section}"
    end

    state.merge(document: document, section: section, rule: AuditSteps.squeeze(text))
  end

  stimulus("Http11Probe's test {string}.") do |state, id|
    raise "#{id} is not in audits/http11probe-tests.json" unless AuditSteps::PROBE.fetch("tests").any? { |t| t["id"] == id }

    state.merge(probe: id)
  end

  sensor("It is covered by the scenario {string}.") do |state, scenario_id|
    scenario = AuditSteps.scenarios.find { |s| s.id == scenario_id }
    next "#{scenario_id} (no such scenario)" unless scenario
    next "#{scenario_id} (not tagged with #{state[:probe]})" unless scenario.http11probe.include?(state.fetch(:probe))

    verdict = AuditSteps.oracle.judge(scenario.input, respond: scenario.respond)
    verdict.unsupported? ? "#{scenario_id} (judged unsupported)" : scenario_id
  end
end
