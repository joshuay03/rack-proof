# frozen_string_literal: true

require_relative "test_helper"

# The executable documentation checks that what a page says is true. These
# tests check the other direction: that nothing in the specification is
# missing from the pages. Every requirement and every headline theorem must
# have its section, with every quotation and its plain-words statement.
class DocumentationTest < Minitest::Test
  include RackProofTest

  DOCS = File.join(RackProof::ROOT, "docs")

  # Requirement identifier => the text of its section.
  def sections(category)
    page = File.read(File.join(DOCS, "requirements", "#{category}.md"), encoding: "UTF-8")
    page.split(/^## /).drop(1).to_h { |section| [section[/\A\S+/], section] }
  end

  def test_every_quotation_is_in_its_pinned_source_word_for_word
    quotes = oracle.requirements.values.flat_map { |r| r.quotes.map { |q| [r.id, q] } }

    refute_empty quotes
    quotes.each do |id, quote|
      assert RackProof::Sources.quoted?(quote.document, quote.section, quote.text),
             "#{id}: not in #{quote.document} section #{quote.section} " \
             "(found in #{RackProof::Sources.locate(quote.document, quote.text).inspect}): #{quote.text}"
    end
  end

  def test_every_standards_requirement_quotes_its_source
    oracle.requirements.each_value do |requirement|
      if requirement.category == :security
        refute_nil requirement.policy, "#{requirement.id} names no section of the security policy"
      else
        refute_empty requirement.quotes, "#{requirement.id} quotes nothing"
        assert_nil requirement.policy, requirement.id
      end
      refute_empty requirement.text, requirement.id
    end
  end

  def test_every_requirement_has_its_section
    %i[http rack security].each do |category|
      documented = sections(category)
      expected = oracle.requirements.values.select { |r| r.category == category }

      assert_equal expected.map(&:id).sort, documented.keys.sort, "docs/requirements/#{category}.md"
      expected.each do |requirement|
        section = documented.fetch(requirement.id)

        assert_includes section, "Requirement \"#{requirement.id}\".", requirement.id
        assert_includes section, "requirement at the \"#{requirement.level}\" level.", requirement.id
        assert_equal requirement.quotes.length, section.scan(/^"[^"]+" section "[^"]+" says:$/).length,
                     "#{requirement.id}: every quotation in the Lean registry must be shown"
        requirement.quotes.each { |quote| assert_includes section, quote.text, requirement.id }
        assert_includes section, "Rack Proof enforces:\n\n```text\n#{requirement.text}\n```", requirement.id
        assert_match(/^It is formalized by the Lean (definition|theorem) "/, section, requirement.id)
        assert_includes section, "The oracle cites it.", requirement.id
        assert_equal !requirement.policy.nil?, section.include?("It is project policy:"), requirement.id
      end
    end
  end

  def test_the_security_policy_has_a_section_for_each_policy_requirement
    policy = File.read(File.join(DOCS, "security-policy.md"), encoding: "UTF-8")

    oracle.requirements.each_value.select { |r| r.category == :security }.each do |requirement|
      assert_match(/^## §#{requirement.policy} .*`#{requirement.id}`$/, policy, requirement.id)
    end
  end

  def test_every_headline_theorem_is_explained
    page = File.read(File.join(DOCS, "theorems.md"), encoding: "UTF-8")
    explained = page.scan(/^The Lean theorem "([^"]+)" is machine-checked\.$/).flatten

    assert_equal Formal.headline_theorems.sort, explained.sort
    explained.each { |name| assert Formal.machine_checked?(name), name }
  end
end
