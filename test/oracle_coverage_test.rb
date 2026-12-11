# frozen_string_literal: true

require "tmpdir"
require_relative "test_helper"

class OracleCoverageTest < Minitest::Test
  include RackProofTest

  def test_parse_lean_declarations_covers_http_and_rack_modules
    decls = RackProof::OracleCoverage.parse_lean_declarations
    modules = decls.map(&:module_name).uniq.sort

    expected_modules = %w[
      RackProof.HTTP.Body
      RackProof.HTTP.Head
      RackProof.HTTP.Lines
      RackProof.Rack.Check
      RackProof.Rack.Connection
      RackProof.Rack.Interpret
      RackProof.Rack.Response
    ]
    assert_equal expected_modules, modules

    names = decls.map(&:qualified_name)
    assert_includes names, "RackProof.HTTP.scan"
    assert_includes names, "RackProof.Rack.isHostValue"
    assert_includes names, "RackProof.Rack.decimal?"
    assert_includes names, "RackProof.Rack.judgeWritten"
    assert_includes names, "RackProof.Rack.judgeResponse.go"
  end

  def test_map_symbol_attributes_helpers_and_filters_boilerplate
    decls = RackProof::OracleCoverage.parse_lean_declarations
    by_mod = decls.group_by(&:module_name)

    interpret = by_mod.fetch("RackProof.Rack.Interpret")
    check = by_mod.fetch("RackProof.Rack.Check")
    lines = by_mod.fetch("RackProof.HTTP.Lines")

    # Direct, ?-mangled, lambda, and specialized stdlib helpers map back to their Lean declaration.
    assert_equal "RackProof.Rack.isHostValue",
                 RackProof::OracleCoverage.map_symbol("lp_RackProof_RackProof_Rack_isHostValue", interpret)&.qualified_name
    assert_equal "RackProof.Rack.decimal?",
                 RackProof::OracleCoverage.map_symbol("lp_RackProof_RackProof_Rack_decimal_x3f", interpret)&.qualified_name
    assert_equal "RackProof.Rack.decimal?",
                 RackProof::OracleCoverage.map_symbol("lp_RackProof_List_all___at___00RackProof_Rack_decimal_x3f_spec__0", interpret)&.qualified_name
    assert_equal "RackProof.Rack.checkExpectedValues",
                 RackProof::OracleCoverage.map_symbol(
                   "lp_RackProof_List_find_x3f___at___00__private_RackProof_Rack_Check_0__RackProof_Rack_checkExpectedValues_spec__0",
                   check
                 )&.qualified_name

    # Compiler-generated boilerplate is excluded.
    %w[
      initialize_RackProof_RackProof_HTTP_Lines
      Lines.c:_init_lp_RackProof_foo
      lp_RackProof_RackProof_HTTP_Scan_ctorIdx___impl
      lp_RackProof_RackProof_HTTP_Scan_ctorElim___redArg
      lp_RackProof_RackProof_Rack_BodyKind_ofNat
      lp_RackProof_RackProof_HTTP_instReprScan_repr
      lp_RackProof_RackProof_HTTP_scan___boxed
      lp_RackProof___private_RackProof_HTTP_Lines_0__RackProof_HTTP_scan_match__1_splitter
    ].each do |sym|
      assert_nil RackProof::OracleCoverage.map_symbol(sym, lines), "expected boilerplate symbol #{sym} to be ignored"
    end
  end

  def test_semantic_branch_filters_rc_checks_and_keeps_logic_branches
    refute RackProof::OracleCoverage.semantic_branch?("if (v_isSharedCheck_390_ == 0)")
    refute RackProof::OracleCoverage.semantic_branch?("if (v_isShared_349_ == 0)")
    refute RackProof::OracleCoverage.semantic_branch?("if (lean_is_exclusive(v_x_1_))")
    refute RackProof::OracleCoverage.semantic_branch?("if (lean_is_scalar(v_x_1_))")

    assert RackProof::OracleCoverage.semantic_branch?("if (lean_obj_tag(v_x_325_) == 0)")
    assert RackProof::OracleCoverage.semantic_branch?("if (v___x_334_ == 0)")
    assert RackProof::OracleCoverage.semantic_branch?("if (v_start_324_ == 0)")
  end

  def test_check_thresholds_and_format_text
    report = {
      "mode" => "full",
      "scenarios" => 10,
      "totals" => {
        "declarations_hit" => 8, "declarations_total" => 10, "declaration_percent" => 80.0,
        "lines_covered" => 75, "lines_total" => 100, "line_percent" => 75.0,
        "branches_covered" => 60, "branches_total" => 100, "branch_percent" => 60.0
      },
      "modules" => [
        {
          "module" => "RackProof.HTTP.Lines", "file" => "formal/RackProof/HTTP/Lines.lean",
          "declarations_hit" => 8, "declarations_total" => 10, "declaration_percent" => 80.0,
          "lines_covered" => 75, "lines_total" => 100, "line_percent" => 75.0,
          "branches_covered" => 60, "branches_total" => 100, "branch_percent" => 60.0
        }
      ],
      "unhit_declarations" => [
        { "module" => "RackProof.HTTP.Lines", "declaration" => "RackProof.HTTP.wire",
          "file" => "formal/RackProof/HTTP/Lines.lean", "line" => 20, "branches_total" => 2 }
      ],
      "partial_declarations" => [
        { "module" => "RackProof.HTTP.Lines", "declaration" => "RackProof.HTTP.scan",
          "file" => "formal/RackProof/HTTP/Lines.lean", "line" => 35,
          "branches_covered" => 17, "branches_total" => 20, "branch_percent" => 85.0,
          "unhit_branch_outcomes" => 3 }
      ]
    }

    assert_empty RackProof::OracleCoverage.check_thresholds(report, min_line: 70.0, min_branch: 55.0, min_decl: 75.0)
    errors = RackProof::OracleCoverage.check_thresholds(report, min_line: 80.0, min_branch: 65.0, min_decl: 90.0)
    assert_equal 3, errors.size
    assert_match(/line coverage 75\.0%/, errors[0])
    assert_match(/branch coverage 60\.0%/, errors[1])
    assert_match(/declaration coverage 80\.0%/, errors[2])

    text = RackProof::OracleCoverage.format_text(report)
    assert_includes text, "RackProof.HTTP.Lines"
    assert_includes text, "RackProof.HTTP.wire"
    assert_includes text, "RackProof.HTTP.scan"
    assert_includes text, "TOTAL"
  end

  # End-to-end test: build the instrumented oracle binary, measure coverage in
  # both :judge and :full modes, verify zero unmapped symbols, and prove that
  # branch coverage distinguishes single-branch vs multi-branch Host inputs
  # (the exact gap motivating issue #59).
  def test_instrumented_oracle_measures_branch_and_line_coverage
    begin
      RackProof::OracleCoverage.detect_toolchain
    rescue RackProof::OracleCoverage::ToolchainError => e
      skip e.message
    end

    cov = RackProof::OracleCoverage.new

    plain_get = RackProof::Scenario.new(id: "cov/plain", input: crlf("GET / HTTP/1.1\nHost: example.com\n\n"))
    ipv6_get = RackProof::Scenario.new(id: "cov/ipv6", input: crlf("GET / HTTP/1.1\nHost: [::1]:8080\n\n"))
    bad_port = RackProof::Scenario.new(id: "cov/bad-port", input: crlf("GET / HTTP/1.1\nHost: example.com:abc\n\n"))

    narrow = cov.measure(scenarios: [plain_get], mode: :judge)
    broad = cov.measure(scenarios: [plain_get, ipv6_get, bad_port], mode: :judge)

    assert_empty broad["unmapped_symbols"], "all compiled RackProof symbols should map to Lean declarations"
    narrow_host = narrow["declarations"].find { |d| d["declaration"] == "RackProof.Rack.isHostValue" }
    broad_host = broad["declarations"].find { |d| d["declaration"] == "RackProof.Rack.isHostValue" }

    refute_nil narrow_host
    refute_nil broad_host
    assert_operator broad_host["branches_covered"], :>, narrow_host["branches_covered"],
                    "adding IP-literal and invalid-port scenarios must cover more isHostValue branches"

    full = cov.measure(scenarios: [plain_get], mode: :full, jobs: 1)
    assert_empty full["unmapped_symbols"]
    by_mod = full["modules"].to_h { |m| [m["module"], m] }
    %w[RackProof.HTTP.Lines RackProof.HTTP.Head RackProof.Rack.Interpret
       RackProof.Rack.Connection RackProof.Rack.Response RackProof.Rack.Check].each do |mod|
      assert_operator by_mod.fetch(mod)["lines_covered"], :>, 0, "expected line coverage in #{mod}"
      assert_operator by_mod.fetch(mod)["branches_covered"], :>, 0, "expected branch coverage in #{mod}"
    end
  end
end
