# frozen_string_literal: true

require "json"
require_relative "bytes"
require_relative "version"

module RackProof
  # Summarizes a run. Conformance is reported separately for HTTP, Rack and
  # project security requirements; all three must hold for an overall pass.
  # Unsupported scenarios are counted on their own and never as passes.
  class Report
    CATEGORIES = { http: "HTTP", rack: "Rack", security: "Security policy" }.freeze

    attr_reader :results, :server, :seed

    def initialize(results:, requirements:, server:, seed: nil, baseline: nil)
      @results = results
      @requirements = requirements
      @server = server
      @seed = seed
      @baseline = baseline
    end

    def failed = @results.select(&:fail?)
    def known_failures = failed.select { |r| @baseline&.covers?(r) }
    def new_failures = failed - known_failures
    def passed = @results.select(&:pass?)
    def unsupported = @results.select(&:unsupported?)

    # A run passes when it has no failure outside the baseline.
    def pass? = new_failures.empty?

    # Per category: scenarios with a failure in that category, new and known.
    def categories
      CATEGORIES.keys.to_h do |category|
        hit = ->(r) { r.failures.any? { |f| @requirements.fetch(f.requirement).category == category } }
        [category, { new: new_failures.count(&hit), known: known_failures.count(&hit) }]
      end
    end

    def reproduce(scenario)
      command = "bundle exec rack-proof run --server #{@server} --input-hex #{Bytes.hex(scenario.input)}"
      command += " --splits #{scenario.splits.join(",")}" unless scenario.splits.empty?
      command
    end

    def to_text(shrunk: {})
      out = []
      out << "Rack Proof #{VERSION} — #{@server}#{" — seed #{@seed}" if @seed}"
      out << ""
      out << format("%-28s %d", "Scenarios", @results.length)
      out << format("%-28s %d", "  passed", passed.length)
      out << format("%-28s %d", "  failed", failed.length) +
             (@baseline ? "  (#{new_failures.length} new, #{known_failures.length} in baseline)" : "")
      out << format("%-28s %d  (outside the specification's domain; not counted as passing)",
                    "  unsupported", unsupported.length)
      out << ""
      out << "Conformance (mandatory requirements)"
      categories.each do |category, counts|
        status =
          if counts[:new].positive? then "FAIL  #{counts[:new]} failing scenario#{"s" unless counts[:new] == 1}"
          elsif counts[:known].positive? then "pass  (#{counts[:known]} known failure#{"s" unless counts[:known] == 1} in baseline)"
          else "pass"
          end
        out << format("  %-18s %s", CATEGORIES.fetch(category), status)
      end
      out << format("  %-18s %s", "Overall", pass? ? "pass" : "FAIL")
      out.concat(recommendation_lines)
      out.concat(unsupported_lines)
      failures_by_requirement.each do |requirement, group|
        out << ""
        out.concat(requirement_lines(requirement, group, shrunk))
      end
      out.join("\n")
    end

    # Requirements violated by failures, new or known, with scenario counts.
    def violated
      failed.flat_map { |r| r.failures.map(&:requirement).uniq }.tally.sort.to_h
    end

    # What a comparison of servers needs from this run, as JSON values: the
    # counts, the failing scenarios per category, the scenarios violating
    # each requirement (with its category), and the scenarios not following
    # each recommendation. Every failure counts, whatever the baseline.
    def summary
      in_category = ->(category) { failed.count { |r| r.failures.any? { |f| @requirements.fetch(f.requirement).category == category } } }
      { "server" => @server, "scenarios" => @results.length, "passed" => passed.length, "failed" => failed.length,
        "unsupported" => unsupported.length,
        "category_failures" => CATEGORIES.keys.to_h { |c| [c.to_s, in_category.call(c)] },
        "violated" => violated.to_h { |id, count| [id, { "count" => count, "category" => @requirements.fetch(id).category.to_s }] },
        "recommended" => @results.flat_map { |x| x.recommendations.map(&:requirement).uniq }.tally.sort.to_h }
    end

    # Comparative results for several servers as a Markdown document, from
    # their summaries.
    def self.comparison(summaries, versions:, seed:)
      status = ->(s, category) { (hit = s.fetch("category_failures").fetch(category)).zero? ? "pass" : "**fail** (#{hit})" }
      lines = ["| Server | Version | Scenarios | Passed | Failed | Unsupported | HTTP | Rack | Security policy |",
               "| --- | --- | ---: | ---: | ---: | ---: | --- | --- | --- |"]
      summaries.each do |s|
        lines << "| #{s["server"]} | #{versions.fetch(s["server"])} | #{s["scenarios"]} | #{s["passed"]} | " \
                 "#{s["failed"]} | #{s["unsupported"]} | #{status.call(s, "http")} | " \
                 "#{status.call(s, "rack")} | #{status.call(s, "security")} |"
      end
      lines << "" << "Generated scenarios use seed #{seed}. Baselines are not applied here: every failure is counted."
      lines << "" << "## Requirements violated" << ""
      lines << "| Requirement | Category | #{summaries.map { |s| s["server"] }.join(" | ")} |"
      lines << "| --- | --- | #{summaries.map { "---:" }.join(" | ")} |"
      violated = summaries.map { |s| s.fetch("violated") }
      violated.flat_map(&:keys).uniq.sort.each do |id|
        category = violated.find { |v| v.key?(id) }.fetch(id).fetch("category").to_sym
        lines << "| `#{id}` | #{CATEGORIES.fetch(category)} | " \
                 "#{violated.map { |v| v.dig(id, "count") || 0 }.join(" | ")} |"
      end
      lines << "" << "Numbers are failing scenarios. Each requirement's text and citation is printed by `rack-proof requirements`."
      unless summaries.all? { |s| s.fetch("recommended").empty? }
        lines << "" << "## Recommendations not followed" << ""
        lines << "These are \"should\"-level requirements. They do not affect a server's result."
        lines << ""
        summaries.each do |s|
          s.fetch("recommended").sort.each { |id, count| lines << "- #{s["server"]}: `#{id}` in #{count} scenarios" }
        end
      end
      lines.join("\n")
    end

    def to_json(*)
      JSON.pretty_generate(
        "rack_proof" => VERSION, "server" => @server, "seed" => @seed, "pass" => pass?,
        "counts" => { "scenarios" => @results.length, "passed" => passed.length,
                      "failed" => failed.length, "new_failures" => new_failures.length,
                      "known_failures" => known_failures.length, "unsupported" => unsupported.length },
        "categories" => categories,
        "failures" => failed.map do |r|
          { "scenario" => r.scenario.id, "input_hex" => Bytes.hex(r.scenario.input),
            "splits" => r.scenario.splits, "known" => @baseline&.covers?(r) || false,
            "reproduce" => reproduce(r.scenario),
            "findings" => r.failures.map { |f| finding_hash(f) } }
        end,
        "recommendations" => @results.flat_map { |r| r.recommendations.map(&:requirement) }.tally,
        "unsupported" => unsupported.map { |r| r.verdict.reason }.tally,
        "summary" => summary
      )
    end

    private

    def finding_hash(finding)
      requirement = @requirements.fetch(finding.requirement)
      { "requirement" => requirement.id, "category" => requirement.category, "level" => requirement.level,
        "source" => requirement.source, "message" => finding.message,
        "expected" => finding.expected, "observed" => finding.observed }
    end

    def recommendation_lines
      tally = @results.flat_map { |r| r.recommendations.map(&:requirement).uniq }.tally
      return [] if tally.empty?

      ["", "Recommendations not followed (do not affect the result)"] +
        tally.sort.map do |id, count|
          "  #{id}: #{count} scenario#{"s" unless count == 1} — #{@requirements.fetch(id).text}"
        end
    end

    def unsupported_lines
      tally = unsupported.map { |r| r.verdict.reason }.tally
      return [] if tally.empty?

      ["", "Unsupported"] + tally.sort_by { |reason, count| [-count, reason] }.map { |reason, count| format("  %4d  %s", count, reason) }
    end

    public

    # New failures grouped by the first requirement each one violates.
    def failures_by_requirement
      new_failures.group_by { |r| r.failures.first.requirement }
                  .sort_by { |id, _| id }
                  .map { |id, group| [@requirements.fetch(id), group] }
    end

    private

    def requirement_lines(requirement, group, shrunk)
      lines = ["#{requirement.id} [#{requirement.category}, #{requirement.level}] — " \
               "#{group.length} failing scenario#{"s" unless group.length == 1}"]
      lines << "  #{requirement.source}"
      lines << "  #{requirement.text}"
      original = group.first
      shown = shrunk.fetch(original, original)
      scenario = shown.scenario
      lines << ""
      lines << "  #{original.scenario.id}#{" — #{original.scenario.description}" if original.scenario.description}"
      unless shown.equal?(original)
        lines << "    minimized from #{original.scenario.input.bytesize} to #{scenario.input.bytesize} octets"
      end
      lines << "    input:     \"#{Bytes.show(scenario.input)}\""
      if scenario.chunks.length > 1
        lines << "    fragments: #{scenario.chunks.map { |c| "\"#{Bytes.show(c)}\"" }.join(" | ")}"
      end
      shown.failures.each do |finding|
        other = finding.requirement == requirement.id ? "" : " (#{finding.requirement})"
        lines << "    #{finding.message}#{other}"
        lines << "      permitted: #{finding.expected}"
        lines << "      observed:  #{finding.observed}"
      end
      lines << "    reproduce: #{reproduce(scenario)}"
      rest = group.drop(1)
      unless rest.empty?
        lines << ""
        lines << "  also failing: #{rest.first(8).map { |r| r.scenario.id }.join(", ")}" \
                 "#{" and #{rest.length - 8} more" if rest.length > 8}"
      end
      lines
    end
  end
end
