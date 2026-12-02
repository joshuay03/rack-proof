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

desc "Record Puma's current failures as its conformance baseline"
task baseline: :oracle do
  sh "bundle exec exe/rack-proof run --server puma --seed 20261202 --count 400 " \
     "--baseline baselines/puma.json --update-baseline --no-shrink > /dev/null"
end

task default: %i[proofs test]
