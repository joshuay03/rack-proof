# frozen_string_literal: true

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
      @checker = Checker.new(method(:mandatory?))
    end

    def run(scenarios)
      scenarios.map do |scenario|
        result = run_one(scenario)
        yield result if block_given?
        result
      end
    end

    def run_one(scenario)
      verdict = @oracle.judge(scenario.input)
      if verdict.unsupported?
        return Result.new(scenario: scenario, verdict: verdict, status: :unsupported,
                          failures: [], recommendations: [])
      end

      leaves = verdict.flatten
      exchange = Client.exchange(@server.host, @server.port, scenario.chunks,
                                 timeout: timeout_for(leaves), gap: @gap,
                                 head_only: leaves.any? { |v| v.accept? && v.request.method == "HEAD" })
      records = drain_observations
      findings = @checker.check(verdict, exchange, records.map { |r| JSON.parse(r) }, records)
      failures, recommendations = findings.partition { |f| mandatory?(f.requirement) }
      Result.new(scenario: scenario, verdict: verdict, status: failures.empty? ? :pass : :fail,
                 failures: failures, recommendations: recommendations)
    end

    private

    def mandatory?(requirement_id)
      @oracle.requirements.fetch(requirement_id).level == :must
    end

    # How long to wait for a response: as long as the most patient permitted
    # outcome needs.
    def timeout_for(leaves)
      if leaves.any?(&:accept?) then @timeouts.accept
      elsif leaves.any?(&:reject?) then @timeouts.reject
      else @timeouts.quiet
      end
    end

    # Everything the application logged since the previous scenario. A
    # well-formed marker request is sent first and awaited, so that an
    # invocation still in flight when the scenario's connection closed is
    # attributed to this scenario rather than the next.
    def drain_observations
      token = SecureRandom.hex(8)
      marker = "#{ProbeApp::SYNC_PREFIX}#{token}"
      Client.exchange(@server.host, @server.port,
                      ["GET #{marker} HTTP/1.1\r\nHost: rack-proof\r\nConnection: close\r\n\r\n"],
                      timeout: @timeouts.sync)
      deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + @timeouts.sync
      loop do
        data = File.binread(@server.observation_log).byteslice(@offset..)
        lines = data.byteslice(0, (data.rindex("\n") || -1) + 1).lines(chomp: true)
        index = lines.index { |line| line.include?(marker.unpack1("H*")) }
        if index
          @offset += lines[0..index].sum { |line| line.bytesize + 1 }
          return lines[0...index].reject { |line| sync_record?(line) }
        end
        if Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline
          raise "the server stopped answering well-formed requests:\n#{@server.output}"
        end

        sleep 0.005
      end
    end

    def sync_record?(line)
      path = JSON.parse(line).dig("env", "PATH_INFO")
      path && Bytes.unhex(path).start_with?(ProbeApp::SYNC_PREFIX)
    end
  end
end
