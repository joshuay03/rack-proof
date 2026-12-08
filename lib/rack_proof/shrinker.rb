# frozen_string_literal: true

require_relative "scenario"

module RackProof
  # Reduces a failing scenario to a smaller one that still fails the same
  # requirement. The oracle re-judges every candidate, so a shrunk scenario is
  # a genuine counterexample, not an artifact of the reduction.
  class Shrinker
    def initialize(harness, max_attempts: 150)
      @harness = harness
      @max_attempts = max_attempts
    end

    # Returns the smallest failing result found, starting from +result+.
    def shrink(result)
      # What several connections do to one another does not survive
      # reducing them to one input.
      return result if result.scenario.concurrent?

      requirement = result.failures.first.requirement
      @kind = result.verdict.kind
      @attempts = 0
      best = result
      loop do
        smaller = candidates(best.scenario).lazy.filter_map { |c| attempt(c, requirement) }.first
        break unless smaller

        best = smaller
      end
      best
    end

    private

    def attempt(scenario, requirement)
      return nil if @attempts >= @max_attempts
      # A candidate the oracle judges differently cannot violate the same
      # requirement in the same way; skip it without bothering the server.
      return nil unless @harness.oracle.judge(scenario.input, respond: scenario.respond).kind == @kind

      @attempts += 1
      result = @harness.run_one(scenario)
      result if result.fail? && result.failures.any? { |f| f.requirement == requirement }
    end

    def candidates(scenario)
      input = scenario.input
      Enumerator.new do |out|
        out << scenario.with(steps: nil, input: input) if scenario.steps
        out << scenario.with(splits: []) unless scenario.splits.empty?
        scenario.splits.each { |s| out << scenario.with(splits: scenario.splits - [s]) } if scenario.splits.length > 1
        without_lines(input).each { |smaller| out << rebuild(scenario, smaller) }
        size = input.bytesize / 2
        while size >= 1
          (0..input.bytesize - size).step(size) do |at|
            out << rebuild(scenario, input.byteslice(0, at) + input.byteslice(at + size..))
          end
          size /= 2
        end
      end
    end

    # The input with one field line removed, for each field line.
    def without_lines(input)
      head, separator, rest = input.partition("\r\n\r\n")
      return [] if separator.empty?

      lines = head.split("\r\n", -1)
      (1...lines.length).map { |i| (lines[0...i] + lines[i + 1..]).join("\r\n") + separator + rest }
    end

    def rebuild(scenario, input)
      scale = input.bytesize.to_f / [scenario.input.bytesize, 1].max
      scenario.with(input: input, steps: nil, splits: scenario.splits.map { |s| (s * scale).floor })
    end
  end
end
