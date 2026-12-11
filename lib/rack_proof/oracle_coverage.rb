# frozen_string_literal: true

require "digest"
require "fileutils"
require "json"
require "open3"
require "rbconfig"
require_relative "generator"
require_relative "harness"
require_relative "oracle"
require_relative "scenario"
require_relative "server"

module RackProof
  # Measures line, branch, and declaration coverage of the compiled Lean oracle
  # (formal/RackProof/HTTP/ and formal/RackProof/Rack/) under the scenario
  # suite (issue #59).
  #
  # Lean 4 compiles every module to C under formal/.lake/build/ir/. This tool:
  #   1. Recompiles the RackProof.HTTP.* and RackProof.Rack.* C files with
  #      clang source-based coverage (-fprofile-instr-generate -fcoverage-mapping)
  #      and links an instrumented rackproof-oracle binary in tmp/.
  #   2. Runs AUTHORED + GENERATED scenarios against the instrumented binary
  #      (either judge-only or full ToyServer/Harness execution covering
  #      Response.lean and Check.lean as well).
  #   3. Merges profile data with llvm-profdata, exports coverage JSON via
  #      llvm-cov, filters Lean compiler boilerplate and reference-counting
  #      branches, and maps every remaining function and branch back to its
  #      Lean declaration under formal/RackProof/{HTTP,Rack}/*.lean.
  class OracleCoverage
    class ToolchainError < StandardError; end

    DEFAULT_SEED = 20_261_202
    DEFAULT_COUNT = 600
    TARGET_DIRS = %w[HTTP Rack].freeze

    # Lean compiler-generated helper patterns that do not correspond to user
    # specification logic (typeclass instances, inductive eliminators/splitters,
    # ABI boxing thunks, module initializers).
    BOILERPLATE_RE = /
      \A(?:initialize_|[^:]+:_init_)|
      (?:_ctorIdx|_ctorElim|_elim|_ofNat|_match__\d+_splitter)(?:___[A-Za-z0-9_]+)?\z|
      ___boxed\z|
      (?:^|_)inst(?:Repr|DecidableEq|BEq|Inhabited|ToString|Ord|LT|LE)[A-Z]
    /x

    # Lean runtime reference-counting / reuse optimization branches emitted into
    # generated C. These reflect memory-sharing heuristics rather than semantic
    # branches of the Lean specification.
    RC_BRANCH_RE = /\b(?:v_isShared(?:Check)?_\d+_|lean_is_exclusive|lean_is_scalar|lean_is_marked|lean_io_result_is_error)\b/

    LeanDecl = Data.define(:module_name, :qualified_name, :short_name, :file, :line, :mangled_key)

    Toolchain = Data.define(:clang, :llvm_profdata, :llvm_cov, :lean_sysroot)

    # Discover host clang + llvm-profdata + llvm-cov (distinct from Lean's
    # bundled clang, which omits compiler-rt profile libraries and llvm-cov).
    def self.detect_toolchain(env: ENV)
      lean_path = which("lean") or raise ToolchainError, "lean executable not found in PATH"
      lean_sysroot = File.dirname(File.dirname(File.realpath(lean_path)))

      clang = detect_clang(env, lean_sysroot)
      major = clang_major_version(clang)
      llvm_profdata = detect_llvm_tool(env, "LLVM_PROFDATA", "llvm-profdata", major)
      llvm_cov = detect_llvm_tool(env, "LLVM_COV", "llvm-cov", major)

      Toolchain.new(clang: clang, llvm_profdata: llvm_profdata, llvm_cov: llvm_cov, lean_sysroot: lean_sysroot)
    end

    def self.which(name, exclude_prefix: nil)
      ENV.fetch("PATH", "").split(File::PATH_SEPARATOR).each do |dir|
        candidate = File.join(dir, name)
        next unless File.file?(candidate) && File.executable?(candidate)

        real = begin
          File.realpath(candidate)
        rescue SystemCallError
          candidate
        end
        next if exclude_prefix && real.start_with?(exclude_prefix)

        return candidate
      end
      nil
    end

    def self.detect_clang(env, lean_sysroot)
      return [env["CLANG"]] if env["CLANG"] && !env["CLANG"].empty?

      found = which("clang", exclude_prefix: lean_sysroot)
      return [found] if found

      if RbConfig::CONFIG["host_os"].include?("darwin") && xcrun_find("clang")
        return %w[xcrun clang]
      end

      raise ToolchainError, "host clang not found (set CLANG=/path/to/clang)"
    end

    def self.clang_major_version(clang_cmd)
      out, status = Open3.capture2e(*clang_cmd, "--version")
      return nil unless status.success?

      m = out.match(/(?:clang|LLVM)\s+version\s+(\d+)/i)
      m && m[1]
    rescue SystemCallError
      nil
    end

    def self.detect_llvm_tool(env, env_key, tool, major)
      return [env[env_key]] if env[env_key] && !env[env_key].empty?

      candidates = [tool]
      candidates.unshift("#{tool}-#{major}") if major
      candidates.each do |name|
        found = which(name)
        return [found] if found
      end

      if RbConfig::CONFIG["host_os"].include?("darwin")
        xc = xcrun_find(tool)
        return [xc] if xc
      end

      raise ToolchainError, "#{tool} not found (install llvm or set #{env_key})"
    end

    def self.xcrun_find(tool)
      out, status = Open3.capture2e("xcrun", "--find", tool)
      path = out.strip
      status.success? && !path.empty? && File.executable?(path) ? path : nil
    rescue SystemCallError
      nil
    end

    # Encode a Lean qualified name into the substring Lean 4 uses in C symbol
    # names (dots become '_', '?' becomes '_x3f', "'" becomes '_x27').
    def self.mangle_lean_name(name)
      name.each_char.map do |ch|
        case ch
        when "." then "_"
        when "?" then "_x3f"
        when "'" then "_x27"
        when "!" then "_x21"
        when "-" then "_x2d"
        else ch
        end
      end.join
    end

    # Extract all top-level and `where`-local Lean definitions from
    # formal/RackProof/{HTTP,Rack}/*.lean with their module name and line.
    def self.parse_lean_declarations(root: RackProof::ROOT)
      decls = []
      TARGET_DIRS.each do |dir|
        Dir.glob(File.join(root, "formal/RackProof", dir, "*.lean")).sort.each do |path|
          decls.concat(parse_lean_file(path, root: root))
        end
      end
      decls
    end

    def self.parse_lean_file(path, root: RackProof::ROOT)
      rel = path.delete_prefix("#{root}/")
      module_name = rel.sub(%r{\Aformal/}, "").sub(/\.lean\z/, "").tr("/", ".")
      ns_stack = []
      decls = []
      current_def = nil
      in_where = false

      File.readlines(path, encoding: "UTF-8").each_with_index do |raw, idx|
        line_no = idx + 1
        line = raw.rstrip

        if (m = line.match(/\Anamespace\s+([A-Za-z0-9_.]+)/))
          ns_stack.push(m[1])
          current_def = nil
          in_where = false
          next
        elsif (m = line.match(/\Aend\s+([A-Za-z0-9_.]+)/))
          ns_stack.pop if ns_stack.last == m[1]
          current_def = nil
          in_where = false
          next
        end

        if line.match?(/\Awhere\s*(?:--.*)?\z/)
          in_where = !current_def.nil?
          next
        end

        if (m = line.match(/\A(?:(?:private|protected|partial|nonrec)\s+)*(?:def|abbrev)\s+([A-Za-z_][A-Za-z0-9_.'?!]*)/))
          name = m[1]
          in_where = false
          prefix = ns_stack.empty? ? "" : "#{ns_stack.join(".")}."
          qualified = "#{prefix}#{name}"
          current_def = qualified
          decls << LeanDecl.new(
            module_name: module_name,
            qualified_name: qualified,
            short_name: name,
            file: rel,
            line: line_no,
            mangled_key: mangle_lean_name(qualified)
          )
        elsif in_where && current_def &&
              (m = line.match(/\A  ([a-zA-Z_][A-Za-z0-9_.'?!]*)\s*(?::|\(|\[|\{)/))
          sub = m[1]
          next if %w[if then else match with let fun do return have show by].include?(sub)

          qualified = "#{current_def}.#{sub}"
          decls << LeanDecl.new(
            module_name: module_name,
            qualified_name: qualified,
            short_name: "#{current_def.split(".").last}.#{sub}",
            file: rel,
            line: line_no,
            mangled_key: mangle_lean_name(qualified)
          )
        elsif !line.empty? && !line.start_with?(" ")
          in_where = false
        end
      end

      decls
    end

    def self.boilerplate_symbol?(symbol)
      BOILERPLATE_RE.match?(symbol)
    end

    def self.semantic_branch?(source_line)
      return true if source_line.nil? || source_line.empty?

      !RC_BRANCH_RE.match?(source_line)
    end

    # Map a compiled C function name from +module_name+ back to the owning
    # LeanDecl, or nil if it is compiler boilerplate.
    def self.map_symbol(symbol, module_decls)
      return nil if boilerplate_symbol?(symbol)

      # Normalize specialized stdlib helpers:
      #   lp_RackProof_List_foldl___at___00RackProof_Rack_isHostValue_spec__0
      #   -> RackProof_Rack_isHostValue
      base = symbol.dup
      base = base.sub(/\A[^:]+:/, "") # strip file prefix on static symbols
      if base.include?("___at___")
        # Take the outermost RackProof target in nested specializations.
        parts = base.split("___at___")
        target = parts.reverse.find { |p| p.include?("RackProof_") } || parts.last
        base = target.sub(/\A00/, "").sub(/_spec__\d+.*\z/, "")
      else
        base = base.sub(/\Alp_RackProof_/, "").sub(/\Al_/, "")
      end
      base = base.sub(/\A__private_.*?_0__/, "")
      base = base.sub(/___(?:lam__\d+|redArg|closed__\d+|impl|boxed|aux\d*).*\z/, "")

      # Longest mangled_key prefix match handles `foo.go` vs `foo`, and
      # `ResponseSpec.lengthMismatch` vs `ResponseSpec`.
      best = nil
      module_decls.each do |decl|
        key = decl.mangled_key
        next unless base == key || base.start_with?("#{key}_")

        best = decl if best.nil? || key.length > best.mangled_key.length
      end
      best
    end

    def initialize(root: RackProof::ROOT, work_dir: nil, toolchain: nil)
      @root = root
      @work_dir = work_dir || File.join(root, "tmp/oracle-coverage")
      @toolchain = toolchain
    end

    def toolchain
      @toolchain ||= self.class.detect_toolchain
    end

    # Build the coverage-instrumented rackproof-oracle binary in @work_dir.
    # Recompiles only RackProof/HTTP/*.c and RackProof/Rack/*.c; reuses lake's
    # precompiled objects for all other modules and Lean runtime libraries.
    def build_instrumented
      formal_dir = File.join(@root, "formal")
      ir_dir = File.join(formal_dir, ".lake/build/ir")
      rsp_path = File.join(formal_dir, ".lake/build/bin/rackproof-oracle.rsp")

      unless File.exist?(rsp_path) && !target_c_files(ir_dir).empty?
        out, status = Open3.capture2e("lake", "build", chdir: formal_dir)
        raise "lake build failed:\n#{out}" unless status.success?
      end

      tc = toolchain
      FileUtils.mkdir_p(@work_dir)
      obj_dir = File.join(@work_dir, "objs")
      FileUtils.mkdir_p(obj_dir)

      targets = target_c_files(ir_dir)
      raise "no target C files under #{ir_dir}/RackProof/{HTTP,Rack}" if targets.empty?

      obj_map = {}
      recompiled = false
      targets.each do |c_file|
        rel = c_file.delete_prefix("#{ir_dir}/")
        obj = File.join(obj_dir, "#{rel}.o")
        stamp = "#{obj}.sha256"
        FileUtils.mkdir_p(File.dirname(obj))

        digest = Digest::SHA256.hexdigest("#{tc.clang.join(" ")}\n#{File.binread(c_file)}")
        unless File.exist?(obj) && File.exist?(stamp) && File.read(stamp) == digest
          cmd = [
            *tc.clang, "-c", "-O0", "-g",
            "-fprofile-instr-generate", "-fcoverage-mapping",
            "-I", File.join(tc.lean_sysroot, "include"),
            "-DLEAN_EXPORTING", "-DNDEBUG",
            "-Wno-unused-command-line-argument",
            "-o", obj, c_file
          ]
          out, status = Open3.capture2e(*cmd)
          raise "instrumented compile of #{rel} failed:\n#{out}" unless status.success?

          File.write(stamp, digest)
          recompiled = true
        end
        obj_map["#{c_file}.o.export"] = obj
      end

      bin = File.join(@work_dir, "rackproof-oracle-cov")
      rsp_hash = Digest::SHA256.hexdigest("#{File.binread(rsp_path)}\n#{obj_map.values.sort.join("\n")}")
      bin_stamp = "#{bin}.sha256"

      if recompiled || !File.exist?(bin) || !File.exist?(bin_stamp) || File.read(bin_stamp) != rsp_hash
        link_args = build_link_args(rsp_path, obj_map)
        cmd = [*tc.clang, "-fprofile-instr-generate", "-o", bin, *link_args]
        out, status = Open3.capture2e(*cmd)
        raise "instrumented link failed:\n#{out}" unless status.success?

        File.write(bin_stamp, rsp_hash)
      end

      bin
    end

    # Run scenarios against the instrumented oracle and return a structured
    # coverage report Hash.
    #
    # +mode+ is:
    #   - :full  — runs every scenario through Harness against ToyServer,
    #              exercising request judging (HTTP/*, Interpret, Connection)
    #              AND response/conformance checking (Response, Check).
    #   - :judge — runs oracle.judge directly (no server sockets, ~2s),
    #              exercising HTTP/*, Interpret, and Connection.
    def measure(scenarios: nil, seed: DEFAULT_SEED, count: DEFAULT_COUNT, mode: :full, jobs: 4)
      scenarios ||= default_scenarios(seed: seed, count: count)
      bin = build_instrumented

      prof_dir = File.join(@work_dir, "profiles")
      FileUtils.rm_rf(prof_dir)
      FileUtils.mkdir_p(prof_dir)
      profile_pattern = File.join(prof_dir, "oracle-%p.profraw")

      prev_profile = ENV["LLVM_PROFILE_FILE"]
      ENV["LLVM_PROFILE_FILE"] = profile_pattern
      begin
        case mode
        when :judge
          run_judge_only(bin, scenarios)
        when :full
          run_full_harness(bin, scenarios, jobs: jobs)
        else
          raise ArgumentError, "unknown coverage mode: #{mode.inspect} (expected :full or :judge)"
        end
      ensure
        if prev_profile.nil?
          ENV.delete("LLVM_PROFILE_FILE")
        else
          ENV["LLVM_PROFILE_FILE"] = prev_profile
        end
      end

      profraws = Dir.glob(File.join(prof_dir, "*.profraw")).sort
      raise "no profile data produced in #{prof_dir}" if profraws.empty?

      profdata = File.join(prof_dir, "merged.profdata")
      out, status = Open3.capture2e(*toolchain.llvm_profdata, "merge", "-sparse", *profraws, "-o", profdata)
      raise "llvm-profdata merge failed:\n#{out}" unless status.success?

      json_out, err, status = Open3.capture3(*toolchain.llvm_cov, "export", bin, "-instr-profile=#{profdata}")
      raise "llvm-cov export failed:\n#{err}" unless status.success?

      export = JSON.parse(json_out)
      analyze_export(export, scenario_count: scenarios.size, mode: mode)
    end

    def default_scenarios(seed: DEFAULT_SEED, count: DEFAULT_COUNT)
      authored = Scenario.load_dir(File.join(@root, "scenarios"))
      generated = count.positive? ? Generator.new(seed: seed).take(count) : []
      authored + generated
    end

    # Aggregate raw llvm-cov export JSON into module- and declaration-level
    # line & semantic-branch coverage mapped back to Lean source declarations.
    def analyze_export(export, scenario_count: 0, mode: :full)
      decls = self.class.parse_lean_declarations(root: @root)
      decls_by_module = decls.group_by(&:module_name)
      ir_root = File.join(@root, "formal/.lake/build/ir")

      data = export.fetch("data").first
      c_lines_cache = {}

      # Map each target C file -> Lean module name.
      module_for_c = lambda do |filename|
        next nil unless filename.include?("/RackProof/") && filename.end_with?(".c")

        rel = filename.sub(%r{.*/ir/}, "")
        next nil unless rel.start_with?("RackProof/HTTP/", "RackProof/Rack/")

        rel.sub(/\.c\z/, "").tr("/", ".")
      end

      # Per-declaration accumulators keyed by [module_name, qualified_name].
      decl_stats = {}
      decls.each do |d|
        decl_stats[[d.module_name, d.qualified_name]] = {
          "module" => d.module_name,
          "declaration" => d.qualified_name,
          "short_name" => d.short_name,
          "file" => d.file,
          "line" => d.line,
          "calls" => 0,
          "c_functions" => [],
          "lines_covered" => {},
          "lines_total" => {},
          "branches_covered" => 0,
          "branches_total" => 0,
          "raw_branches_covered" => 0,
          "raw_branches_total" => 0,
          "unhit_branches" => []
        }
      end

      # Per-module file-level summaries (from llvm-cov's own file summary for
      # raw C metrics alongside our semantic declaration metrics).
      raw_by_module = {}
      (data["files"] || []).each do |f|
        mod = module_for_c.call(f["filename"])
        next unless mod

        raw_by_module[mod] = f["summary"]
      end

      unmapped = []
      (data["functions"] || []).each do |fn|
        c_file = (fn["filenames"] || []).first
        next unless c_file

        mod = module_for_c.call(c_file)
        next unless mod

        sym = fn["name"]
        next if self.class.boilerplate_symbol?(sym)

        mod_decls = decls_by_module.fetch(mod, [])
        decl = self.class.map_symbol(sym, mod_decls)
        unless decl
          unmapped << { "module" => mod, "symbol" => sym, "calls" => fn["count"] }
          next
        end

        entry = decl_stats.fetch([mod, decl.qualified_name])
        entry["c_functions"] << sym
        # Track max call count across the primary function and its helpers so
        # a declaration is considered hit if any of its lowered bodies ran.
        entry["calls"] = [entry["calls"], fn["count"].to_i].max

        # Executable lines from code regions in file 0 (the .c file itself).
        (fn["regions"] || []).each do |reg|
          l_start, _, l_end, _, count, file_id, _, kind = reg
          next unless file_id == 0
          next unless kind == 0 # code region (skip skipped/expansion/gap regions)

          (l_start..l_end).each do |ln|
            entry["lines_total"][ln] = true
            entry["lines_covered"][ln] = true if count.to_i.positive?
          end
        end

        c_lines = (c_lines_cache[c_file] ||= File.exist?(c_file) ? File.readlines(c_file, encoding: "UTF-8") : [])

        (fn["branches"] || []).each do |br|
          line_no, _, _, _, t_cnt, f_cnt, file_id = br
          next unless file_id == 0

          t_hit = t_cnt.to_i.positive?
          f_hit = f_cnt.to_i.positive?
          entry["raw_branches_total"] += 2
          entry["raw_branches_covered"] += (t_hit ? 1 : 0) + (f_hit ? 1 : 0)

          src = c_lines[line_no - 1].to_s.strip
          next unless self.class.semantic_branch?(src)

          entry["branches_total"] += 2
          entry["branches_covered"] += (t_hit ? 1 : 0) + (f_hit ? 1 : 0)
          next if t_hit && f_hit

          side = if !t_hit && !f_hit then "both"
                 elsif !t_hit then "true"
                 else "false"
                 end
          entry["unhit_branches"] << {
            "c_file" => c_file.delete_prefix("#{ir_root}/"),
            "c_line" => line_no,
            "unhit_side" => side,
            "true_count" => t_cnt.to_i,
            "false_count" => f_cnt.to_i,
            "code" => src
          }
        end
      end

      # Finalize declaration rows (only those that compiled to at least one C
      # function; pure type/constant/proof-only defs without C code are noted
      # separately as compiled_declarations vs total).
      declarations = decl_stats.values.select { |e| !e["c_functions"].empty? }.map do |e|
        l_cov = e["lines_covered"].size
        l_tot = e["lines_total"].size
        b_cov = e["branches_covered"]
        b_tot = e["branches_total"]
        {
          "module" => e["module"],
          "declaration" => e["declaration"],
          "short_name" => e["short_name"],
          "file" => e["file"],
          "line" => e["line"],
          "calls" => e["calls"],
          "lines_covered" => l_cov,
          "lines_total" => l_tot,
          "line_percent" => pct(l_cov, l_tot),
          "branches_covered" => b_cov,
          "branches_total" => b_tot,
          "branch_percent" => pct(b_cov, b_tot),
          "unhit_branch_outcomes" => b_tot - b_cov,
          "unhit_branches" => e["unhit_branches"]
        }
      end.sort_by { |d| [d["module"], d["line"]] }

      modules = declarations.group_by { |d| d["module"] }.sort.map do |mod, rows|
        l_cov = rows.sum { |r| r["lines_covered"] }
        l_tot = rows.sum { |r| r["lines_total"] }
        b_cov = rows.sum { |r| r["branches_covered"] }
        b_tot = rows.sum { |r| r["branches_total"] }
        d_hit = rows.count { |r| r["calls"].positive? }
        {
          "module" => mod,
          "file" => rows.first["file"],
          "declarations_hit" => d_hit,
          "declarations_total" => rows.size,
          "declaration_percent" => pct(d_hit, rows.size),
          "lines_covered" => l_cov,
          "lines_total" => l_tot,
          "line_percent" => pct(l_cov, l_tot),
          "branches_covered" => b_cov,
          "branches_total" => b_tot,
          "branch_percent" => pct(b_cov, b_tot),
          "raw_c_summary" => raw_by_module[mod]
        }
      end

      tot_l_cov = modules.sum { |m| m["lines_covered"] }
      tot_l_tot = modules.sum { |m| m["lines_total"] }
      tot_b_cov = modules.sum { |m| m["branches_covered"] }
      tot_b_tot = modules.sum { |m| m["branches_total"] }
      tot_d_hit = modules.sum { |m| m["declarations_hit"] }
      tot_d_tot = modules.sum { |m| m["declarations_total"] }

      unhit_decls = declarations.select { |d| d["calls"].zero? }
      partial_decls = declarations.select { |d| d["calls"].positive? && d["unhit_branch_outcomes"].positive? }
                                  .sort_by { |d| [-d["unhit_branch_outcomes"], d["branch_percent"], d["module"], d["line"]] }

      {
        "mode" => mode.to_s,
        "scenarios" => scenario_count,
        "totals" => {
          "declarations_hit" => tot_d_hit,
          "declarations_total" => tot_d_tot,
          "declaration_percent" => pct(tot_d_hit, tot_d_tot),
          "lines_covered" => tot_l_cov,
          "lines_total" => tot_l_tot,
          "line_percent" => pct(tot_l_cov, tot_l_tot),
          "branches_covered" => tot_b_cov,
          "branches_total" => tot_b_tot,
          "branch_percent" => pct(tot_b_cov, tot_b_tot)
        },
        "modules" => modules,
        "declarations" => declarations,
        "unhit_declarations" => unhit_decls,
        "partial_declarations" => partial_decls,
        "unmapped_symbols" => unmapped
      }
    end

    # Render a concise human-readable coverage report.
    def self.format_text(report, module_filter: nil, max_partial: 25)
      mods = report.fetch("modules")
      unhit = report.fetch("unhit_declarations")
      partial = report.fetch("partial_declarations")
      if module_filter
        mods = mods.select { |m| m["module"].include?(module_filter) }
        unhit = unhit.select { |d| d["module"].include?(module_filter) }
        partial = partial.select { |d| d["module"].include?(module_filter) }
      end

      out = []
      out << "Lean Oracle Coverage (mode=#{report["mode"]}, scenarios=#{report["scenarios"]})"
      out << ""
      out << format("%-28s %14s %18s %18s", "Module", "Declarations", "Lines", "Branches (sem.)")
      out << ("-" * 82)
      mods.each do |m|
        out << format("%-28s %5.1f%% (%2d/%-2d) %6.1f%% (%5d/%-5d) %6.1f%% (%4d/%-4d)",
                      m["module"],
                      m["declaration_percent"], m["declarations_hit"], m["declarations_total"],
                      m["line_percent"], m["lines_covered"], m["lines_total"],
                      m["branch_percent"], m["branches_covered"], m["branches_total"])
      end
      unless module_filter
        t = report.fetch("totals")
        out << ("-" * 82)
        out << format("%-28s %5.1f%% (%2d/%-2d) %6.1f%% (%5d/%-5d) %6.1f%% (%4d/%-4d)",
                      "TOTAL",
                      t["declaration_percent"], t["declarations_hit"], t["declarations_total"],
                      t["line_percent"], t["lines_covered"], t["lines_total"],
                      t["branch_percent"], t["branches_covered"], t["branches_total"])
      end

      out << ""
      out << "Unhit Lean declarations (#{unhit.size}):"
      if unhit.empty?
        out << "  (none)"
      else
        unhit.each do |d|
          out << format("  %-44s %s:%d (0/%d branches)",
                        d["declaration"], d["file"], d["line"], d["branches_total"])
        end
      end

      out << ""
      shown = partial.first(max_partial)
      out << "Partially covered declarations with unhit semantic branches (showing #{shown.size} of #{partial.size}):"
      if shown.empty?
        out << "  (none)"
      else
        shown.each do |d|
          out << format("  %-44s %5.1f%% (%3d/%-3d branches, %d unhit)  %s:%d",
                        d["declaration"], d["branch_percent"], d["branches_covered"], d["branches_total"],
                        d["unhit_branch_outcomes"], d["file"], d["line"])
        end
      end

      out.join("\n") + "\n"
    end

    # Check optional minimum coverage thresholds (percentages 0..100).
    # Returns an Array of failure message strings (empty when passing).
    def self.check_thresholds(report, min_line: nil, min_branch: nil, min_decl: nil)
      totals = report.fetch("totals")
      errors = []
      if min_line && totals["line_percent"] < min_line
        errors << format("line coverage %.1f%% is below minimum %.1f%%", totals["line_percent"], min_line)
      end
      if min_branch && totals["branch_percent"] < min_branch
        errors << format("branch coverage %.1f%% is below minimum %.1f%%", totals["branch_percent"], min_branch)
      end
      if min_decl && totals["declaration_percent"] < min_decl
        errors << format("declaration coverage %.1f%% is below minimum %.1f%%", totals["declaration_percent"], min_decl)
      end
      errors
    end

    private

    def target_c_files(ir_dir)
      TARGET_DIRS.flat_map { |d| Dir.glob(File.join(ir_dir, "RackProof", d, "*.c")) }.sort
    end

    def build_link_args(rsp_path, obj_map)
      raw = File.readlines(rsp_path, chomp: true).map { |l| l.gsub(/\A"|"|\z/, "") }
      filtered = []
      i = 0
      while i < raw.length
        arg = raw[i]
        if arg == "--sysroot"
          i += 2
          next
        elsif arg == "-L" && raw[i + 1]&.match?(%r{/lib/(?:glibc|libc)\z})
          i += 2
          next
        elsif arg.match?(%r{\A-L.*/lib/(?:glibc|libc)\z})
          i += 1
          next
        elsif %w[-fuse-ld=lld -Wl,-dead_strip -Wl,--gc-sections -l:ld.so].include?(arg)
          i += 1
          next
        end
        filtered << obj_map.fetch(arg, arg)
        i += 1
      end
      filtered
    end

    def run_judge_only(bin, scenarios)
      oracle = Oracle.new(path: bin)
      begin
        scenarios.each do |s|
          s.inputs.each { |input| oracle.judge(input, respond: s.respond) }
        end
      ensure
        oracle.close
      end
    end

    def run_full_harness(bin, scenarios, jobs:)
      workers = [jobs.to_i, 1].max
      workers = [workers, scenarios.size].min if scenarios.size.positive?
      adapter = Adapters.fetch("toy")
      timeouts = Harness::Timeouts.new(accept: 2.0, reject: 1.0, quiet: 0.1)
      servers = Array.new(workers) { Server.new(adapter).start }
      oracles = Array.new(workers) { Oracle.new(path: bin) }
      begin
        harnesses = servers.zip(oracles).map { |s, o| Harness.new(oracle: o, server: s, timeouts: timeouts) }
        Harness.side_by_side(harnesses, scenarios)
      ensure
        oracles.each { |o| o.close rescue nil }
        servers.each { |s| s.stop rescue nil }
      end
    end

    def pct(covered, total)
      return 100.0 if total.zero?

      ((covered.to_f / total) * 100.0).round(1)
    end
  end
end
