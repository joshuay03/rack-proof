# frozen_string_literal: true

require_relative "test_helper"

# The two audits. Audit 1: every normative statement of every pinned source
# is in docs/inventory/ with a disposition, and every requirement that quotes
# one is listed there as enforcing it. Audit 2: every Http11Probe test of the
# pinned list has an equivalent Rack Proof scenario that the oracle judges.
class AuditTest < Minitest::Test
  include RackProofTest

  DOCS = File.join(RackProof::ROOT, "docs")

  INVENTORY = File.join(DOCS, "inventory")

  def self.slug(document) = document.downcase.gsub(/[^a-z0-9]+/, "-").delete_suffix("-")

  # The statements an inventory page lists: [section, text, dispositions].
  def inventory(document)
    path = File.join(INVENTORY, "#{self.class.slug(document)}.md")
    return nil unless File.exist?(path)

    page = File.read(path, encoding: "UTF-8")
    page.scan(/^"#{Regexp.escape(document)}" section "([^"]+)" states:\n\n```text\n(.*?)\n```\n(.*?)(?=^"#{Regexp.escape(document)}" section|\z)/m)
        .map { |section, text, rest| [section, RackProof::Sources.squeeze(text), rest] }
  end

  # Audit 1: every normative statement of every pinned source is in the
  # inventory, exactly once, with a disposition.
  def test_the_inventory_lists_every_normative_statement
    RackProof::Sources.documents.each do |document|
      expected = RackProof::Sources.normative_passages(document).map { |p| [p.section, p.text] }
      listed = inventory(document)
      if expected.empty?
        assert_nil listed, "#{document} has no normative statements, so it has no inventory page"
        next
      end
      refute_nil listed, "docs/inventory/#{self.class.slug(document)}.md is missing"

      assert_equal expected.sort, listed.map { |section, text, _| [section, text] }.sort, document
      listed.each do |section, text, rest|
        dispositions = rest.scan(/^(It is enforced by "|It binds "|It is not a conformance requirement\.|It is outside the charter: "|It cannot be observed from outside the server: ")/)
        refute_empty dispositions, "#{document} section #{section}: no disposition for #{text[0, 80]}"
      end
    end
  end

  # Every quotation of a normative statement in the Lean registry is matched
  # by the inventory saying that requirement enforces it.
  def test_every_quoted_statement_is_inventoried_as_enforced
    oracle.requirements.each_value do |requirement|
      requirement.quotes.each do |quote|
        listed = inventory(quote.document) or next
        quoted = RackProof::Sources.squeeze(quote.text)
        entries = listed.select { |section, text, _| section == quote.section && (text.include?(quoted) || quoted.include?(text)) }
        entries.each do |section, text, rest|
          assert_includes rest, "It is enforced by \"#{requirement.id}\".",
                          "#{requirement.id} quotes #{quote.document} section #{section}, but the inventory does not say it enforces: #{text[0, 80]}"
        end
      end
    end
  end

  # Audit 2: every Http11Probe test has a section and an equivalent scenario
  # the oracle judges.
  def test_every_http11probe_test_is_covered
    pinned = JSON.parse(File.read(File.join(RackProof::ROOT, "audits", "http11probe-tests.json"), encoding: "UTF-8")).fetch("tests").map { |t| t["id"] }
    page = File.read(File.join(DOCS, "http11probe.md"), encoding: "UTF-8")
    tagged = AUTHORED.flat_map(&:http11probe)

    assert_equal pinned.sort, page.scan(/^Http11Probe's test "([^"]+)"\.$/).flatten.sort
    assert_empty pinned - tagged, "Http11Probe tests without a Rack Proof scenario"
    assert_empty tagged - pinned, "scenarios tagged with tests Http11Probe does not have"
    AUTHORED.select { |s| s.http11probe.any? }.each do |scenario|
      refute_predicate oracle.judge(scenario.input, respond: scenario.respond), :unsupported?, scenario.id
    end
  end
end
