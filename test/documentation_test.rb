# frozen_string_literal: true

require_relative "test_helper"

# Checks that every requirement and every headline theorem in the Lean
# specification is documented under docs/ with an executable example.
class DocumentationTest < Minitest::Test
  include RackProofTest

  DOCS = File.join(RackProof::ROOT, "docs")

  CATEGORY_GLOBS = {
    http: "http/*.md",
    rack: "rack/*.md",
    security: "security.md"
  }.freeze

  # Requirement identifier => section text across all pages for +category+.
  def documented_requirements(category)
    sections = {}
    Dir.glob(File.join(DOCS, CATEGORY_GLOBS.fetch(category))).sort.each do |path|
      next if File.basename(path) == "README.md"

      page = File.read(path, encoding: "UTF-8")
      page.split(/^## /).drop(1).each do |section|
        id = section[/\A([A-Z][A-Z0-9.-]*)(?:\s|\z)/, 1]
        next unless id

        refute sections.key?(id), "duplicate documentation section for #{id}"
        sections[id] = section
      end
    end
    sections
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

  def test_every_requirement_is_documented_with_an_example
    %i[http rack security].each do |category|
      documented = documented_requirements(category)
      expected = oracle.requirements.values.select { |r| r.category == category }

      assert_equal expected.map(&:id).sort, documented.keys.sort, "docs/#{CATEGORY_GLOBS[category]}"
      expected.each do |requirement|
        section = documented.fetch(requirement.id)

        assert_includes section, "The oracle cites \"#{requirement.id}\".", requirement.id
      end
    end
  end

  def test_every_headline_theorem_is_explained
    page = File.read(File.join(DOCS, "proofs.md"), encoding: "UTF-8")
    explained = page.scan(/^The Lean theorem "([^"]+)" is machine-checked\.$/).flatten

    assert_equal Formal.headline_theorems.sort, explained.sort
    explained.each { |name| assert Formal.machine_checked?(name), name }
  end
end
