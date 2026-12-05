# frozen_string_literal: true

require "cgi"
require "fileutils"
require "json"

module RackProof
  # Generates a self-contained static HTML workbench (tmp/site/spec.html)
  # linking every verbatim specification document under docs/ to its stable
  # requirement IDs, Lean 4 definitions/theorems, executable HTTP probes,
  # and optional per-server conformance results from tmp/reports/*.json.
  class SpecViewer
    REPO_URL = "https://github.com/nateberkopec/rack-proof"
    DEFAULT_OUT_REL = "tmp/site/spec.html"
    DEFAULT_REPORTS_REL = "tmp/reports"
    SECURITY_DOC_REL = "docs/security.md"
    PREFERRED_SERVER_ORDER = %w[puma falcon pitchfork].freeze

    RFC_LABELS = {
      1945 => "HTTP/1.0",
      3875 => "CGI/1.1",
      6265 => "HTTP Cookies",
      6455 => "WebSocket Protocol",
      6585 => "Additional Status Codes",
      9110 => "HTTP Semantics",
      9112 => "HTTP/1.1",
      9931 => "Incremental HTTP"
    }.freeze

    PREFERRED_HTTP_RFC_ORDER = [9112, 9110].freeze

    attr_reader :root, :reports_dir, :repo_url, :ref

    def initialize(root: RackProof::ROOT, oracle: nil, reports_dir: nil, repo_url: REPO_URL, ref: "main")
      @root = File.expand_path(root)
      @oracle = oracle
      @reports_dir = reports_dir ? File.expand_path(reports_dir) : File.join(@root, DEFAULT_REPORTS_REL)
      @repo_url = repo_url
      @ref = ref
    end

    # Build the structured dataset used to render the viewer. Useful both for
    # rendering and for automated coverage assertions in tests.
    def build_data
      oracle_reqs = load_oracle_requirements
      rules = load_rules
      documents = load_documents
      lean_names = rules.values.flat_map { |r| r.lean.map(&:last) }.uniq
      lean_decls = extract_lean_declarations(lean_names)
      conformance = load_conformance_reports

      # Scope bound sentences to each document so matches are exact per file.
      sentences_by_doc = Hash.new { |h, k| h[k] = Hash.new { |h2, k2| h2[k2] = [] } }
      rules_by_doc = Hash.new { |h, k| h[k] = [] }
      rules.each do |id, rule|
        doc_path = "docs/#{rule.spec.split("#", 2).first}"
        rules_by_doc[doc_path] << id
        rule.sentences.each { |s| sentences_by_doc[doc_path][s] << id }
      end

      matched_sentences = {}
      rendered_docs = documents.map do |doc|
        full_path = File.join(@root, doc[:path])
        md = File.read(full_path, encoding: "UTF-8")
        doc_sentences = sentences_by_doc[doc[:path]]
        html, toc, doc_matched = render_markdown_doc(doc[:id], md, doc_sentences, oracle_reqs)
        matched_sentences[doc[:path]] = doc_matched

        doc_rule_ids = rules_by_doc[doc[:path]]
        must_n = doc_rule_ids.count { |id| (oracle_reqs[id]&.level || :must) == :must }
        should_n = doc_rule_ids.length - must_n

        doc.merge(
          html: html,
          toc: toc,
          rule_ids: doc_rule_ids,
          rule_count: doc_rule_ids.length,
          must_count: must_n,
          should_count: should_n
        )
      end

      doc_by_path = rendered_docs.each_with_object({}) { |d, h| h[d[:path]] = d }
      ordered_rule_ids = rendered_docs.flat_map { |d| d[:rule_ids] } + (rules.keys - rendered_docs.flat_map { |d| d[:rule_ids] })

      rules_payload = {}
      ordered_rule_ids.each do |id|
        rule = rules.fetch(id)
        req = oracle_reqs[id]
        doc_path = "docs/#{rule.spec.split("#", 2).first}"
        doc_entry = doc_by_path[doc_path]
        level = (req&.level || :must).to_s

        entry = {
          id: id,
          doc_id: doc_entry ? doc_entry[:id] : nil,
          doc_title: doc_entry ? doc_entry[:title] : doc_path,
          category: (req&.category || :http).to_s,
          spec: rule.spec,
          level: level,
          text: req&.text || "",
          source: req&.source || "",
          sentences: rule.sentences,
          input: format_wire(rule.input),
          respond: rule.respond,
          lean: rule.lean.map do |kind, name|
            decl = lean_decls[name]
            {
              kind: kind,
              name: name,
              file: decl&.dig(:file),
              start_line: decl&.dig(:start_line),
              end_line: decl&.dig(:end_line),
              url: decl&.dig(:url),
              code: decl&.dig(:code) || "-- Declaration not found in formal/RackProof/"
            }
          end
        }

        unless conformance[:servers].empty?
          entry[:conformance] = conformance[:servers].each_with_object({}) do |server, map|
            srv = conformance[:by_server].fetch(server)
            violated_count = srv[:violated].dig(id, "count") || 0
            recommended_count = srv[:recommended][id] || 0
            map[server] =
              if violated_count.positive?
                { status: "fail", count: violated_count }
              elsif recommended_count.positive?
                { status: "warn", count: recommended_count }
              else
                { status: "pass", count: 0 }
              end
          end
        end

        rules_payload[id] = entry
      end

      groups = group_documents(rendered_docs)
      total_sentences = rules.values.sum { |r| r.sentences.length }
      unmatched = []
      rules.each do |id, rule|
        doc_path = "docs/#{rule.spec.split("#", 2).first}"
        hit_set = matched_sentences[doc_path] || {}
        rule.sentences.each do |s|
          unmatched << [id, doc_path, s] unless hit_set[s]
        end
      end

      missing_lean = lean_names.reject { |n| lean_decls.key?(n) }

      {
        documents: rendered_docs,
        groups: groups,
        rules: rules_payload,
        lean_declarations: lean_decls,
        conformance: conformance,
        stats: {
          document_count: rendered_docs.length,
          rule_count: rules_payload.length,
          must_count: rules_payload.values.count { |r| r[:level] == "must" },
          should_count: rules_payload.values.count { |r| r[:level] == "should" },
          bound_sentence_count: total_sentences,
          unmatched_sentences: unmatched,
          lean_symbol_count: lean_names.length,
          missing_lean_symbols: missing_lean,
          server_count: conformance[:servers].length
        }
      }
    end

    def render_html(data = build_data)
      docs = data[:documents]
      groups = data[:groups]
      rules_payload = data[:rules]
      conformance = data[:conformance]
      stats = data[:stats]

      first_doc_id = docs.first ? docs.first[:id] : ""
      groups_html = render_nav_groups(groups, first_doc_id)
      toc_panels_html = render_toc_panels(docs, first_doc_id)
      doc_panels_html = render_doc_panels(docs, first_doc_id)

      results_link_html =
        if conformance[:servers].empty?
          ""
        else
          '<a class="results-link" href="index.html">Conformance results</a>'
        end

      rules_json = safe_json_for_script(rules_payload)
      docs_meta_json = safe_json_for_script(
        docs.each_with_object({}) do |d, h|
          h[d[:id]] = {
            id: d[:id],
            title: d[:title],
            short_title: d[:short_title],
            group_id: d[:group_id],
            group_title: d[:group_title],
            has_toc: d[:toc].length > 1
          }
        end
      )
      conformance_json = safe_json_for_script(servers: conformance[:servers])

      <<~HTML
        <!DOCTYPE html>
        <html lang="en">
        <head>
          <meta charset="utf-8">
          <meta name="viewport" content="width=device-width, initial-scale=1">
          <title>Rack Proof — Verbatim Spec to Lean 4 Viewer</title>
          <link rel="preconnect" href="https://fonts.googleapis.com">
          <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
          <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600&family=JetBrains+Mono:wght@400;500&family=Newsreader:ital,opsz,wght@0,6..72,400;0,6..72,500;0,6..72,600;1,6..72,400&display=swap" rel="stylesheet">
          <style>
            :root {
              --paper: #ffffff;
              --rail: #f5f7fa;
              --ink: #111827;
              --ink-muted: #4b5563;
              --ink-faint: #6b7280;
              --border: #e5e7eb;
              --border-strong: #d1d5db;
              --must: #0f4c81;
              --must-bg: #e6f0fa;
              --must-underline: rgba(15, 76, 129, 0.42);
              --should: #6d28d9;
              --should-bg: #f3e8ff;
              --should-underline: rgba(109, 40, 217, 0.38);
              --verified: #065f46;
              --verified-bg: #ecfdf5;
              --fail: #991b1b;
              --fail-bg: #fef2f2;
              --warn: #92400e;
              --warn-bg: #fffbeb;
              --code-bg: #f8fafc;
              --font-serif: "Newsreader", "Iowan Old Style", Georgia, serif;
              --font-sans: "Inter", -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif;
              --font-mono: "JetBrains Mono", "SFMono-Regular", ui-monospace, monospace;
            }

            * { box-sizing: border-box; }

            html, body {
              margin: 0;
              padding: 0;
              height: 100%;
              background: var(--paper);
              color: var(--ink);
              font-family: var(--font-sans);
              -webkit-font-smoothing: antialiased;
            }

            body {
              display: grid;
              grid-template-rows: auto 1fr;
              overflow: hidden;
            }

            /* Top bar */
            .topbar {
              display: flex;
              align-items: center;
              gap: 0.9rem;
              padding: 0.65rem 1.15rem;
              background: var(--paper);
              border-bottom: 1px solid var(--border);
              flex-wrap: wrap;
              z-index: 20;
            }

            .brand {
              display: flex;
              align-items: baseline;
              gap: 0.5rem;
              flex-shrink: 0;
            }

            .brand-name {
              font-weight: 600;
              font-size: 0.95rem;
              letter-spacing: -0.01em;
              color: var(--ink);
            }

            .brand-sub {
              font-size: 0.8rem;
              color: var(--ink-faint);
            }

            .mobile-nav-btn {
              display: none;
              appearance: none;
              border: 1px solid var(--border-strong);
              background: var(--paper);
              color: var(--ink);
              font-family: var(--font-sans);
              font-size: 0.8rem;
              font-weight: 500;
              padding: 0.3rem 0.6rem;
              border-radius: 5px;
              cursor: pointer;
            }

            .active-crumb {
              display: inline-flex;
              align-items: center;
              gap: 0.4rem;
              font-size: 0.82rem;
              color: var(--ink-muted);
              background: var(--rail);
              border: 1px solid var(--border);
              border-radius: 6px;
              padding: 0.28rem 0.6rem;
              min-width: 0;
              max-width: 380px;
            }

            .active-crumb-group {
              font-weight: 600;
              color: var(--ink);
              flex-shrink: 0;
            }

            .active-crumb-sep { color: var(--ink-faint); }

            .active-crumb-doc {
              overflow: hidden;
              text-overflow: ellipsis;
              white-space: nowrap;
            }

            .results-link {
              font-size: 0.8rem;
              font-weight: 500;
              color: var(--must);
              text-decoration: none;
              padding: 0.28rem 0.55rem;
              border-radius: 5px;
              border: 1px solid rgba(15, 76, 129, 0.2);
              background: var(--must-bg);
              white-space: nowrap;
            }

            .results-link:hover {
              text-decoration: underline;
            }

            .topbar-right {
              margin-left: auto;
              display: flex;
              align-items: center;
              gap: 0.7rem;
            }

            .stepper {
              display: inline-flex;
              align-items: center;
              gap: 0.25rem;
              font-size: 0.78rem;
              color: var(--ink-faint);
              font-variant-numeric: tabular-nums;
            }

            .step-btn {
              appearance: none;
              border: 1px solid var(--border-strong);
              background: var(--paper);
              color: var(--ink-muted);
              font-family: var(--font-sans);
              font-size: 0.78rem;
              padding: 0.26rem 0.52rem;
              border-radius: 5px;
              cursor: pointer;
            }

            .step-btn:hover {
              background: var(--rail);
              color: var(--ink);
            }

            .search-box {
              position: relative;
            }

            .search-input {
              width: 260px;
              font-family: var(--font-sans);
              font-size: 0.82rem;
              padding: 0.36rem 0.65rem;
              border: 1px solid var(--border-strong);
              border-radius: 6px;
              background: var(--paper);
              color: var(--ink);
            }

            .search-input:focus {
              outline: 2px solid var(--must);
              outline-offset: 1px;
              border-color: var(--must);
            }

            .search-results {
              position: absolute;
              top: calc(100% + 4px);
              right: 0;
              width: 400px;
              max-width: 92vw;
              max-height: 380px;
              overflow-y: auto;
              background: var(--paper);
              border: 1px solid var(--border-strong);
              border-radius: 8px;
              box-shadow: 0 12px 28px rgba(17, 24, 39, 0.14);
              z-index: 40;
            }

            .search-item {
              display: block;
              width: 100%;
              text-align: left;
              border: 0;
              background: transparent;
              padding: 0.55rem 0.75rem;
              border-bottom: 1px solid var(--border);
              cursor: pointer;
              font-family: var(--font-sans);
            }

            .search-item:last-child { border-bottom: 0; }
            .search-item:hover,
            .search-item.is-focused { background: var(--rail); }

            .search-item-head {
              display: flex;
              align-items: center;
              justify-content: space-between;
              gap: 0.5rem;
            }

            .search-item-id {
              font-family: var(--font-mono);
              font-size: 0.78rem;
              font-weight: 500;
              color: var(--must);
            }

            .search-item-doc {
              font-size: 0.72rem;
              color: var(--ink-faint);
              white-space: nowrap;
              overflow: hidden;
              text-overflow: ellipsis;
            }

            .search-item-text {
              display: block;
              font-size: 0.78rem;
              color: var(--ink-muted);
              margin-top: 0.15rem;
              white-space: nowrap;
              overflow: hidden;
              text-overflow: ellipsis;
            }

            /* Three-pane workbench */
            .workbench {
              display: grid;
              grid-template-columns: 280px minmax(0, 1fr) 440px;
              min-height: 0;
              height: 100%;
            }

            /* Left outline */
            .outline {
              background: var(--rail);
              border-right: 1px solid var(--border);
              overflow-y: auto;
              padding: 0.95rem 0.75rem 2.5rem;
            }

            .outline-summary {
              padding: 0 0.45rem 0.8rem;
              margin-bottom: 0.75rem;
              border-bottom: 1px solid var(--border);
              font-size: 0.78rem;
              color: var(--ink-muted);
              line-height: 1.5;
            }

            .outline-summary strong {
              color: var(--ink);
              font-weight: 600;
            }

            .legend {
              display: flex;
              gap: 0.75rem;
              margin-top: 0.4rem;
              font-size: 0.74rem;
            }

            .legend-item {
              display: inline-flex;
              align-items: center;
              gap: 0.35rem;
            }

            .swatch {
              width: 10px;
              height: 3px;
              border-radius: 2px;
            }

            .swatch-must { background: var(--must); }
            .swatch-should { background: var(--should); }

            .outline-section-label {
              font-size: 0.7rem;
              font-weight: 600;
              text-transform: uppercase;
              letter-spacing: 0.05em;
              color: var(--ink-faint);
              padding: 0.35rem 0.45rem 0.3rem;
            }

            .nav-group {
              margin-bottom: 0.25rem;
            }

            .nav-group-summary {
              list-style: none;
              display: flex;
              align-items: center;
              justify-content: space-between;
              gap: 0.4rem;
              padding: 0.38rem 0.45rem;
              border-radius: 6px;
              cursor: pointer;
              font-size: 0.81rem;
              font-weight: 600;
              color: var(--ink);
              user-select: none;
            }

            .nav-group-summary::-webkit-details-marker { display: none; }

            .nav-group-summary:hover {
              background: rgba(17, 24, 39, 0.05);
            }

            .nav-group-title {
              display: inline-flex;
              align-items: center;
              gap: 0.35rem;
              min-width: 0;
              overflow: hidden;
              text-overflow: ellipsis;
              white-space: nowrap;
            }

            .nav-caret {
              display: inline-block;
              font-size: 0.65rem;
              color: var(--ink-faint);
              transition: transform 120ms ease;
              width: 0.7rem;
              flex-shrink: 0;
            }

            .nav-group[open] .nav-caret {
              transform: rotate(90deg);
            }

            .nav-group-sub {
              font-weight: 400;
              font-size: 0.74rem;
              color: var(--ink-faint);
              overflow: hidden;
              text-overflow: ellipsis;
            }

            .nav-count {
              font-size: 0.7rem;
              font-weight: 500;
              font-variant-numeric: tabular-nums;
              color: var(--ink-faint);
              background: rgba(17, 24, 39, 0.06);
              padding: 0.08rem 0.4rem;
              border-radius: 999px;
              flex-shrink: 0;
            }

            .nav-group-list {
              padding: 0.15rem 0 0.35rem 0.55rem;
            }

            .nav-doc-btn {
              appearance: none;
              width: 100%;
              border: 0;
              background: transparent;
              display: flex;
              align-items: center;
              justify-content: space-between;
              gap: 0.45rem;
              text-align: left;
              font-family: var(--font-sans);
              font-size: 0.78rem;
              color: var(--ink-muted);
              padding: 0.3rem 0.48rem;
              border-radius: 5px;
              cursor: pointer;
              line-height: 1.35;
            }

            .nav-doc-btn:hover {
              background: rgba(17, 24, 39, 0.05);
              color: var(--ink);
            }

            .nav-doc-btn.is-active {
              background: var(--must-bg);
              color: var(--must);
              font-weight: 600;
            }

            .nav-doc-btn.is-active .nav-count {
              background: rgba(15, 76, 129, 0.14);
              color: var(--must);
            }

            .nav-doc-label {
              overflow: hidden;
              text-overflow: ellipsis;
              white-space: nowrap;
            }

            .toc-block {
              margin-top: 0.85rem;
              padding-top: 0.75rem;
              border-top: 1px solid var(--border);
            }

            .toc-link {
              display: block;
              text-decoration: none;
              color: var(--ink-muted);
              font-size: 0.78rem;
              padding: 0.22rem 0.48rem;
              border-radius: 5px;
              line-height: 1.35;
              overflow: hidden;
              text-overflow: ellipsis;
              white-space: nowrap;
            }

            .toc-link:hover {
              background: rgba(17, 24, 39, 0.05);
              color: var(--ink);
            }

            .toc-l1 { font-weight: 600; color: var(--ink); margin-bottom: 0.2rem; }
            .toc-l2 { font-weight: 600; margin-top: 0.45rem; color: var(--ink); }
            .toc-l3 { padding-left: 0.95rem; margin-top: 0.15rem; }
            .toc-l4 { padding-left: 1.45rem; font-size: 0.74rem; }
            .toc-link.is-code { font-family: var(--font-mono); font-size: 0.72rem; }

            /* Center reading pane */
            .reader {
              overflow-y: auto;
              padding: 2rem 2.75rem 5rem;
              background: var(--paper);
            }

            .spec-doc {
              max-width: 68ch;
              margin: 0 auto;
              font-family: var(--font-serif);
              font-size: 1.07rem;
              line-height: 1.72;
              color: var(--ink);
            }

            .doc-meta-bar {
              display: flex;
              align-items: center;
              flex-wrap: wrap;
              gap: 0.5rem 0.85rem;
              font-family: var(--font-sans);
              font-size: 0.77rem;
              color: var(--ink-faint);
              padding-bottom: 0.75rem;
              margin-bottom: 1.25rem;
              border-bottom: 1px solid var(--border);
            }

            .doc-meta-path {
              font-family: var(--font-mono);
              font-size: 0.74rem;
              color: var(--ink-muted);
            }

            .doc-meta-link {
              color: var(--must);
              text-decoration: none;
            }

            .doc-meta-link:hover { text-decoration: underline; }

            .spec-doc h1 {
              font-family: var(--font-serif);
              font-size: 1.9rem;
              font-weight: 600;
              letter-spacing: -0.02em;
              line-height: 1.22;
              margin: 0 0 1rem;
            }

            .spec-doc h2 {
              font-family: var(--font-serif);
              font-size: 1.4rem;
              font-weight: 600;
              margin: 2.2rem 0 0.75rem;
              padding-bottom: 0.28rem;
              border-bottom: 1px solid var(--border);
            }

            .spec-doc h3 {
              font-family: var(--font-serif);
              font-size: 1.18rem;
              font-weight: 600;
              margin: 1.8rem 0 0.5rem;
            }

            .spec-doc h4 {
              font-family: var(--font-sans);
              font-size: 0.95rem;
              font-weight: 600;
              margin: 1.5rem 0 0.4rem;
              color: var(--ink);
            }

            .spec-doc p { margin: 0 0 1rem; }

            .spec-doc ul,
            .spec-doc ol {
              margin: 0 0 1rem;
              padding-left: 1.4rem;
            }

            .spec-doc li { margin-bottom: 0.4rem; }

            .spec-doc blockquote {
              margin: 0 0 1rem;
              padding: 0.4rem 0 0.4rem 1rem;
              border-left: 3px solid var(--border-strong);
              color: var(--ink-muted);
            }

            .spec-doc code {
              font-family: var(--font-mono);
              font-size: 0.84em;
              background: var(--code-bg);
              padding: 0.08em 0.32em;
              border-radius: 4px;
              border: 1px solid var(--border);
            }

            .spec-doc a {
              color: var(--must);
              text-decoration-thickness: 1px;
              text-underline-offset: 2px;
            }

            .spec-code {
              background: var(--code-bg);
              border: 1px solid var(--border);
              border-radius: 6px;
              padding: 0.85rem 1rem;
              overflow-x: auto;
              font-family: var(--font-mono);
              font-size: 0.82rem;
              line-height: 1.5;
              margin: 1rem 0;
            }

            .spec-code code {
              background: transparent;
              border: 0;
              padding: 0;
            }

            /* Inline interactive spec sentences */
            .spec-sentence {
              appearance: none;
              display: inline;
              border: 0;
              padding: 0.06em 0.12em;
              margin: 0 -0.12em;
              background: transparent;
              font: inherit;
              color: inherit;
              text-align: inherit;
              cursor: pointer;
              border-radius: 3px;
              text-decoration-line: underline;
              text-decoration-thickness: 2px;
              text-underline-offset: 3px;
              transition: background 120ms ease;
            }

            .spec-sentence.level-must {
              text-decoration-color: var(--must-underline);
            }

            .spec-sentence.level-must:hover {
              background: var(--must-bg);
              text-decoration-color: var(--must);
            }

            .spec-sentence.level-must.is-selected {
              background: var(--must-bg);
              text-decoration-color: var(--must);
              box-shadow: inset 0 0 0 1px rgba(15, 76, 129, 0.25);
            }

            .spec-sentence.level-should {
              text-decoration-color: var(--should-underline);
              text-decoration-style: dashed;
            }

            .spec-sentence.level-should:hover,
            .spec-sentence.level-should.is-selected {
              background: var(--should-bg);
              text-decoration-color: var(--should);
            }

            .spec-sentence:focus-visible {
              outline: 2px solid var(--must);
              outline-offset: 2px;
            }

            /* Right inspector */
            .inspector {
              background: var(--rail);
              border-left: 1px solid var(--border);
              overflow-y: auto;
              padding: 1.25rem 1.3rem 3rem;
            }

            .inspector-empty {
              padding: 2rem 0.5rem;
              color: var(--ink-muted);
              font-size: 0.9rem;
              line-height: 1.6;
            }

            .inspector-empty h2 {
              font-size: 1rem;
              font-weight: 600;
              color: var(--ink);
              margin: 0 0 0.5rem;
            }

            .rule-switcher {
              display: flex;
              flex-wrap: wrap;
              gap: 0.35rem;
              margin-bottom: 0.9rem;
            }

            .rule-chip {
              appearance: none;
              border: 1px solid var(--border-strong);
              background: var(--paper);
              color: var(--ink-muted);
              font-family: var(--font-mono);
              font-size: 0.73rem;
              padding: 0.24rem 0.48rem;
              border-radius: 5px;
              cursor: pointer;
            }

            .rule-chip.is-active {
              background: var(--must);
              border-color: var(--must);
              color: #ffffff;
            }

            .inspector-header {
              display: flex;
              align-items: flex-start;
              justify-content: space-between;
              gap: 0.5rem;
              margin-bottom: 0.55rem;
            }

            .req-id {
              font-family: var(--font-mono);
              font-size: 0.94rem;
              font-weight: 600;
              color: var(--ink);
              word-break: break-word;
            }

            .header-pills {
              display: inline-flex;
              align-items: center;
              gap: 0.35rem;
              flex-shrink: 0;
            }

            .level-pill {
              font-size: 0.72rem;
              font-weight: 600;
              padding: 0.16rem 0.5rem;
              border-radius: 999px;
            }

            .level-pill.must { background: var(--must-bg); color: var(--must); }
            .level-pill.should { background: var(--should-bg); color: var(--should); }

            .copy-link-btn {
              appearance: none;
              border: 1px solid var(--border-strong);
              background: var(--paper);
              color: var(--ink-muted);
              font-family: var(--font-sans);
              font-size: 0.72rem;
              padding: 0.16rem 0.45rem;
              border-radius: 5px;
              cursor: pointer;
            }

            .copy-link-btn:hover {
              color: var(--ink);
              background: var(--code-bg);
            }

            .req-summary {
              font-size: 0.88rem;
              line-height: 1.55;
              color: var(--ink);
              margin: 0 0 0.65rem;
            }

            .req-source {
              font-size: 0.76rem;
              color: var(--ink-faint);
              margin: 0 0 1.15rem;
              line-height: 1.45;
            }

            .inspector-block {
              margin-bottom: 1.2rem;
            }

            .block-head {
              display: flex;
              align-items: center;
              justify-content: space-between;
              margin-bottom: 0.45rem;
            }

            .block-title {
              font-size: 0.79rem;
              font-weight: 600;
              color: var(--ink);
            }

            .verified-badge {
              font-size: 0.71rem;
              font-weight: 500;
              color: var(--verified);
              background: var(--verified-bg);
              padding: 0.12rem 0.45rem;
              border-radius: 999px;
            }

            .conformance-row {
              display: flex;
              flex-wrap: wrap;
              gap: 0.45rem;
            }

            .server-badge {
              display: inline-flex;
              align-items: center;
              gap: 0.35rem;
              font-size: 0.75rem;
              font-weight: 500;
              padding: 0.25rem 0.58rem;
              border-radius: 6px;
              border: 1px solid transparent;
            }

            .server-badge.pass {
              background: var(--verified-bg);
              color: var(--verified);
              border-color: rgba(6, 95, 70, 0.2);
            }

            .server-badge.fail {
              background: var(--fail-bg);
              color: var(--fail);
              border-color: rgba(153, 27, 27, 0.22);
            }

            .server-badge.warn {
              background: var(--warn-bg);
              color: var(--warn);
              border-color: rgba(146, 64, 14, 0.22);
            }

            .server-badge-name {
              font-weight: 600;
            }

            .lean-card {
              background: var(--paper);
              border: 1px solid var(--border);
              border-radius: 7px;
              margin-bottom: 0.65rem;
              overflow: hidden;
            }

            .lean-card-head {
              display: flex;
              align-items: center;
              justify-content: space-between;
              gap: 0.5rem;
              padding: 0.48rem 0.7rem;
              background: var(--code-bg);
              border-bottom: 1px solid var(--border);
              font-size: 0.75rem;
            }

            .lean-symbol {
              font-family: var(--font-mono);
              font-weight: 500;
              color: var(--ink);
              overflow: hidden;
              text-overflow: ellipsis;
              white-space: nowrap;
            }

            .lean-kind {
              font-size: 0.69rem;
              color: var(--ink-faint);
              margin-right: 0.35rem;
            }

            .lean-kind.theorem {
              color: var(--verified);
              font-weight: 600;
            }

            .lean-link {
              color: var(--must);
              text-decoration: none;
              font-family: var(--font-mono);
              font-size: 0.71rem;
              flex-shrink: 0;
            }

            .lean-link:hover { text-decoration: underline; }

            .lean-code {
              margin: 0;
              padding: 0.65rem 0.75rem;
              overflow-x: auto;
              font-family: var(--font-mono);
              font-size: 0.74rem;
              line-height: 1.5;
              color: var(--ink);
              background: var(--paper);
            }

            .wire-box {
              background: var(--paper);
              border: 1px solid var(--border);
              border-radius: 7px;
              padding: 0.65rem 0.75rem;
              font-family: var(--font-mono);
              font-size: 0.75rem;
              line-height: 1.55;
              white-space: pre-wrap;
              word-break: break-all;
              color: var(--ink);
              margin: 0;
            }

            .respond-note {
              font-size: 0.78rem;
              color: var(--ink-muted);
              margin: 0.45rem 0 0;
            }

            .kbd-hint {
              font-size: 0.74rem;
              color: var(--ink-faint);
              margin-top: 1.25rem;
              padding-top: 0.75rem;
              border-top: 1px solid var(--border);
            }

            .kbd-hint kbd {
              font-family: var(--font-mono);
              font-size: 0.7rem;
              background: var(--paper);
              border: 1px solid var(--border-strong);
              border-radius: 4px;
              padding: 0.06rem 0.3rem;
            }

            @media (max-width: 1160px) {
              .mobile-nav-btn { display: inline-flex; }
              .workbench {
                grid-template-columns: minmax(0, 1fr) 390px;
                position: relative;
              }
              .outline {
                display: none;
                position: fixed;
                top: 0;
                left: 0;
                bottom: 0;
                width: min(320px, 86vw);
                z-index: 50;
                box-shadow: 8px 0 30px rgba(17, 24, 39, 0.2);
              }
              .outline.is-open { display: block; }
            }

            @media (max-width: 840px) {
              body { overflow: auto; height: auto; }
              .workbench {
                grid-template-columns: 1fr;
                height: auto;
              }
              .active-crumb { display: none; }
              .search-input { width: 180px; }
              .reader { padding: 1.4rem 1.15rem 2rem; }
              .inspector {
                border-left: 0;
                border-top: 1px solid var(--border);
              }
            }
          </style>
        </head>
        <body>
          <header class="topbar">
            <button type="button" class="mobile-nav-btn" id="toggle-outline" aria-expanded="false" aria-controls="outline">Specs</button>

            <div class="brand">
              <span class="brand-name">Rack Proof</span>
              <span class="brand-sub">Verbatim spec to Lean 4</span>
            </div>

            <div class="active-crumb" id="active-crumb" aria-label="Active document">
              <span class="active-crumb-group" id="crumb-group"></span>
              <span class="active-crumb-sep">/</span>
              <span class="active-crumb-doc" id="crumb-doc"></span>
            </div>

            #{results_link_html}

            <div class="topbar-right">
              <div class="stepper" aria-label="Step through bound rules">
                <button type="button" class="step-btn" id="prev-rule" title="Previous rule (k)">Prev</button>
                <span id="rule-pos">1 / #{stats[:rule_count]}</span>
                <button type="button" class="step-btn" id="next-rule" title="Next rule (j)">Next</button>
              </div>

              <div class="search-box">
                <input type="search" id="rule-search" class="search-input" placeholder="Search ID, spec, or Lean symbol (/)" autocomplete="off">
                <div id="search-results" class="search-results" hidden></div>
              </div>
            </div>
          </header>

          <div class="workbench">
            <aside class="outline" id="outline" aria-label="Specification documents">
              <div class="outline-summary">
                <strong>#{stats[:rule_count]}</strong> bound requirements across <strong>#{stats[:document_count]}</strong> verbatim spec documents.
                <div class="legend">
                  <span class="legend-item"><span class="swatch swatch-must"></span> Must (#{stats[:must_count]})</span>
                  <span class="legend-item"><span class="swatch swatch-should"></span> Should (#{stats[:should_count]})</span>
                </div>
              </div>

              <div class="outline-section-label">Specifications</div>
              <nav class="doc-tree" aria-label="Specification documents">
                #{groups_html}
              </nav>

              <div class="toc-block" id="toc-block">
                <div class="outline-section-label">On this page</div>
                #{toc_panels_html}
              </div>
            </aside>

            <main class="reader" id="reader">
              #{doc_panels_html}
            </main>

            <aside class="inspector" id="inspector" aria-live="polite">
              <div class="inspector-empty">
                <h2>Select any underlined sentence</h2>
                <p>Every underlined sentence in the specification is bound directly to Lean 4 via Varar. Click a sentence — or press <code>j</code> / <code>k</code> — to inspect its stable requirement ID, formalization, and executable HTTP probe.</p>
              </div>
            </aside>
          </div>

          <script>
            const RULES = #{rules_json};
            const DOCS = #{docs_meta_json};
            const CONFORMANCE = #{conformance_json};
            const RULE_ORDER = Object.keys(RULES);

            let activeDoc = #{safe_json_for_script(first_doc_id)};
            let activeRuleId = null;
            let searchFocusIdx = -1;

            function escapeHtml(str) {
              return String(str)
                .replace(/&/g, "&amp;")
                .replace(/</g, "&lt;")
                .replace(/>/g, "&gt;")
                .replace(/"/g, "&quot;");
            }

            function closeMobileOutline() {
              const outline = document.getElementById("outline");
              const btn = document.getElementById("toggle-outline");
              outline.classList.remove("is-open");
              if (btn) btn.setAttribute("aria-expanded", "false");
            }

            function switchDoc(docId, scrollTop = true) {
              const meta = DOCS[docId];
              if (!meta) return;
              activeDoc = docId;

              document.querySelectorAll(".nav-doc-btn").forEach((btn) => {
                const isActive = btn.dataset.doc === docId;
                btn.classList.toggle("is-active", isActive);
                if (isActive) {
                  const group = btn.closest("details.nav-group");
                  if (group) group.open = true;
                }
              });

              document.querySelectorAll("[data-doc-panel]").forEach((el) => {
                el.hidden = el.dataset.docPanel !== docId;
              });

              const tocBlock = document.getElementById("toc-block");
              if (tocBlock) tocBlock.hidden = !meta.has_toc;

              const crumbGroup = document.getElementById("crumb-group");
              const crumbDoc = document.getElementById("crumb-doc");
              if (crumbGroup) crumbGroup.textContent = meta.group_title;
              if (crumbDoc) crumbDoc.textContent = meta.short_title;

              if (scrollTop) {
                const reader = document.getElementById("reader");
                if (reader) reader.scrollTop = 0;
              }
            }

            function renderConformanceHtml(rule) {
              if (!CONFORMANCE.servers || CONFORMANCE.servers.length === 0 || !rule.conformance) {
                return "";
              }
              const badges = CONFORMANCE.servers.map((server) => {
                const res = rule.conformance[server];
                if (!res) return "";
                let label = "pass";
                if (res.status === "fail") label = `${res.count} fail`;
                if (res.status === "warn") label = `${res.count} not followed`;
                return `<span class="server-badge ${escapeHtml(res.status)}"><span class="server-badge-name">${escapeHtml(server)}</span><span>${escapeHtml(label)}</span></span>`;
              }).join("");

              return `
                <div class="inspector-block">
                  <div class="block-head">
                    <span class="block-title">Server conformance</span>
                  </div>
                  <div class="conformance-row">${badges}</div>
                </div>
              `;
            }

            function renderInspector(ruleId, groupIds) {
              const rule = RULES[ruleId];
              if (!rule) return;
              activeRuleId = ruleId;

              const idx = RULE_ORDER.indexOf(ruleId);
              document.getElementById("rule-pos").textContent = `${idx + 1} / ${RULE_ORDER.length}`;

              document.querySelectorAll(".spec-sentence").forEach((el) => {
                const ids = el.dataset.rules.split(",");
                el.classList.toggle("is-selected", ids.includes(ruleId));
              });

              const ids = groupIds && groupIds.length > 1 ? groupIds : [ruleId];
              const switcherHtml = ids.length > 1
                ? `<div class="rule-switcher">${ids.map((id) =>
                    `<button type="button" class="rule-chip ${id === ruleId ? "is-active" : ""}" data-pick-rule="${escapeHtml(id)}">${escapeHtml(id)}</button>`
                  ).join("")}</div>`
                : "";

              const leanHtml = rule.lean.map((d) => {
                const loc = d.file ? `${d.file.replace("formal/", "")}:${d.start_line}` : "";
                const kindLabel = d.kind === "theorem" ? "theorem" : "def";
                return `
                  <div class="lean-card">
                    <div class="lean-card-head">
                      <span class="lean-symbol"><span class="lean-kind ${escapeHtml(d.kind)}">${kindLabel}</span>${escapeHtml(d.name)}</span>
                      ${d.url ? `<a class="lean-link" href="${escapeHtml(d.url)}" target="_blank" rel="noopener">${escapeHtml(loc)}</a>` : ""}
                    </div>
                    <pre class="lean-code"><code>${escapeHtml(d.code)}</code></pre>
                  </div>
                `;
              }).join("");

              const respondHtml = rule.respond
                ? `<p class="respond-note">App behavior: ${escapeHtml(rule.respond)}</p>`
                : "";

              const hasTheorem = rule.lean.some((d) => d.kind === "theorem");
              const badgeText = hasTheorem ? "Machine-checked theorem" : "Verified Lean definition";
              const conformanceHtml = renderConformanceHtml(rule);

              document.getElementById("inspector").innerHTML = `
                ${switcherHtml}
                <div class="inspector-header">
                  <span class="req-id">${escapeHtml(rule.id)}</span>
                  <span class="header-pills">
                    <span class="level-pill ${escapeHtml(rule.level)}">${rule.level === "must" ? "Must" : "Should"}</span>
                    <button type="button" class="copy-link-btn" id="copy-permalink" title="Copy permalink">Link</button>
                  </span>
                </div>
                <p class="req-summary">${escapeHtml(rule.text)}</p>
                <p class="req-source">${escapeHtml(rule.source)}</p>

                ${conformanceHtml}

                <div class="inspector-block">
                  <div class="block-head">
                    <span class="block-title">Lean 4 formalization</span>
                    <span class="verified-badge">${badgeText}</span>
                  </div>
                  ${leanHtml}
                </div>

                <div class="inspector-block">
                  <div class="block-head">
                    <span class="block-title">Executable HTTP probe</span>
                  </div>
                  <pre class="wire-box">${escapeHtml(rule.input)}</pre>
                  ${respondHtml}
                </div>

                <div class="kbd-hint">
                  Shortcuts: <kbd>j</kbd> / <kbd>k</kbd> next/prev &middot; <kbd>/</kbd> search &middot; <kbd>Esc</kbd> close
                </div>
              `;

              document.querySelectorAll("[data-pick-rule]").forEach((btn) => {
                btn.addEventListener("click", () => selectRule(btn.dataset.pickRule, ids, false));
              });

              const copyBtn = document.getElementById("copy-permalink");
              if (copyBtn) {
                copyBtn.addEventListener("click", () => {
                  const url = `${window.location.origin}${window.location.pathname}#${ruleId}`;
                  if (navigator.clipboard && navigator.clipboard.writeText) {
                    navigator.clipboard.writeText(url).then(() => {
                      copyBtn.textContent = "Copied";
                      setTimeout(() => { copyBtn.textContent = "Link"; }, 1200);
                    }).catch(() => {});
                  }
                });
              }

              if (window.location.hash !== `#${ruleId}`) {
                history.replaceState(null, "", `#${ruleId}`);
              }
            }

            function findSentenceForRule(docId, ruleId) {
              const container = document.querySelector(`.spec-doc[data-doc-panel="${CSS.escape(docId)}"]`);
              if (!container) return null;
              const nodes = container.querySelectorAll(".spec-sentence");
              for (const node of nodes) {
                if (node.dataset.rules.split(",").includes(ruleId)) return node;
              }
              return null;
            }

            function selectRule(ruleId, groupIds = null, scrollSpec = true) {
              const rule = RULES[ruleId];
              if (!rule) return;
              if (rule.doc_id && activeDoc !== rule.doc_id) {
                switchDoc(rule.doc_id, false);
              }
              renderInspector(ruleId, groupIds);
              closeMobileOutline();

              if (scrollSpec && rule.doc_id) {
                const first = findSentenceForRule(rule.doc_id, ruleId);
                if (first) first.scrollIntoView({ behavior: "smooth", block: "center" });
              }
            }

            // Wire sentence clicks
            document.querySelectorAll(".spec-sentence").forEach((el) => {
              el.addEventListener("click", () => {
                const ids = el.dataset.rules.split(",");
                renderInspector(ids[0], ids);
              });
            });

            // Wire document tree navigation
            document.querySelectorAll(".nav-doc-btn").forEach((btn) => {
              btn.addEventListener("click", () => {
                switchDoc(btn.dataset.doc, true);
                closeMobileOutline();
              });
            });

            // Mobile outline toggle
            const toggleOutlineBtn = document.getElementById("toggle-outline");
            if (toggleOutlineBtn) {
              toggleOutlineBtn.addEventListener("click", () => {
                const outline = document.getElementById("outline");
                const open = outline.classList.toggle("is-open");
                toggleOutlineBtn.setAttribute("aria-expanded", String(open));
              });
            }

            // Prev / Next stepping + keyboard shortcuts
            function stepRule(delta) {
              if (RULE_ORDER.length === 0) return;
              const cur = activeRuleId ? RULE_ORDER.indexOf(activeRuleId) : -1;
              const next = (cur + delta + RULE_ORDER.length) % RULE_ORDER.length;
              selectRule(RULE_ORDER[next], null, true);
            }

            document.getElementById("prev-rule").addEventListener("click", () => stepRule(-1));
            document.getElementById("next-rule").addEventListener("click", () => stepRule(1));

            const searchInput = document.getElementById("rule-search");
            const searchResults = document.getElementById("search-results");

            function closeSearch(clear = false) {
              searchResults.hidden = true;
              searchFocusIdx = -1;
              if (clear) searchInput.value = "";
            }

            function renderSearchResults(q) {
              const hits = RULE_ORDER.map((id) => RULES[id]).filter((r) =>
                r.id.toLowerCase().includes(q) ||
                r.text.toLowerCase().includes(q) ||
                r.doc_title.toLowerCase().includes(q) ||
                r.sentences.some((s) => s.toLowerCase().includes(q)) ||
                r.lean.some((d) => d.name.toLowerCase().includes(q))
              ).slice(0, 15);

              searchFocusIdx = -1;
              if (hits.length === 0) {
                searchResults.innerHTML = `<div class="search-item"><span class="search-item-text">No matching requirement, spec text, or Lean symbol.</span></div>`;
              } else {
                searchResults.innerHTML = hits.map((r) => `
                  <button type="button" class="search-item" data-jump="${escapeHtml(r.id)}">
                    <span class="search-item-head">
                      <span class="search-item-id">${escapeHtml(r.id)}</span>
                      <span class="search-item-doc">${escapeHtml(r.doc_title)}</span>
                    </span>
                    <span class="search-item-text">${escapeHtml(r.text)}</span>
                  </button>
                `).join("");
                searchResults.querySelectorAll("[data-jump]").forEach((btn) => {
                  btn.addEventListener("click", () => {
                    selectRule(btn.dataset.jump, null, true);
                    closeSearch(true);
                  });
                });
              }
              searchResults.hidden = false;
            }

            searchInput.addEventListener("input", () => {
              const q = searchInput.value.trim().toLowerCase();
              if (!q) {
                closeSearch(false);
                return;
              }
              renderSearchResults(q);
            });

            searchInput.addEventListener("keydown", (e) => {
              const items = Array.from(searchResults.querySelectorAll("[data-jump]"));
              if (e.key === "Escape") {
                closeSearch(true);
                searchInput.blur();
                return;
              }
              if (items.length === 0) return;
              if (e.key === "ArrowDown") {
                e.preventDefault();
                searchFocusIdx = (searchFocusIdx + 1) % items.length;
                items.forEach((el, i) => el.classList.toggle("is-focused", i === searchFocusIdx));
              } else if (e.key === "ArrowUp") {
                e.preventDefault();
                searchFocusIdx = (searchFocusIdx - 1 + items.length) % items.length;
                items.forEach((el, i) => el.classList.toggle("is-focused", i === searchFocusIdx));
              } else if (e.key === "Enter") {
                e.preventDefault();
                const target = items[searchFocusIdx >= 0 ? searchFocusIdx : 0];
                if (target) target.click();
              }
            });

            document.addEventListener("keydown", (e) => {
              if (e.key === "Escape") {
                closeSearch(true);
                closeMobileOutline();
                if (document.activeElement === searchInput) searchInput.blur();
                return;
              }
              if (e.target.tagName === "INPUT" || e.target.tagName === "TEXTAREA") return;
              if (e.metaKey || e.ctrlKey || e.altKey) return;
              if (e.key === "/") {
                e.preventDefault();
                searchInput.focus();
                searchInput.select();
              } else if (e.key === "j") {
                stepRule(1);
              } else if (e.key === "k") {
                stepRule(-1);
              }
            });

            document.addEventListener("click", (e) => {
              if (!e.target.closest(".search-box")) closeSearch(false);
            });

            function applyHash(scrollSpec) {
              const hash = decodeURIComponent(window.location.hash.slice(1));
              if (hash && RULES[hash]) {
                selectRule(hash, null, scrollSpec);
                return true;
              }
              if (hash && DOCS[hash]) {
                switchDoc(hash, true);
                return true;
              }
              return false;
            }

            window.addEventListener("hashchange", () => applyHash(true));

            // Initial selection: URL hash or first rule
            if (!applyHash(true)) {
              switchDoc(activeDoc, false);
              if (RULE_ORDER.length > 0) selectRule(RULE_ORDER[0], null, false);
            }
          </script>
        </body>
        </html>
      HTML
    end

    def write(out_path = File.join(@root, DEFAULT_OUT_REL))
      data = build_data
      html = render_html(data)
      FileUtils.mkdir_p(File.dirname(out_path))
      File.write(out_path, html)
      data
    end

    private

    def load_oracle_requirements
      if @oracle
        @oracle.requirements
      else
        oracle = RackProof::Oracle.new
        begin
          oracle.requirements
        ensure
          oracle.close
        end
      end
    end

    # Load all Varar step registries that define RULES in an isolated anonymous
    # module so calling this never pollutes top-level `steps` or $LOADED_FEATURES.
    def load_rules
      spec_rules_path = File.join(@root, "test/varar/spec_rules.rb")
      require spec_rules_path

      rules = {}
      step_files = Dir.glob(File.join(@root, "test/varar/*.steps.rb")).sort
      step_files.each do |path|
        source = File.read(path, encoding: "UTF-8")
        next unless source.match?(/\bRULES\s*=/)

        sandbox = Module.new do
          def self.steps(*, &); end
          def self.require_relative(*); end
        end
        sandbox.module_eval(source, path)
        sandbox.constants(false).each do |const_name|
          mod = sandbox.const_get(const_name)
          next unless mod.is_a?(Module) && mod.const_defined?(:RULES, false)

          rules.merge!(mod::RULES)
        end
      end
      rules
    end

    def load_documents
      manifest = RackProof::DocSources.load_manifest(@root)
      entries = manifest.fetch("documents").map do |entry|
        path = entry.fetch("path")
        category = entry.fetch("category")
        source = entry.fetch("source")
        title = entry.fetch("title")
        doc_metadata(path: path, title: title, category: category, source: source)
      end

      security_full = File.join(@root, SECURITY_DOC_REL)
      if File.exist?(security_full)
        entries << doc_metadata(
          path: SECURITY_DOC_REL,
          title: "Rack Proof Security Policy",
          category: "security",
          source: { "type" => "policy" }
        )
      end

      sort_documents(entries)
    end

    def doc_metadata(path:, title:, category:, source:)
      rel = path.delete_prefix("docs/")
      doc_id = rel.sub(/\.md\z/, "").downcase.gsub(/[^a-z0-9]+/, "-")

      group_id, group_title, group_sub, short_title, section_key =
        if category == "security"
          ["security", "Security Policy", "Provisional", "Security Policy", [0]]
        elsif source["type"] == "gem"
          ["rack-spec", "Rack Specification", "Rack #{source["version"]}", "Rack #{source["version"]} Spec", [0]]
        elsif source["type"] == "rfc"
          rfc = source.fetch("rfc").to_i
          section = source.fetch("section").to_s
          short = title.sub(/\ARFC\s+\d+\s+/, "").sub(/\s+—\s+/, " ")
          ["rfc-#{rfc}", "RFC #{rfc}", RFC_LABELS[rfc] || "", short, section_sort_key(section)]
        else
          [category, category.capitalize, "", title, [0]]
        end

      {
        id: doc_id,
        path: path,
        title: title,
        short_title: short_title,
        category: category,
        source: source,
        source_url: source["url"],
        group_id: group_id,
        group_title: group_title,
        group_sub: group_sub,
        section_key: section_key
      }
    end

    def section_sort_key(section)
      section.split(".").map do |part|
        if part.match?(/\A\d+\z/)
          [0, part.to_i, ""]
        else
          [1, 0, part]
        end
      end
    end

    def sort_documents(entries)
      entries.sort_by do |d|
        group_rank =
          if d[:group_id] == "rack-spec"
            [0, 0]
          elsif d[:category] == "rack" && d[:source]["type"] == "rfc"
            [1, d[:source]["rfc"].to_i]
          elsif d[:category] == "http" && d[:source]["type"] == "rfc"
            rfc = d[:source]["rfc"].to_i
            pref = PREFERRED_HTTP_RFC_ORDER.index(rfc)
            pref ? [2, pref] : [3, rfc]
          elsif d[:category] == "security"
            [4, 0]
          else
            [5, 0]
          end
        [group_rank, d[:section_key], d[:path]]
      end
    end

    def group_documents(docs)
      groups = []
      by_id = {}
      docs.each do |d|
        group = by_id[d[:group_id]]
        unless group
          group = {
            id: d[:group_id],
            title: d[:group_title],
            sub: d[:group_sub],
            docs: [],
            rule_count: 0
          }
          by_id[d[:group_id]] = group
          groups << group
        end
        group[:docs] << d
        group[:rule_count] += d[:rule_count]
      end
      groups
    end

    def extract_lean_declarations(names)
      target_set = names.each_with_object({}) { |n, h| h[n] = true }
      files = Dir.glob(File.join(@root, "formal/RackProof/**/*.lean")).sort
      found = {}

      files.each do |path|
        rel = path.delete_prefix("#{@root}/")
        lines = File.readlines(path, chomp: true, encoding: "UTF-8")
        namespace = []

        lines.each_with_index do |line, idx|
          if line =~ /\Anamespace\s+([A-Za-z0-9_.]+)/
            namespace.concat(Regexp.last_match(1).split("."))
          elsif line =~ /\Aend\s+([A-Za-z0-9_.]+)/
            parts = Regexp.last_match(1).split(".")
            namespace.pop(parts.size) if namespace.last(parts.size) == parts
          end

          next unless line =~ /\A(?:(?:private|protected|partial|noncomputable)\s+)*(def|theorem|lemma|abbrev|structure|inductive)\s+([A-Za-z0-9_'.?!]+)/

          kind = Regexp.last_match(1)
          short = Regexp.last_match(2)
          full = (namespace + [short]).join(".")
          next unless target_set[full]

          start_idx = idx
          if idx.positive? && lines[idx - 1].strip.end_with?("-/")
            j = idx - 1
            j -= 1 while j.positive? && !lines[j].lstrip.start_with?("/--", "/-")
            start_idx = j if lines[j].lstrip.start_with?("/--")
          end

          end_idx = idx
          limit = [lines.length - 1, idx + 55].min
          ((idx + 1)..limit).each do |k|
            l = lines[k]
            if k > idx + 1 && l =~ /\A(?:\/--|\/-!|(?:(?:private|protected|partial|noncomputable)\s+)*(?:def|theorem|lemma|structure|inductive|abbrev)\s|end\s|namespace\s|#)/
              break
            end

            end_idx = k
          end
          end_idx -= 1 while end_idx > idx && lines[end_idx].strip.empty?

          snippet_lines = lines[start_idx..end_idx]
          truncated = end_idx == limit && end_idx + 1 < lines.length && !lines[end_idx + 1].strip.empty?
          snippet = snippet_lines.join("\n")
          snippet += "\n  -- … (see full declaration in #{rel})" if truncated

          found[full] = {
            name: full,
            kind: %w[theorem lemma].include?(kind) ? "theorem" : "definition",
            file: rel,
            start_line: start_idx + 1,
            end_line: end_idx + 1,
            url: "#{@repo_url}/blob/#{@ref}/#{rel}#L#{start_idx + 1}-L#{end_idx + 1}",
            code: snippet
          }
        end
      end

      found
    end

    def load_conformance_reports
      return { servers: [], by_server: {} } unless Dir.exist?(@reports_dir)

      by_server = {}
      Dir.glob(File.join(@reports_dir, "*.json")).sort.each do |path|
        data = JSON.parse(File.read(path, encoding: "UTF-8"))
        summary = data.is_a?(Hash) && data["summary"].is_a?(Hash) ? data["summary"] : data
        next unless summary.is_a?(Hash) && summary["server"]

        server = summary["server"].to_s
        by_server[server] = {
          violated: summary["violated"] || {},
          recommended: summary["recommended"] || {}
        }
      rescue JSON::ParserError
        next
      end

      servers = by_server.keys.sort_by do |s|
        pref = PREFERRED_SERVER_ORDER.index(s)
        [pref ? 0 : 1, pref || 0, s]
      end

      { servers: servers, by_server: by_server }
    end

    def slugify(text)
      text.gsub(/`([^`]*)`/, '\1')
          .gsub(/\*\*([^*]*)\*\*/, '\1')
          .gsub(/\*([^*]*)\*/, '\1')
          .strip.downcase.gsub(/[^a-z0-9_ -]/, "").tr(" ", "-")
    end

    def render_inline_md(text, allow_links: true)
      out = CGI.escapeHTML(text)
      if allow_links
        out = out.gsub(/\[([^\]]+)\]\((https?:\/\/[^)]+)\)/) do
          label = Regexp.last_match(1)
          url = Regexp.last_match(2)
          %(<a href="#{url}" target="_blank" rel="noopener">#{label}</a>)
        end
      end
      out = out.gsub(/\*\*([^*]+)\*\*/) { "<strong>#{Regexp.last_match(1)}</strong>" }
      out.gsub(/`([^`]+)`/) { "<code>#{Regexp.last_match(1)}</code>" }
    end

    def annotate_paragraph(text, sentence_to_rules, oracle_reqs, matched_tracker)
      return render_inline_md(text) if sentence_to_rules.empty?

      matches = []
      sentence_to_rules.each do |sentence, rule_ids|
        pos = 0
        while (idx = text.index(sentence, pos))
          matches << [idx, idx + sentence.length, sentence, rule_ids]
          pos = idx + sentence.length
        end
      end

      return render_inline_md(text) if matches.empty?

      matches.sort_by! { |s, e, _, _| [s, -(e - s)] }
      filtered = []
      last_end = 0
      matches.each do |m|
        next if m[0] < last_end

        filtered << m
        last_end = m[1]
      end

      buf = +""
      cursor = 0
      filtered.each do |s, e, sentence, rule_ids|
        buf << render_inline_md(text[cursor...s]) if s > cursor
        matched_tracker[sentence] = true
        levels = rule_ids.map { |id| oracle_reqs[id]&.level || :must }.uniq
        level_cls = levels.include?(:must) ? "level-must" : "level-should"
        ids_attr = CGI.escapeHTML(rule_ids.join(","))
        title_attr = CGI.escapeHTML(rule_ids.join(", "))
        buf << %(<button type="button" class="spec-sentence #{level_cls}" data-rules="#{ids_attr}" title="#{title_attr}">#{render_inline_md(sentence, allow_links: false)}</button>)
        cursor = e
      end
      buf << render_inline_md(text[cursor..]) if cursor < text.length
      buf
    end

    def render_markdown_doc(doc_id, md, sentence_to_rules, oracle_reqs)
      lines = md.lines(chomp: true)
      html = +""
      toc = []
      matched_tracker = {}
      used_anchors = Hash.new(0)

      in_ul = false
      in_nested_ul = false
      in_ol = false
      in_blockquote = false
      in_code = false
      code_buf = []
      code_lang = ""

      close_blocks = lambda do
        if in_nested_ul
          html << "</ul></li>\n"
          in_nested_ul = false
        end
        if in_ul
          html << "</ul>\n"
          in_ul = false
        end
        if in_ol
          html << "</ol>\n"
          in_ol = false
        end
        if in_blockquote
          html << "</blockquote>\n"
          in_blockquote = false
        end
      end

      lines.each do |line|
        if in_code
          if line.start_with?("```")
            html << %(<pre class="spec-code"><code class="lang-#{CGI.escapeHTML(code_lang)}">#{CGI.escapeHTML(code_buf.join("\n"))}</code></pre>\n)
            in_code = false
            code_buf = []
          else
            code_buf << line
          end
          next
        end

        if line =~ /\A```(\S*)/
          close_blocks.call
          in_code = true
          code_lang = Regexp.last_match(1)
          code_buf = []
          next
        end

        if line.strip.empty?
          close_blocks.call
          next
        end

        if line =~ /\A(\#{1,4})\s+(.*)\z/
          close_blocks.call
          level = Regexp.last_match(1).length
          raw_title = Regexp.last_match(2)
          base_anchor = "#{doc_id}--#{slugify(raw_title)}"
          used_anchors[base_anchor] += 1
          anchor = used_anchors[base_anchor] == 1 ? base_anchor : "#{base_anchor}-#{used_anchors[base_anchor]}"
          toc << { level: level, title: raw_title.gsub("`", ""), anchor: anchor, code: raw_title.include?("`") }
          html << %(<h#{level} id="#{anchor}">#{render_inline_md(raw_title)}</h#{level}>\n)
          next
        end

        if line =~ /\A  [*-]\s+(.*)\z/
          item_text = Regexp.last_match(1)
          if in_ol || in_blockquote
            close_blocks.call
          end
          unless in_ul
            html << "<ul>\n"
            in_ul = true
          end
          unless in_nested_ul
            if html.end_with?("</li>\n")
              html.sub!(/<\/li>\n\z/, "\n<ul class=\"nested\">\n")
            else
              html << "<li><ul class=\"nested\">\n"
            end
            in_nested_ul = true
          end
          html << "<li>#{annotate_paragraph(item_text, sentence_to_rules, oracle_reqs, matched_tracker)}</li>\n"
          next
        end

        if line =~ /\A[*-]\s+(.*)\z/
          item_text = Regexp.last_match(1)
          if in_ol || in_blockquote
            close_blocks.call
          end
          if in_nested_ul
            html << "</ul></li>\n"
            in_nested_ul = false
          end
          unless in_ul
            html << "<ul>\n"
            in_ul = true
          end
          html << "<li>#{annotate_paragraph(item_text, sentence_to_rules, oracle_reqs, matched_tracker)}</li>\n"
          next
        end

        if line =~ /\A\s*\d+\.\s+(.*)\z/
          item_text = Regexp.last_match(1)
          if in_ul || in_blockquote
            close_blocks.call
          end
          unless in_ol
            html << "<ol>\n"
            in_ol = true
          end
          html << "<li>#{annotate_paragraph(item_text, sentence_to_rules, oracle_reqs, matched_tracker)}</li>\n"
          next
        end

        if line =~ /\A>\s?(.*)\z/
          quote_text = Regexp.last_match(1)
          if in_ul || in_ol
            close_blocks.call
          end
          unless in_blockquote
            html << "<blockquote>\n"
            in_blockquote = true
          end
          html << "<p>#{annotate_paragraph(quote_text, sentence_to_rules, oracle_reqs, matched_tracker)}</p>\n"
          next
        end

        close_blocks.call
        html << "<p>#{annotate_paragraph(line, sentence_to_rules, oracle_reqs, matched_tracker)}</p>\n"
      end

      close_blocks.call
      [html, toc, matched_tracker]
    end

    def render_nav_groups(groups, first_doc_id)
      groups.map do |group|
        is_open = group[:docs].any? { |d| d[:id] == first_doc_id }
        open_attr = is_open ? " open" : ""
        sub_html = group[:sub].empty? ? "" : %(<span class="nav-group-sub">#{CGI.escapeHTML(group[:sub])}</span>)

        items_html = group[:docs].map do |d|
          active = d[:id] == first_doc_id ? " is-active" : ""
          <<~ITEM.chomp
            <button type="button" class="nav-doc-btn#{active}" data-doc="#{CGI.escapeHTML(d[:id])}" title="#{CGI.escapeHTML(d[:title])}">
              <span class="nav-doc-label">#{CGI.escapeHTML(d[:short_title])}</span>
              <span class="nav-count">#{d[:rule_count]}</span>
            </button>
          ITEM
        end.join("\n")

        <<~GROUP.chomp
          <details class="nav-group" data-group="#{CGI.escapeHTML(group[:id])}"#{open_attr}>
            <summary class="nav-group-summary">
              <span class="nav-group-title"><span class="nav-caret">&#9656;</span>#{CGI.escapeHTML(group[:title])} #{sub_html}</span>
              <span class="nav-count">#{group[:rule_count]}</span>
            </summary>
            <div class="nav-group-list">
              #{items_html}
            </div>
          </details>
        GROUP
      end.join("\n")
    end

    def render_toc_panels(docs, first_doc_id)
      docs.map do |d|
        hidden = d[:id] == first_doc_id ? "" : " hidden"
        items = d[:toc].map do |t|
          cls = "toc-link toc-l#{t[:level]}#{t[:code] ? " is-code" : ""}"
          %(<a class="#{cls}" href="##{CGI.escapeHTML(t[:anchor])}">#{CGI.escapeHTML(t[:title])}</a>)
        end.join("\n")
        %(<nav class="toc-panel" data-doc-panel="#{CGI.escapeHTML(d[:id])}"#{hidden}>\n#{items}\n</nav>)
      end.join("\n")
    end

    def render_doc_panels(docs, first_doc_id)
      docs.map do |d|
        hidden = d[:id] == first_doc_id ? "" : " hidden"
        source_link =
          if d[:source_url]
            %(<a class="doc-meta-link" href="#{CGI.escapeHTML(d[:source_url])}" target="_blank" rel="noopener">Upstream source</a>)
          else
            ""
          end

        meta_bar = <<~META.chomp
          <div class="doc-meta-bar">
            <span class="doc-meta-path">#{CGI.escapeHTML(d[:path])}</span>
            <span>#{d[:rule_count]} bound requirement#{"s" unless d[:rule_count] == 1} (#{d[:must_count]} Must, #{d[:should_count]} Should)</span>
            #{source_link}
          </div>
        META

        %(<article class="spec-doc" data-doc-panel="#{CGI.escapeHTML(d[:id])}"#{hidden}>\n#{meta_bar}\n#{d[:html]}\n</article>)
      end.join("\n")
    end

    def format_wire(str)
      str.b.bytes.map do |b|
        case b
        when 0x0d then "\\r"
        when 0x0a then "\\n\n"
        when 0x09 then "\\t"
        when 0x20..0x7e then b.chr
        else format("\\x%02x", b)
        end
      end.join.chomp
    end

    def safe_json_for_script(obj)
      JSON.generate(obj).gsub("</", "<\\/").gsub("\u2028", "\\u2028").gsub("\u2029", "\\u2029")
    end
  end
end
