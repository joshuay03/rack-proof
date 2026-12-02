# frozen_string_literal: true

require "json"
require_relative "bytes"

module RackProof
  # One conformance scenario: the exact octets a client sends, and how they
  # are split across writes. A scenario carries no expectation; that comes
  # from the oracle. +expect+ is an optional pin of the oracle's verdict kind
  # for hand-authored scenarios, used only to notice when the specification
  # changes its mind.
  Scenario = Data.define(:id, :input, :splits, :description, :expect) do
    def initialize(id:, input:, splits: [], description: nil, expect: nil)
      input = input.b
      splits = splits.map(&:to_i).select { |i| i.positive? && i < input.bytesize }.uniq.sort
      super
    end

    # The fragments written to the socket, in order.
    def chunks
      bounds = [0, *splits, input.bytesize]
      bounds.each_cons(2).map { |a, b| input.byteslice(a, b - a) }.reject(&:empty?)
    end

    def with(**changes)
      self.class.new(**to_h, **changes)
    end

    # Load hand-authored scenarios from a JSON file. Each entry has an "id", an
    # optional "description" and "expect", and either "input" (a JSON string;
    # escape CRLF as \r\n) or "input_hex" for octets that are not valid UTF-8.
    def self.load_file(path)
      data = JSON.parse(File.read(path, encoding: "UTF-8"))
      data.fetch("scenarios").map do |s|
        input = s.key?("input_hex") ? Bytes.unhex(s.fetch("input_hex")) : s.fetch("input")
        new(id: s.fetch("id"), input: input, splits: s.fetch("splits", []),
            description: s["description"], expect: s["expect"]&.to_sym)
      end
    end

    def self.load_dir(dir)
      Dir.glob(File.join(dir, "**", "*.json")).sort.flat_map { |f| load_file(f) }
    end
  end
end
