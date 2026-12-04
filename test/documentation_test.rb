# frozen_string_literal: true

require_relative "test_helper"

# Checks that every requirement and every headline theorem in the Lean
# specification has a section under docs/. The Varar suite (test/varar_test.rb)
# executes the quotes and examples themselves against Lean and the oracle.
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

  def test_every_requirement_is_documented
    %i[http rack security].each do |category|
      documented = documented_requirements(category)
      expected = oracle.requirements.values.select { |r| r.category == category }

      assert_equal expected.map(&:id).sort, documented.keys.sort, "docs/#{CATEGORY_GLOBS[category]}"
    end
  end

  def test_every_headline_theorem_is_explained
    page = File.read(File.join(DOCS, "proofs.md"), encoding: "UTF-8")
    explained = page.scan(/^The Lean theorem "([^"]+)" is machine-checked\.$/).flatten

    assert_equal Formal.headline_theorems.sort, explained.sort
    explained.each { |name| assert Formal.machine_checked?(name), name }
  end

  # Every relative Markdown link in README.md and docs/ must resolve to an
  # existing file or directory so prose cannot drift into dead references.
  def test_markdown_links_resolve
    pages = [File.join(RackProof::ROOT, "README.md")] + Dir.glob(File.join(DOCS, "**/*.md")).sort

    pages.each do |page_path|
      dir = File.dirname(page_path)
      content = File.read(page_path, encoding: "UTF-8")
      content.scan(/\[[^\]]+\]\(([^)]+)\)/).flatten.each do |target|
        next if target.start_with?("http://", "https://", "mailto:", "#")

        path = target.split("#", 2).first
        next if path.empty?

        resolved = File.expand_path(path, dir)
        assert File.exist?(resolved),
               "broken link #{target.inspect} in #{page_path.delete_prefix("#{RackProof::ROOT}/")}"
      end
    end
  end
end
