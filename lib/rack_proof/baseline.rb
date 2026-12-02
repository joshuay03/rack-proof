# frozen_string_literal: true

require "json"
require_relative "bytes"

module RackProof
  # A conformance baseline: the failures a server is known to have. With a
  # baseline, a run fails only on failures that are not in it, so a project
  # can adopt Rack Proof before it is fully conformant and still be protected
  # against regressions.
  #
  # A failure is identified by the requirement it violates and the exact
  # input, not by a scenario name, so it stays recognized however the
  # scenario was generated.
  class Baseline
    FORMAT = 1

    def self.load(path)
      return new([]) unless path && File.exist?(path)

      data = JSON.parse(File.read(path, encoding: "UTF-8"))
      raise ArgumentError, "#{path}: unknown baseline format #{data["format"].inspect}" unless data["format"] == FORMAT

      new(data.fetch("failures"))
    end

    def self.key(requirement, input)
      "#{requirement} #{Bytes.hex(input)}"
    end

    def initialize(entries)
      @entries = entries
      @keys = entries.to_h { |e| ["#{e.fetch("requirement")} #{e.fetch("input_hex")}", true] }
    end

    def size = @entries.length

    def known?(requirement, input)
      @keys.key?(self.class.key(requirement, input))
    end

    # Is every failure of this result already recorded?
    def covers?(result)
      result.failures.all? { |f| known?(f.requirement, result.scenario.input) }
    end

    # Write a baseline recording every failure in +results+.
    def self.write(path, server:, results:)
      failures = results.select(&:fail?).flat_map do |r|
        r.failures.map(&:requirement).uniq.map do |requirement|
          { "requirement" => requirement, "input_hex" => Bytes.hex(r.scenario.input),
            "input" => Bytes.show(r.scenario.input), "scenario" => r.scenario.id }
        end
      end
      failures = failures.uniq { |f| [f["requirement"], f["input_hex"]] }.sort_by { |f| [f["requirement"], f["input_hex"]] }
      File.write(path, "#{JSON.pretty_generate("format" => FORMAT, "server" => server, "failures" => failures)}\n")
      failures.length
    end
  end
end
