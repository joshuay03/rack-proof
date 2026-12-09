# frozen_string_literal: true

require_relative "test_helper"

# Checks that every requirement and every headline theorem in the Lean
# specification is documented under docs/, that every requirement is wired to
# its verbatim spec sentence via Varar steps, and that checked-in verbatim spec
# files match docs/sources.json and the pinned Rack gem.
class DocumentationTest < Minitest::Test
  include RackProofTest

  DOCS = File.join(RackProof::ROOT, "docs")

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

  def test_every_http_requirement_is_wired_to_verbatim_spec
    expected = oracle.requirements.values.select { |r| r.category == :http }.map(&:id).sort

    readme = File.read(File.join(DOCS, "http/README.md"), encoding: "UTF-8")
    indexed = readme.scan(/^\| `(HTTP-[A-Z0-9.-]+)` \|/).flatten.sort
    assert_equal expected, indexed, "docs/http/README.md index must match Lean http requirements"

    steps_source = File.read(File.join(RackProof::ROOT, "test/varar/http_spec.steps.rb"), encoding: "UTF-8")
    wired = steps_source.scan(/id:\s*"(HTTP-[A-Z0-9.-]+)"/).flatten.sort
    assert_equal expected, wired, "test/varar/http_spec.steps.rb must wire every Lean http requirement"
  end

  def test_every_rack_requirement_is_wired_to_verbatim_spec
    expected = oracle.requirements.values.select { |r| r.category == :rack }.map(&:id).sort

    readme = File.read(File.join(DOCS, "rack/README.md"), encoding: "UTF-8")
    indexed = readme.scan(/^\| `(RACK-[A-Z0-9.-]+)` \|/).flatten.sort
    assert_equal expected, indexed, "docs/rack/README.md index must match Lean rack requirements"

    steps_source = File.read(File.join(RackProof::ROOT, "test/varar/rack_spec.steps.rb"), encoding: "UTF-8")
    wired = steps_source.scan(/id:\s*"(RACK-[A-Z0-9.-]+)"/).flatten.sort
    assert_equal expected, wired, "test/varar/rack_spec.steps.rb must wire every Lean rack requirement"
  end

  def test_every_security_requirement_is_documented_and_wired
    expected = oracle.requirements.values.select { |r| r.category == :security }.map(&:id).sort

    page = File.read(File.join(DOCS, "security.md"), encoding: "UTF-8")
    documented = page.scan(/^## (SEC-[A-Z0-9.-]+)(?:\s|\z)/).flatten.sort
    assert_equal expected, documented, "docs/security.md must document every Lean security requirement"

    steps_source = File.read(File.join(RackProof::ROOT, "test/varar/security_policy.steps.rb"), encoding: "UTF-8")
    wired = steps_source.scan(/id:\s*"(SEC-[A-Z0-9.-]+)"/).flatten.sort
    assert_equal expected, wired, "test/varar/security_policy.steps.rb must wire every Lean security requirement"
  end

  def test_verbatim_sources_manifest_and_hashes
    errors = RackProof::DocSources.verify_local(RackProof::ROOT)
    assert_empty errors, "Verbatim spec drift detected:\n#{errors.join("\n")}"
  end

  def test_verify_rack_spec_latest
    manifest = RackProof::DocSources.load_manifest(RackProof::ROOT)
    rack_entry = manifest.fetch("documents").find { |e| e.dig("source", "gem") == "rack" }
    committed = rack_entry.dig("source", "version")
    spec = Gem::Specification.find_by_name("rack")
    current_rdoc = File.read(File.join(spec.full_gem_path, rack_entry.dig("source", "file")), encoding: "UTF-8")

    # Same version: passes without fetching raw SPEC.rdoc.
    same = RackProof::DocSources.verify_rack_spec_latest(
      RackProof::ROOT,
      fetch: ->(url) { url.include?("rubygems.org") ? JSON.generate("version" => committed) : raise("unexpected #{url}") }
    )
    assert_empty same

    # Newer version with unchanged SPEC.rdoc: passes.
    unchanged = RackProof::DocSources.verify_rack_spec_latest(
      RackProof::ROOT,
      fetch: ->(url) { url.include?("rubygems.org") ? JSON.generate("version" => "99.0.0") : current_rdoc }
    )
    assert_empty unchanged

    # Newer version with updated SPEC.rdoc: fails with clear message.
    updated = RackProof::DocSources.verify_rack_spec_latest(
      RackProof::ROOT,
      fetch: ->(url) { url.include?("rubygems.org") ? JSON.generate("version" => "99.0.0") : "#{current_rdoc}\nNew rule\n" }
    )
    assert_equal 1, updated.size
    assert_match(/Rack 99\.0\.0 has an updated SPEC\.rdoc/, updated.first)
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
