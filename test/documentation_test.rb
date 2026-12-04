# frozen_string_literal: true

require_relative "test_helper"

# Checks that every requirement and every headline theorem in the Lean
# specification is documented under docs/ and that each requirement's example
# is cited by the Lean oracle.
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

  def unescape(text)
    text.b.gsub(/\\(r|n|t|\\|x\h\h)/n) do
      case (escape = Regexp.last_match(1))
      when "r" then "\r"
      when "n" then "\n"
      when "t" then "\t"
      when "\\" then "\\"
      else [escape[1..]].pack("H2")
      end
    end
  end

  def extract_example(section)
    raw = section[/^A client sends these octets:\n\n```text\n(.*?)\n```/m, 1]
    return nil unless raw

    input = unescape(raw)
    respond = case section
              when /^The application answers with status (\d+) and no content\.$/
                RackProof::Response.new(status: Regexp.last_match(1).to_i, headers: [], body: "")
              when /^The application answers with status (\d+) and then with status (\d+)\.$/
                [RackProof::Response.new(status: Regexp.last_match(1).to_i, headers: [%w[content-type text/plain]], body: "hello"),
                 RackProof::Response.new(status: Regexp.last_match(2).to_i, headers: [], body: "")]
              when /^The application returns a "([^"]+)" body\.$/
                RackProof::Response.new(status: 200, headers: [%w[content-type text/plain]], body: "hello",
                                        body_kind: Regexp.last_match(1))
              when /^The application asks to switch to "([^"]+)"\.$/
                RackProof::Response.new(status: 200, headers: [%w[content-type text/plain]], body: "",
                                        protocol: Regexp.last_match(1))
              when /^The application appends a callable to rack\.response_finished\.$/
                RackProof::Response.new(status: 200, headers: [%w[content-type text/plain]], body: "ok",
                                        response_finished: true)
              when /^The application does not read the request body\.$/
                RackProof::Response.new(status: 200, headers: [%w[content-length 2]], body: "ok",
                                        reads_body: false)
              end
    [input, respond]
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
        example = extract_example(section)
        refute_nil example, "#{requirement.id}: missing example"

        input, respond = example
        verdict = oracle.judge(input, respond: respond)
        assert_includes JSON.generate(verdict.raw), "\"#{requirement.id}\"",
                        "#{requirement.id}: oracle's #{verdict.kind} verdict does not cite it"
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
