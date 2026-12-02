# frozen_string_literal: true

require_relative "lib/rack_proof/version"

Gem::Specification.new do |spec|
  spec.name = "rack-proof"
  spec.version = RackProof::VERSION
  spec.authors = ["Nate Berkopec"]
  spec.summary = "Conformance checking of Ruby web servers against a Lean specification"
  spec.description = "An executable formal specification of the relationship between HTTP clients " \
                     "and Rack applications, and a harness that checks unmodified servers against it."
  spec.homepage = "https://github.com/nateberkopec/rack-proof"
  spec.required_ruby_version = ">= 3.3"

  # The harness has no runtime gem dependencies. The oracle is a Lean
  # executable built from formal/ with `lake build`; it is not prebuilt here.
  spec.files = Dir["lib/**/*", "exe/*", "scenarios/**/*.json", "baselines/*.json",
                   "formal/**/*.{lean,toml}", "formal/lean-toolchain", "sources/*", "README.md", "RESULTS.md"]
               .reject { |path| path.start_with?("formal/.lake/") }
  spec.bindir = "exe"
  spec.executables = ["rack-proof"]
end
