# frozen_string_literal: true

require_relative "test_helper"

# Inventory audit: every statement in docs/inventory/ has a disposition, and
# every requirement that quotes one is listed there as enforcing it.
class AuditTest < Minitest::Test
  include RackProofTest

  DOCS = File.join(RackProof::ROOT, "docs")

  INVENTORY = File.join(DOCS, "inventory")

  def self.slug(document) = document.downcase.gsub(/[^a-z0-9]+/, "-").delete_suffix("-")

  def squeeze(text) = text.gsub(/\s+/, " ").strip

  # The statements an inventory page lists: [section, text, dispositions].
  def inventory(document)
    path = File.join(INVENTORY, "#{self.class.slug(document)}.md")
    return nil unless File.exist?(path)

    page = File.read(path, encoding: "UTF-8")
    page.scan(/^"#{Regexp.escape(document)}" section "([^"]+)" states:\n\n```text\n(.*?)\n```\n(.*?)(?=^"#{Regexp.escape(document)}" section|\z)/m)
        .map { |section, text, rest| [section, squeeze(text), rest] }
  end

  # Audit 1: every statement listed in docs/inventory/ has a disposition.
  def test_every_inventoried_statement_has_a_disposition
    pages = Dir.glob(File.join(INVENTORY, "*.md")).sort
    refute_empty pages

    pages.each do |path|
      page = File.read(path, encoding: "UTF-8")
      entries = page.scan(/^"([^"]+)" section "([^"]+)" states:\n\n```text\n(.*?)\n```\n(.*?)(?=^"[^"]+" section|\z)/m)
      refute_empty entries, "#{File.basename(path)} has no statements"

      entries.each do |document, section, text, rest|
        dispositions = rest.scan(/^(It is enforced by "|It binds "|It is not a conformance requirement\.|It is outside the charter: "|It cannot be observed from outside the server: ")/)
        refute_empty dispositions, "#{document} section #{section}: no disposition for #{squeeze(text)[0, 80]}"
      end
    end
  end

  # Every quotation of a normative statement in the Lean registry is matched
  # by the inventory saying that requirement enforces it.
  def test_every_quoted_statement_is_inventoried_as_enforced
    oracle.requirements.each_value do |requirement|
      requirement.quotes.each do |quote|
        listed = inventory(quote.document) or next
        quoted = squeeze(quote.text)
        entries = listed.select { |section, text, _| section == quote.section && (text.include?(quoted) || quoted.include?(text)) }
        entries.each do |section, text, rest|
          assert_includes rest, "It is enforced by \"#{requirement.id}\".",
                          "#{requirement.id} quotes #{quote.document} section #{section}, but the inventory does not say it enforces: #{text[0, 80]}"
        end
      end
    end
  end
end
