# frozen_string_literal: true

require "json"
require "stringio"
require "tmpdir"
require_relative "test_helper"
require "rack_proof/cli"

class ReportTest < Minitest::Test
  include RackProofTest

  def sample_summaries
    [
      {
        "server" => "puma",
        "scenarios" => 100,
        "passed" => 90,
        "failed" => 8,
        "unsupported" => 2,
        "category_failures" => { "http" => 5, "rack" => 0, "security" => 3 },
        "violated" => {
          "HTTP-HOST-DUPLICATE" => { "count" => 5, "category" => "http" },
          "SEC-OBS-FOLD" => { "count" => 3, "category" => "security" }
        },
        "recommended" => { "HTTP-DATE-ORIGIN" => 2 }
      },
      {
        "server" => "falcon",
        "scenarios" => 100,
        "passed" => 96,
        "failed" => 2,
        "unsupported" => 2,
        "category_failures" => { "http" => 0, "rack" => 2, "security" => 0 },
        "violated" => {
          "RACK-ENV-PATH-INFO" => { "count" => 2, "category" => "rack" }
        },
        "recommended" => {}
      }
    ]
  end

  def sample_versions
    { "puma" => "8.1.4", "falcon" => "0.52.0" }
  end

  def test_comparison_json_structure
    raw = RackProof::Report.comparison_json(
      sample_summaries,
      versions: sample_versions,
      seed: 20_261_202,
      commit: "abc1234deadbeef",
      generated_at: "2026-12-05T22:00:00Z"
    )
    data = JSON.parse(raw)

    assert_equal RackProof::VERSION, data["rack_proof_version"]
    assert_equal "abc1234deadbeef", data["commit"]
    assert_equal "2026-12-05T22:00:00Z", data["generated_at"]
    assert_equal 20_261_202, data["seed"]

    assert_equal %w[puma falcon], data["servers"].map { |s| s["server"] }
    assert_equal "8.1.4", data["servers"].first["version"]
    assert_equal "0.52.0", data["servers"].last["version"]
    assert_equal 90, data["servers"].first["passed"]

    assert_equal(
      {
        "HTTP-HOST-DUPLICATE" => {
          "category" => "http",
          "doc_url" => "https://github.com/nateberkopec/rack-proof/blob/abc1234deadbeef/docs/http/headers.md#http-host-duplicate",
          "counts" => { "puma" => 5, "falcon" => 0 }
        },
        "RACK-ENV-PATH-INFO" => {
          "category" => "rack",
          "doc_url" => "https://github.com/nateberkopec/rack-proof/blob/abc1234deadbeef/docs/rack/environment.md#rack-env-path-info",
          "counts" => { "puma" => 0, "falcon" => 2 }
        },
        "SEC-OBS-FOLD" => {
          "category" => "security",
          "doc_url" => "https://github.com/nateberkopec/rack-proof/blob/abc1234deadbeef/docs/security.md#sec-obs-fold",
          "counts" => { "puma" => 3, "falcon" => 0 }
        }
      },
      data["requirements"]
    )
    assert_equal(
      {
        "HTTP-DATE-ORIGIN" => {
          "doc_url" => "https://github.com/nateberkopec/rack-proof/blob/abc1234deadbeef/docs/http/responses.md#http-date-origin",
          "counts" => { "puma" => 2, "falcon" => 0 }
        }
      },
      data["recommendations"]
    )
  end

  def test_comparison_markdown_renders_recommendation_table_and_permalinks
    md = RackProof::Report.comparison(
      sample_summaries,
      versions: sample_versions,
      seed: 20_261_202,
      commit: "abc1234"
    )

    assert_includes md, "| [`HTTP-HOST-DUPLICATE`](https://github.com/nateberkopec/rack-proof/blob/abc1234/docs/http/headers.md#http-host-duplicate) | HTTP | 5 | 0 |"
    assert_includes md, "| Recommendation | puma | falcon |"
    assert_includes md, "| [`HTTP-DATE-ORIGIN`](https://github.com/nateberkopec/rack-proof/blob/abc1234/docs/http/responses.md#http-date-origin) | 2 | 0 |"
    refute_includes md, "- puma:"
  end

  def test_requirement_url_covers_every_oracle_requirement_and_strips_dots_in_anchors
    oracle.requirements.each_key do |id|
      url = RackProof::Report.requirement_url(id, commit: "deadbeef")
      refute_nil url, "no doc permalink found for #{id}"
      assert url.start_with?("https://github.com/nateberkopec/rack-proof/blob/deadbeef/docs/"), url
    end

    assert_equal(
      "https://github.com/nateberkopec/rack-proof/blob/deadbeef/docs/http/framing.md#http-transfer-encoding-in-10",
      RackProof::Report.requirement_url("HTTP-TRANSFER-ENCODING-IN-1.0", commit: "deadbeef")
    )
  end

  def test_comparison_html_renders_tables_links_and_escapes_html
    html = RackProof::Report.comparison_html(
      sample_summaries,
      versions: { "puma" => "8.1.4 <beta&1>", "falcon" => "0.52.0" },
      seed: 20_261_202,
      commit: "<script>alert(1)</script>",
      generated_at: "2026-12-05T22:00:00Z"
    )

    assert_includes html, "<!DOCTYPE html>"
    assert_includes html, '<a href="RESULTS.md">RESULTS.md</a>'
    assert_includes html, '<a href="results.json">results.json</a>'
    assert_includes html, '<a href="reports/puma.json">puma.json</a>'
    assert_includes html, '<a href="reports/falcon.json">falcon.json</a>'
    assert_includes html, "<code>HTTP-HOST-DUPLICATE</code>"
    assert_includes html, "docs/http/headers.md#http-host-duplicate"
    assert_includes html, "<code>RACK-ENV-PATH-INFO</code>"
    assert_includes html, "docs/rack/environment.md#rack-env-path-info"
    assert_includes html, "<code>SEC-OBS-FOLD</code>"
    assert_includes html, "Recommendations not followed"
    assert_includes html, "<th>Recommendation</th>"
    assert_includes html, "<code>HTTP-DATE-ORIGIN</code>"
    assert_includes html, "docs/http/responses.md#http-date-origin"
    refute_includes html, "<ul>"
    assert_includes html, "8.1.4 &lt;beta&amp;1&gt;"
    refute_includes html, "<script>"
    refute_includes html, "<beta&1>"
  end

  def test_cli_compare_supports_json_and_html_formats
    Dir.mktmpdir do |dir|
      paths = sample_summaries.map do |summary|
        path = File.join(dir, "#{summary["server"]}.json")
        File.write(path, JSON.pretty_generate("seed" => 42, "summary" => summary))
        path
      end

      json_out = StringIO.new
      json_err = StringIO.new
      status = RackProof::CLI.new(
        ["compare", "--reports", paths.join(","), "--format", "json", "--commit", "deadbeef"],
        out: json_out, err: json_err
      ).run

      assert_equal 0, status, json_err.string
      parsed = JSON.parse(json_out.string)
      assert_equal 42, parsed["seed"]
      assert_equal "deadbeef", parsed["commit"]
      assert_equal %w[puma falcon], parsed["servers"].map { |s| s["server"] }

      html_out = StringIO.new
      html_err = StringIO.new
      status = RackProof::CLI.new(
        ["compare", "--reports", paths.join(","), "--format", "html", "--commit", "deadbeef"],
        out: html_out, err: html_err
      ).run

      assert_equal 0, status, html_err.string
      assert_includes html_out.string, "<!DOCTYPE html>"
      assert_includes html_out.string, "deadbeef"
      assert_includes html_out.string, '<a href="results.json">results.json</a>'
    end
  end
end
