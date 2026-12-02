# frozen_string_literal: true

require_relative "test_helper"
require_relative "varar_speedups"
require "varar/minitest"

# Every Markdown file under docs/ is executable: its examples are run through
# the Ruby harness and the Lean oracle, so the documentation cannot drift from
# the implementation.
Varar::Minitest.generate_tests(Object, root: File.expand_path("..", __dir__))
