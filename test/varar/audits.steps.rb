# frozen_string_literal: true

require "rack_proof"

# Step definitions for the inventory audit in docs/inventory/ and docs/grammar.md.
#
# The inventory lists normative statements from the standards and says what
# becomes of them. These steps check that a requirement said to enforce a
# statement really quotes it, and that every other disposition is one of the
# few the audit allows.
module AuditSteps
  PARTIES = %w[client user-agent sender intermediary cache application cgi-script websocket-endpoint
               spec-author recipient-of-responses].freeze

  module_function

  def oracle = RackProofTest::ORACLE
  def squeeze(text) = text.gsub(/\s+/, " ").strip
end

steps(-> { {} }) do
  stimulus("{string} section {string} states:") do |state, document, section, text|
    state.merge(document: document, section: section, passage: AuditSteps.squeeze(text))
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

  # A grammar rule quoted from its section.
  stimulus("{string} section {string} defines:") do |state, document, section, text|
    state.merge(document: document, section: section, rule: AuditSteps.squeeze(text))
  end
end
