# frozen_string_literal: true

require "fileutils"
require "rake/testtask"

ORACLE = "formal/.lake/build/bin/rackproof-oracle"

desc "Build the Lean specification, proofs and oracle"
task :oracle do
  sh "cd formal && lake build"
end

desc "Check that every proof is complete and uses only the standard axioms"
task proofs: :oracle do
  sh "script/check-proofs"
end

# Every test, in one process. `rake ci` runs the same tests faster.
Rake::TestTask.new(:test) do |t|
  t.libs << "lib" << "test"
  t.test_files = FileList["test/**/*_test.rb"]
  t.warning = false
end
task test: :oracle

# The tests that start no server: the oracle, the harness, the audits and the
# documentation's structure. The Varar documentation and the conformance
# tests, which run servers, are left to CI and `rake ci`.
FAST_TESTS = (FileList["test/*_test.rb"] - %w[test/conformance_test.rb test/varar_test.rb]).freeze

def ruby_tests(files, env = {})
  [env, "ruby", "-Ilib", "-Itest", "-e", "ARGV.each { |f| require File.expand_path(f) }", *files]
end

# Run commands side by side, each with its output in tmp/logs/, and fail
# with the output of any that fails.
def side_by_side(commands)
  FileUtils.mkdir_p("tmp/logs")
  started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
  running = commands.to_h do |name, command|
    log = "tmp/logs/#{name}.log"
    [Process.spawn(*command, out: log, err: %i[child out]), [name, log]]
  end
  failed = []
  until running.empty?
    pid, status = Process.wait2
    name, log = running.delete(pid)
    seconds = Process.clock_gettime(Process::CLOCK_MONOTONIC) - started
    summary = File.readlines(log).grep(/\d+ runs, |axiom audit/).last&.strip
    puts format("%-12s %5.1fs  %s  %s", name, seconds, status.success? ? "ok    " : "FAILED", summary)
    failed << [name, log] unless status.success?
  end
  failed.each { |name, log| puts "\n---- #{name} ----", File.read(log) }
  abort "failed: #{failed.map(&:first).join(", ")}" unless failed.empty?
end

# The fast tests in two processes of about equal length.
FAST_HALVES = [%w[test/oracle_test.rb test/harness_test.rb test/varar_speedups_test.rb],
               FAST_TESTS - %w[test/oracle_test.rb test/harness_test.rb test/varar_speedups_test.rb]].freeze

desc "The quick local checks (the default): proofs and the tests that start no server"
task check: :oracle do
  side_by_side("proofs" => ["script/check-proofs"],
               "fast tests" => ruby_tests(FAST_HALVES[0]), "fast tests 2" => ruby_tests(FAST_HALVES[1]))
end

desc "Everything CI runs, side by side: proofs, all tests and the documentation"
task ci: :oracle do
  side_by_side(
    "proofs" => ["script/check-proofs"],
    "fast tests" => ruby_tests(FAST_TESTS),
    "docs" => ruby_tests(%w[test/varar_test.rb]),
    "conformance0" => ruby_tests(%w[test/conformance_test.rb], "CONFORMANCE_SHARD" => "0/2"),
    "conformance1" => ruby_tests(%w[test/conformance_test.rb], "CONFORMANCE_SHARD" => "1/2")
  )
end

SERVERS = %w[puma falcon pitchfork].freeze

desc "Fail unless the servers under test are at their latest released versions"
task :latest do
  sh "bundle outdated #{SERVERS.join(" ")}"
end

desc "Check Puma, Falcon and Pitchfork against their recorded baselines"
task servers: :oracle do
  sh({ "RACK_PROOF_SERVERS" => "1" },
     "bundle exec ruby -Ilib -Itest test/conformance_test.rb -n /has_no_failures_outside_its_baseline/")
end

# CI runs baseline:<server> for each server side by side, and then results,
# on every push to main (.github/workflows/baselines.yml).
SERVERS.each do |server|
  desc "Record #{server}'s current failures as its baseline, with its report in tmp/reports/"
  task "baseline:#{server}" => :oracle do
    FileUtils.mkdir_p("tmp/reports")
    sh "bundle exec exe/rack-proof run --server #{server} --seed 20261202 --count 600 --jobs 4 " \
       "--baseline baselines/#{server}.json --update-baseline --no-shrink --format json > tmp/reports/#{server}.json"
  end
end

desc "Record each server's current failures as its conformance baseline"
task baseline: SERVERS.map { |server| "baseline:#{server}" }

desc "Write RESULTS.md, the comparative results, from the reports `rake baseline` leaves in tmp/reports/"
task :results do
  reports = SERVERS.map { |server| "tmp/reports/#{server}.json" }
  missing = reports.reject { |report| File.exist?(report) }
  abort "rake results needs #{missing.join(", ")}: run rake baseline first" unless missing.empty?
  sh "bundle exec exe/rack-proof compare --reports #{reports.join(",")} > tmp-results.md"
  header = <<~TEXT
    # Conformance results

    Results of Rack Proof #{File.read("lib/rack_proof/version.rb")[/"(.+)"/, 1]} for the servers it currently targets.
    CI publishes this file for every push to main, as the `results` artifact
    of the "Baselines and results" workflow; `rake baseline results` writes it locally.

    Read these with the scope in mind. The specification covers HTTP/1.0
    and HTTP/1.1 connections: every request a connection carries, with its
    body, what the application observes, and every response the server
    writes; TLS, HTTP/2 and HTTP/3 are outside it. A pass is evidence of
    conformance within that domain, not a proof of correctness, and
    "unsupported" scenarios say nothing about a server either way. Security
    policy requirements are provisional project policy, not RFC or Rack
    requirements.

  TEXT
  File.write("RESULTS.md", header + File.read("tmp-results.md"))
  rm "tmp-results.md"
end

task default: :check
