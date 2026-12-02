# frozen_string_literal: true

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

Rake::TestTask.new(:test) do |t|
  t.libs << "lib" << "test"
  t.test_files = FileList["test/**/*_test.rb"]
  t.warning = false
end
task test: :oracle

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

# CI runs this, and results, on every push to main
# (.github/workflows/baselines.yml).
desc "Record each server's current failures as its conformance baseline"
task baseline: :oracle do
  SERVERS.each do |server|
    sh "bundle exec exe/rack-proof run --server #{server} --seed 20261202 --count 600 " \
       "--baseline baselines/#{server}.json --update-baseline --no-shrink > /dev/null"
  end
end

desc "Regenerate RESULTS.md, the comparative conformance results"
task results: :oracle do
  sh "bundle exec exe/rack-proof compare --servers #{SERVERS.join(",")} > tmp-results.md"
  header = <<~TEXT
    # Conformance results

    Results of Rack Proof #{File.read("lib/rack_proof/version.rb")[/"(.+)"/, 1]} for the servers it currently targets.
    CI publishes this file for every push to main, as the `results` artifact
    of the "Baselines and results" workflow; `rake results` writes it locally.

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

task default: %i[proofs test]
