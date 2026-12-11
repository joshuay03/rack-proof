# frozen_string_literal: true

module RackProof
  # One way in which an observation is not permitted by the oracle's verdict.
  Finding = Data.define(:requirement, :message, :expected, :observed)

  # Thin adapter over the verified Lean conformance checker (`op: "check"` in
  # `RackProof.Rack.Check`).
  #
  # Response stream framing, pattern and constraint matching, verdict-tree
  # search, and branch scoring all run inside Lean. Ruby performs only socket
  # I/O, process control, and marshaling transcripts to the oracle.
  class Checker
    # +mandatory+ and +category_of+ are accepted for caller compatibility;
    # requirement metadata and mode filtering live in Lean.
    # +input+ is every octet the client sent, +respond+ the response the
    # application was told to give (nil for its default).
    # +judge_response+, when non-nil, enables response-as-written checking
    # (`judgeResponse`); without it only verdict expectations are checked.
    def initialize(mandatory = nil, input: "".b, respond: nil, judge_response: nil,
                   mode: :rack, category_of: nil, oracle: nil)
      @mandatory = mandatory
      @input = input.b
      @respond = respond
      @judge_written = !judge_response.nil?
      @mode = mode
      @category_of = category_of
      @oracle = oracle || oracle_from(judge_response)
    end

    # +records+ are the probe application's log lines for this scenario, in
    # order. Returns [findings, unsupported?].
    def check(_verdict, exchange, records)
      (@oracle || self.class.default_oracle).check(
        input: @input,
        exchange: exchange,
        records: records,
        respond: @respond,
        mode: @mode,
        judge_written: @judge_written
      )
    end

    def self.default_oracle
      @default_oracle ||= Oracle.new
    end

    private

    def oracle_from(judge_response)
      return nil unless judge_response.respond_to?(:receiver)

      receiver = judge_response.receiver
      receiver.is_a?(Oracle) ? receiver : nil
    end
  end
end
