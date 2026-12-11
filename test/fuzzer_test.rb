# frozen_string_literal: true

require "tmpdir"
require "stringio"
require_relative "test_helper"
require "rack_proof/cli"

class FuzzerTest < Minitest::Test
  include RackProofTest

  def with_cov_oracle
    cov = RackProof::Fuzzer::CoverageOracle.new
    yield cov
  ensure
    cov&.close
  end

  def test_coverage_oracle_tracks_lean_edges_and_symbols
    with_cov_oracle do |cov|
      initial = cov.stats
      assert_operator initial[:total], :>, 1000
      assert_equal 0, initial[:covered]

      r1 = cov.eval("GET / HTTP/1.1\r\nHost: example.com\r\n\r\n")
      assert_equal :accept, r1.verdict
      assert_operator r1.new_edges.size, :>, 100
      assert(r1.new_symbols.any? { |s| s.start_with?("RackProof.") },
             "expected demangled RackProof.* symbols, got #{r1.new_symbols.first(10).inspect}")

      r2 = cov.eval("GET / HTTP/1.1\r\nHost: example.com:abc\r\n\r\n")
      assert_equal :reject, r2.verdict
      assert_equal "HTTP-HOST-INVALID", r2.requirement
      refute_empty r2.new_edges
      assert_includes r2.new_symbols, "RackProof.Rack.isHostValue"
      assert_operator r2.covered, :>, r1.covered

      # Warm any lazy closed-constant initialization and confirm repeated calls discover 0 new edges.
      cov.eval("GET / HTTP/1.1\r\nHost: example.com:abc\r\n\r\n")
      r3 = cov.eval("GET / HTTP/1.1\r\nHost: example.com:abc\r\n\r\n")
      assert_empty r3.new_edges

      # Reset clears global coverage.
      reset = cov.reset!
      assert_equal 0, reset[:covered]
      assert_equal initial[:total], reset[:total]
    end
  end

  def test_coverage_oracle_tracks_response_checking_edges
    with_cov_oracle do |cov|
      req = "GET / HTTP/1.1\r\nHost: example.com\r\n\r\n"
      good = "HTTP/1.1 200 OK\r\ndate: Thu, 01 Jan 1970 00:00:00 GMT\r\ncontent-type: text/plain\r\ncontent-length: 2\r\n\r\nok"
      bad = "HTTP/1.1 200 OK\r\ncontent-length: abc\r\n\r\nok"

      r1 = cov.eval_response(request: req, message: good, from: 0, to: 0)
      assert_equal 0, r1.violations
      refute_empty r1.new_edges

      r2 = cov.eval_response(request: req, message: bad, from: 0, to: 0)
      assert_operator r2.violations, :>, 0
      refute_empty r2.new_edges
    end
  end

  def test_minimizer_shrinks_input_while_preserving_target_edges
    with_cov_oracle do |cov|
      fuzzer = RackProof::Fuzzer.new(oracle: cov, seed: 42)
      base_seed = RackProof::Scenario.new(id: "seed/get", input: "GET / HTTP/1.1\r\nHost: example.com\r\n\r\n")
      fuzzer.seed!([base_seed])

      padded = "GET / HTTP/1.1\r\nX-Pad-1: aaaaaaaaaa\r\nX-Pad-2: bbbbbbbbbb\r\nHost: example.com:abc\r\nX-Pad-3: cccccccccc\r\n\r\nEXTRA_BODY_BYTES"
      res = cov.eval(padded, commit: true)
      refute_empty res.new_edges

      # Re-probe to isolate edges that are deterministically hit.
      probe = cov.probe(padded, target_edges: res.new_edges)
      host_edges = probe.hit_edges
      refute_empty host_edges

      minimized = fuzzer.minimize(padded, target_edges: host_edges)
      assert_operator minimized.bytesize, :<, padded.bytesize
      assert cov.probe(minimized, target_edges: host_edges).hits_all,
             "minimized input #{minimized.inspect} must preserve all target edges"
    end
  end

  def test_fuzzer_discovers_new_branches_and_exports_valid_scenarios
    with_cov_oracle do |cov|
      fuzzer = RackProof::Fuzzer.new(oracle: cov, seed: 20_261_202, minimize: true)
      seeds = [
        RackProof::Scenario.new(id: "seed/get", input: "GET / HTTP/1.1\r\nHost: example.com\r\n\r\n"),
        RackProof::Scenario.new(id: "seed/post", input: "POST / HTTP/1.1\r\nHost: example.com\r\nContent-Length: 2\r\n\r\nhi")
      ]
      fuzzer.seed!(seeds)
      summary = fuzzer.run(iterations: 80)

      assert_operator summary.final_covered, :>, summary.baseline_covered
      refute_empty summary.discoveries

      Dir.mktmpdir do |dir|
        export_path = File.join(dir, "fuzz-discovered.json")
        count = RackProof::Fuzzer.export_scenarios(summary.discoveries, export_path)
        assert_equal summary.discoveries.size, count

        loaded = RackProof::Scenario.load_file(export_path)
        assert_equal count, loaded.size

        loaded.each do |scenario|
          actual = oracle.judge(scenario.input, respond: scenario.respond).kind
          assert_equal scenario.expect, actual,
                       "exported scenario #{scenario.id} expect pin #{scenario.expect} != oracle #{actual}"
        end
      end
    end
  end

  def test_cli_fuzz_json_export_and_server_run
    Dir.mktmpdir do |dir|
      seed_file = File.join(dir, "seeds.json")
      File.write(seed_file, JSON.generate(
        "scenarios" => [
          { "id" => "s1", "input" => "GET / HTTP/1.1\r\nHost: example.com\r\n\r\n", "expect" => "accept" }
        ]
      ))
      export_file = File.join(dir, "out.json")

      out = StringIO.new
      err = StringIO.new
      status = RackProof::CLI.new(
        ["fuzz", "--seed", "7", "--iterations", "40", "--scenarios", dir, "--export", export_file, "--format", "json"],
        out: out, err: err
      ).run

      assert_equal 0, status, err.string
      data = JSON.parse(out.string)
      assert_equal 7, data["seed"]
      assert_equal 40, data["iterations"]
      assert_operator data["final_covered"], :>, data["baseline_covered"]
      assert File.exist?(export_file)
      refute_empty RackProof::Scenario.load_file(export_file)
    end
  end
end
