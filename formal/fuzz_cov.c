/*
 * In-process SanitizerCoverage runtime for coverage-guided fuzzing against
 * the compiled Lean oracle (RackProof.Bytes, RackProof.HTTP.*, RackProof.Rack.*).
 *
 * Written in freestanding C (depending only on <lean/lean.h>) so it compiles
 * cleanly with Lean's bundled `leanc` toolchain on both macOS and Linux without
 * requiring host SDK headers.
 *
 * Only CFG edges inside RackProof.* functions are tracked; inline helpers from
 * <lean/lean.h> (such as lean_ctor_set / lean_dec_ref) are filtered out on
 * first hit so coverage feedback reflects Lean specification branches rather
 * than allocator or refcount state.
 */

#include <lean/lean.h>

#define MAX_GUARDS 262144u

typedef struct {
    const char *dli_fname;
    void       *dli_fbase;
    const char *dli_sname;
    void       *dli_saddr;
} rackproof_dl_info;

extern int dladdr(const void *addr, rackproof_dl_info *info);

static uint32_t g_total_guards = 0;
static uint32_t g_covered_count = 0;
static uint8_t  g_global_seen[MAX_GUARDS];
static uint8_t  g_cur_hit[MAX_GUARDS];
static uint32_t g_touched[MAX_GUARDS];
static uint32_t g_touched_len = 0;
static void*    g_guard_pc[MAX_GUARDS];
/* 0 = unclassified, 1 = RackProof spec function (track), 2 = lean_* helper (ignore) */
static uint8_t  g_guard_kind[MAX_GUARDS];

static int starts_with(const char *s, const char *prefix) {
    while (*prefix) {
        if (*s++ != *prefix++) return 0;
    }
    return 1;
}

static const char *find_substr(const char *haystack, const char *needle) {
    for (const char *p = haystack; *p; p++) {
        if (starts_with(p, needle)) return p;
    }
    return NULL;
}

static uint8_t classify_pc(void *pc) {
    if (!pc) return 1;
    rackproof_dl_info info;
    if (dladdr(pc, &info) && info.dli_sname) {
        const char *sym = info.dli_sname;
        if (sym[0] == '_') sym++;
        /* Ignore Lean C runtime inline helpers and one-time closed-constant initializers */
        if (starts_with(sym, "lean_")) return 2;
        if (starts_with(sym, "_init_") || starts_with(sym, "init_")) return 2;
        if (find_substr(sym, "RackProof_")) return 1;
        /* Ignore non-RackProof compiler helpers */
        return 2;
    }
    return 1;
}

void __sanitizer_cov_trace_pc_guard_init(uint32_t *start, uint32_t *stop) {
    if (start == stop || *start) return;
    for (uint32_t *x = start; x < stop; x++) {
        if (g_total_guards + 1 < MAX_GUARDS) {
            *x = ++g_total_guards;
        } else {
            *x = 0;
        }
    }
}

void __sanitizer_cov_trace_pc_guard(uint32_t *guard) {
    uint32_t id = *guard;
    if (id == 0 || id >= MAX_GUARDS) return;
    uint8_t kind = g_guard_kind[id];
    if (kind == 2) return;
    if (kind == 0) {
        void *pc = __builtin_return_address(0);
        g_guard_pc[id] = pc;
        kind = classify_pc(pc);
        g_guard_kind[id] = kind;
        if (kind == 2) return;
    }
    if (!g_cur_hit[id]) {
        g_cur_hit[id] = 1;
        g_touched[g_touched_len++] = id;
    }
}

static void format_guard_fallback(uint32_t id, char *out, size_t out_size) {
    const char *prefix = "guard#";
    size_t pos = 0;
    while (*prefix && pos + 1 < out_size) out[pos++] = *prefix++;
    char digits[16];
    size_t dlen = 0;
    uint32_t v = id;
    do {
        digits[dlen++] = (char)('0' + (v % 10));
        v /= 10;
    } while (v > 0 && dlen < sizeof(digits));
    while (dlen > 0 && pos + 1 < out_size) out[pos++] = digits[--dlen];
    out[pos] = '\0';
}

/* Demangle a Lean 4 C symbol name (e.g. `lp_RackProof_RackProof_Rack_isHostValue___spec__0`)
 * into a readable Lean declaration name (`RackProof.Rack.isHostValue`). */
static void demangle_lean_symbol(const char *sym, char *out, size_t out_size) {
    if (!sym || !sym[0]) {
        out[0] = '\0';
        return;
    }
    if (sym[0] == '_') sym++;

    const char *p = sym;
    const char *found = find_substr(p, "RackProof_");
    while (found) {
        p = found;
        const char *next = find_substr(found + 10, "RackProof_");
        if (!next) break;
        found = next;
    }
    if (!found && starts_with(p, "l_")) {
        p += 2;
    }

    size_t j = 0;
    while (*p && j + 1 < out_size) {
        if (p[0] == '_' && p[1] == '_' && p[2] == '_') break;
        if (starts_with(p, "_spec__")) break;
        if (starts_with(p, "_closed_")) break;
        if (starts_with(p, "_lam__")) break;
        if (starts_with(p, "_x3f")) {
            out[j++] = '?';
            p += 4;
            continue;
        }
        if (starts_with(p, "_00")) {
            out[j++] = '.';
            p += 3;
            continue;
        }
        if (*p == '_') {
            out[j++] = '.';
            p++;
            continue;
        }
        out[j++] = *p++;
    }
    while (j > 0 && out[j - 1] == '.') j--;
    out[j] = '\0';
}

