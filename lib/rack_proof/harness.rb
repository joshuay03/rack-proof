# frozen_string_literal: true

require "fileutils"
require "json"
require "securerandom"
require_relative "client"
require_relative "checker"
require_relative "probe_app"

module RackProof
  # The outcome of one scenario against one server.
  #
  # +status+ is :pass, :fail or :unsupported. A scenario the oracle does not
  # cover is :unsupported and is never counted as a pass. +failures+ are
  # findings against mandatory requirements; +recommendations+ are findings
  # against "should"-level requirements and do not fail a scenario.
  Result = Data.define(:scenario, :verdict, :status, :failures, :recommendations) do
    def pass? = status == :pass
    def fail? = status == :fail
    def unsupported? = status == :unsupported
  end

  # Runs scenarios against a started server and collects results.
  class Harness
    Timeouts = Data.define(:accept, :reject, :quiet, :sync) do
      def initialize(accept: 5.0, reject: 2.0, quiet: 0.25, sync: 5.0) = super
    end

    attr_reader :oracle

    def initialize(oracle:, server:, timeouts: Timeouts.new, gap: 0.002)
      @oracle = oracle
      @server = server
      @timeouts = timeouts
      @gap = gap
      @offset = 0
    end

    def run(scenarios)
      scenarios.map do |scenario|
        result = run_one(scenario)
        yield result if block_given?
        result
      end
    end

    # Run +scenarios+ across several harnesses, each with a server of its
    # own, taking the next scenario as each becomes free. Most of a scenario's
    # time is spent waiting on the server, so this divides the time a run
    # takes. Results come back in the order of +scenarios+.
    def self.side_by_side(harnesses, scenarios)
      return harnesses.first.run(scenarios) if harnesses.length == 1

      queue = Queue.new
      scenarios.each_with_index { |scenario, i| queue << [scenario, i] }
      queue.close
      results = Array.new(scenarios.length)
      harnesses.map do |harness|
        Thread.new do
          while (item = queue.pop)
            results[item[1]] = harness.run_one(item[0])
          end
        end
      end.each(&:join)
      results
    end

    def run_one(scenario)
      verdict = @oracle.judge(scenario.input, respond: scenario.respond)
      if verdict.unsupported?
        return Result.new(scenario: scenario, verdict: verdict, status: :unsupported,
                          failures: [], recommendations: [])
      end

      gate = gate_for(scenario.respond)
      @server.respond_with(scenario.respond, gate: gate)
      plan = scenario.steps || [Step.new(parts: scenario.chunks.map { |c| [c, @gap] }, wait_for_response: false)]
      exchange = Client.exchange(@server.host, @server.port, plan, expect: expectation(verdict, scenario.input),
                                 timeout: timeout_for(verdict), quiet: @timeouts.quiet,
                                 half_close: scenario.half_close,
                                 on_read: gate && gate_keeper(gate, scenario.respond, verdict))
      records = drain_observations
      checker = Checker.new(method(:mandatory?), input: scenario.input, respond: scenario.respond,
                            judge_response: @oracle.method(:check_response))
      findings, unsupported = checker.check(verdict, exchange, records)
      if unsupported
        return Result.new(scenario: scenario, verdict: verdict, status: :unsupported, failures: [], recommendations: [])
      end

      failures, recommendations = findings.partition { |f| mandatory?(f.requirement) }
      Result.new(scenario: scenario, verdict: verdict, status: failures.empty? ? :pass : :fail,
                 failures: failures, recommendations: recommendations)
    ensure
      @server.respond_with(nil)
      FileUtils.rm_f([gate, "#{gate}.hints"]) if gate
    end

    # What a client does on every read when the application waits at the
    # gate: once a complete 103 has arrived it creates +gate+.hints, and
    # once the first part of the content has, +gate+ itself. A server that
    # holds either back until the application has produced more never gets
    # the gate opened, and the application reports that its wait ran out.
    # Only what has arrived is looked at; whether the wait had to succeed is
    # the oracle's to say. +head+ says how the response is framed (see
    # ResponseParser.parse).
    def self.gate_keeper(gate, respond, head: false)
      first = Array(respond).find(&:gated?)&.first_part
      opened = {}
      release = ->(path) { opened[path] ||= File.write(path, "") }
      lambda do |raw|
        response, = ResponseParser.parse(raw, 0, head: head, closed: false)
        next unless response

        release.call("#{gate}.hints") if response.interim.any? { |i| i.status == 103 }
        next if response.status.nil? || response.body.empty?

        release.call(gate) if first.nil? || first.empty? || response.body.start_with?(first)
      end
    end

        private

    # The file a gated response waits for, when the application is told to
    # wait at all. One gate serves the scenario.
    def gate_for(respond)
      return nil unless Array(respond).any?(&:gated?)

      File.join(File.dirname(@server.observation_log), "gate-#{SecureRandom.hex(8)}")
    end

    def gate_keeper(gate, respond, verdict)
      method = verdict.leaves.find(&:accept?)&.request&.method
      self.class.gate_keeper(gate, respond, head: { "HEAD" => true, "CONNECT" => :connect }.fetch(method, false))
    end

    def mandatory?(requirement_id)
      @oracle.requirements.fetch(requirement_id).level == :must
    end

    # How long to wait for a response: as long as the most patient permitted
    # outcome needs.
    def timeout_for(verdict)
      leaves = verdict.each_on_connection.to_a
      if leaves.any?(&:accept?) then @timeouts.accept
      elsif leaves.any?(&:reject?) then @timeouts.reject
      else @timeouts.quiet
      end
    end

    # What the client waits for: the most responses any path through the
    # verdict produces, whether each answers a HEAD request, and whether that
    # path ends with a required close. Purely a reading of the verdict tree.
    def expectation(verdict, input)
      # The most responses, and among those a path that ends with a required
      # close, so the client waits long enough to see it.
      best = paths(verdict, 0, input).max_by { |count, _, close| [count, close ? 1 : 0] } || [0, [], false]
      Client::Expectation.new(responses: best[0], head: best[1], close: best[2])
    end

    # [responses, head flags, ends with close] for every path.
    def paths(verdict, offset, input)
      case verdict.kind
      when :choice
        verdict.alternatives.flat_map { |a| paths(Oracle::Verdict.from(a.raw.merge("continuations" => verdict.raw.fetch("continuations", []))), offset, input) }
      when :discouraged
        paths(Oracle::Verdict.from(verdict.outcome.raw.merge("continuations" => verdict.raw.fetch("continuations", []))), offset, input)
      when :accept, :reject
        head = if verdict.accept?
                 { "HEAD" => true, "CONNECT" => :connect }.fetch(verdict.request.method, false)
               else
                 input.byteslice(offset..).to_s.start_with?("HEAD ")
               end
        after = verdict.after
        rest = if after&.kind == :next && (next_verdict = verdict.continuations[after.offset])
                 paths(next_verdict, offset + after.offset, input)
               else
                 [[0, [], after&.kind == :close]]
               end
        rest.map { |count, heads, close| [count + 1, [head, *heads], close] }
      else
        [[0, [], false]]
      end
    end

    # Everything the application logged since the previous scenario. A
    # well-formed marker request is sent first and awaited, so that an
    # invocation still in flight when the scenario's connection closed is
    # attributed to this scenario rather than the next.
    def drain_observations
      token = SecureRandom.hex(8)
      marker = "#{ProbeApp::SYNC_PREFIX}#{token}"
      sync = Step.new(parts: [["GET #{marker} HTTP/1.1\r\nHost: rack-proof\r\nConnection: close\r\n\r\n".b, 0]],
                      wait_for_response: false)
      Client.exchange(@server.host, @server.port, [sync],
                      expect: Client::Expectation.new(responses: 1, head: [false], close: false),
                      timeout: @timeouts.sync, quiet: 0)
      deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + @timeouts.sync
      loop do
        data = File.binread(@server.observation_log).byteslice(@offset..)
        lines = data.byteslice(0, (data.rindex("\n") || -1) + 1).lines(chomp: true)
        index = lines.index { |line| line.include?(marker.unpack1("H*")) }
        if index
          @offset += lines[0..index].sum { |line| line.bytesize + 1 }
          return merge_late(lines[0...index].reject { |line| sync_record?(line) })
        end
        if Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline
          raise "the server stopped answering well-formed requests:\n#{@server.output}"
        end

        sleep 0.005
      end
    end

    # Fold the facts of late records (written when the server was done with a
    # body or called back) into the invocation record they belong to.
    def merge_late(lines)
      parsed = lines.map { |line| JSON.parse(line) }
      records = parsed.reject { |r| r.key?("late") }
      parsed.select { |r| r.key?("late") }.each do |late|
        record = records.find { |r| r["id"] == late["late"] } or next
        record["facts"] = record.fetch("facts", {}).merge(late.fetch("facts"))
      end
      records.map { |r| JSON.generate(r) }
    end

    def sync_record?(line)
      path = JSON.parse(line).dig("env", "PATH_INFO")
      path && Bytes.unhex(path).start_with?(ProbeApp::SYNC_PREFIX)
    end
  end
end
