# frozen_string_literal: true

require "json"
require_relative "bytes"

module RackProof
  # One way in which an observation is not permitted by the oracle's verdict.
  Finding = Data.define(:requirement, :message, :expected, :observed)

  # Compares what happened with what the oracle permits.
  #
  # Every comparison here is mechanical: is the observed value among the
  # values the oracle listed? Which values are permitted, and under which
  # requirement, is decided in Lean.
  module Checker
    module_function

    # +observations+ are the parsed records the probe application logged
    # during the scenario, +exchange+ is what the client saw.
    def check(verdict, exchange, observations, raw_records)
      case verdict.kind
      when :accept then check_accept(verdict, exchange, observations, raw_records)
      when :reject then check_reject(verdict, exchange, observations)
      when :incomplete then check_incomplete(verdict, observations)
      else raise ArgumentError, "nothing to check for a #{verdict.kind} verdict"
      end
    end

    def check_accept(verdict, exchange, observations, raw_records)
      unless observations.length == 1
        return [Finding.new(requirement: verdict.invoke_requirement,
                            message: "the application was invoked #{times(observations.length)}",
                            expected: "exactly one invocation",
                            observed: describe_exchange(exchange))]
      end

      env = observations.first.fetch("env").transform_values { |hex| Bytes.unhex(hex) }
      findings = []
      verdict.env.each do |expectation|
        observed = env[expectation.key]
        next if expectation.permitted.include?(observed)
        next if observed.nil? && expectation.presence == :optional

        missing_recommended = observed.nil? && expectation.presence == :recommended
        findings << Finding.new(
          requirement: missing_recommended ? expectation.presence_requirement : expectation.requirement,
          message: observed ? "#{expectation.key} is not a permitted value" : "#{expectation.key} is absent",
          expected: expectation.permitted.map { |v| quote(v) }.join(" or "),
          observed: observed ? quote(observed) : "(absent)"
        )
      end
      verdict.absent.each do |key, requirement|
        next unless env.key?(key)

        findings << Finding.new(requirement: requirement, message: "#{key} must not be present",
                                expected: "(absent)", observed: quote(env[key]))
      end
      extra = env.keys.select { |k| k.start_with?("HTTP_") } - verdict.http_keys -
              verdict.absent.map(&:first)
      extra.sort.each do |key|
        findings << Finding.new(requirement: verdict.http_keys_requirement,
                                message: "#{key} does not correspond to a request header field",
                                expected: "(absent)", observed: quote(env[key]))
      end
      findings.concat(check_delivery(verdict, exchange, raw_records.first))
    end

    def check_delivery(verdict, exchange, record)
      head_only = verdict.request.method == "HEAD"
      problem =
        if !exchange.response? then "no response arrived"
        elsif exchange.status != 200 then "the response status is #{exchange.status}"
        elsif !head_only && exchange.body != record then "the response body is not the application's"
        end
      return [] unless problem

      [Finding.new(requirement: verdict.response_requirement, message: problem,
                   expected: head_only ? "status 200" : "status 200 with the application's body",
                   observed: describe_exchange(exchange))]
    end

    def check_reject(verdict, exchange, observations)
      findings = []
      unless observations.empty?
        findings << Finding.new(requirement: verdict.requirement,
                                message: "the application was invoked #{times(observations.length)}",
                                expected: "no invocation (#{verdict.detail})",
                                observed: describe_exchange(exchange))
      end
      permitted, expected =
        case verdict.response
        when "status-400" then [exchange.status == 400, "a 400 response"]
        when "error-or-close"
          [(exchange.response? && exchange.status >= 400) || (!exchange.response? && exchange.closed),
           "a 4xx or 5xx response, or the connection closed"]
        else raise ArgumentError, "unknown response constraint #{verdict.response.inspect}"
        end
      unless permitted
        findings << Finding.new(requirement: verdict.requirement,
                                message: "the response is not permitted (#{verdict.detail})",
                                expected: expected, observed: describe_exchange(exchange))
      end
      findings
    end

    def check_incomplete(verdict, observations)
      return [] if observations.empty?

      [Finding.new(requirement: verdict.requirement,
                   message: "the application was invoked #{times(observations.length)} before the head was complete",
                   expected: "no invocation", observed: "invocation")]
    end

    def times(count)
      count == 1 ? "once" : "#{count} times"
    end

    def quote(bytes)
      "\"#{Bytes.show(bytes)}\""
    end

    def describe_exchange(exchange)
      if exchange.response? then "response with status #{exchange.status}"
      elsif exchange.closed then "connection closed without a response"
      else "no response within the time limit"
      end
    end
  end
end