LEAN_EXPORT lean_object* rackproof_cov_reset(lean_object* w) {
    (void)w;
    for (uint32_t i = 0; i < g_touched_len; i++) {
        g_cur_hit[g_touched[i]] = 0;
    }
    g_touched_len = 0;
    return lean_io_result_mk_ok(lean_box(0));
}

LEAN_EXPORT lean_object* rackproof_cov_reset_global(lean_object* w) {
    (void)w;
    for (uint32_t i = 0; i <= g_total_guards && i < MAX_GUARDS; i++) {
        g_global_seen[i] = 0;
    }
    g_covered_count = 0;
    for (uint32_t i = 0; i < g_touched_len; i++) {
        g_cur_hit[g_touched[i]] = 0;
    }
    g_touched_len = 0;
    return lean_io_result_mk_ok(lean_box(0));
}

LEAN_EXPORT lean_object* rackproof_cov_finish(uint8_t commit, lean_object* w) {
    (void)w;
    uint32_t new_count = 0;
    for (uint32_t i = 0; i < g_touched_len; i++) {
        uint32_t id = g_touched[i];
        if (!g_global_seen[id]) new_count++;
    }
    lean_object* arr = lean_alloc_array(new_count, new_count);
    uint32_t idx = 0;
    for (uint32_t i = 0; i < g_touched_len; i++) {
        uint32_t id = g_touched[i];
        if (!g_global_seen[id]) {
            lean_array_set_core(arr, idx++, lean_box_uint32(id));
            if (commit) {
                g_global_seen[id] = 1;
                g_covered_count++;
            }
        }
    }
    return lean_io_result_mk_ok(arr);
}

LEAN_EXPORT lean_object* rackproof_cov_touched_count(lean_object* w) {
    (void)w;
    return lean_io_result_mk_ok(lean_box_uint32(g_touched_len));
}

LEAN_EXPORT lean_object* rackproof_cov_covered(lean_object* w) {
    (void)w;
    return lean_io_result_mk_ok(lean_box_uint32(g_covered_count));
}

LEAN_EXPORT lean_object* rackproof_cov_total(lean_object* w) {
    (void)w;
    return lean_io_result_mk_ok(lean_box_uint32(g_total_guards));
}

LEAN_EXPORT lean_object* rackproof_cov_hits_all(b_lean_obj_arg target_arr, lean_object* w) {
    (void)w;
    size_t n = lean_array_size(target_arr);
    uint8_t ok = 1;
    for (size_t i = 0; i < n; i++) {
        uint32_t id = lean_unbox_uint32(lean_array_get_core(target_arr, i));
        if (id == 0 || id >= MAX_GUARDS || !g_cur_hit[id]) {
            ok = 0;
            break;
        }
    }
    return lean_io_result_mk_ok(lean_box(ok));
}

LEAN_EXPORT lean_object* rackproof_cov_filter_hit(b_lean_obj_arg target_arr, lean_object* w) {
    (void)w;
    size_t n = lean_array_size(target_arr);
    size_t count = 0;
    for (size_t i = 0; i < n; i++) {
        uint32_t id = lean_unbox_uint32(lean_array_get_core(target_arr, i));
        if (id > 0 && id < MAX_GUARDS && g_cur_hit[id]) count++;
    }
    lean_object* arr = lean_alloc_array(count, count);
    size_t idx = 0;
    for (size_t i = 0; i < n; i++) {
        uint32_t id = lean_unbox_uint32(lean_array_get_core(target_arr, i));
        if (id > 0 && id < MAX_GUARDS && g_cur_hit[id]) {
            lean_array_set_core(arr, idx++, lean_box_uint32(id));
        }
    }
    return lean_io_result_mk_ok(arr);
}

LEAN_EXPORT lean_object* rackproof_cov_symbol(uint32_t guard_id, lean_object* w) {
    (void)w;
    char buf[256];
    if (guard_id == 0 || guard_id >= MAX_GUARDS || !g_guard_pc[guard_id]) {
        format_guard_fallback(guard_id, buf, sizeof(buf));
        return lean_io_result_mk_ok(lean_mk_string(buf));
    }
    rackproof_dl_info info;
    if (dladdr(g_guard_pc[guard_id], &info) && info.dli_sname) {
        demangle_lean_symbol(info.dli_sname, buf, sizeof(buf));
        if (buf[0] == '\0') format_guard_fallback(guard_id, buf, sizeof(buf));
    } else {
        format_guard_fallback(guard_id, buf, sizeof(buf));
    }
    return lean_io_result_mk_ok(lean_mk_string(buf));
}
