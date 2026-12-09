/*
 * Minimal HTTP/1.x probe content handler module for upstream NGINX.
 * Speaks Rack Proof's file-based observation protocol (RACK_PROOF_LOG,
 * RACK_PROOF_RESPOND) using native HTTP observations (no Rack CGI mapping).
 */

#include <ngx_config.h>
#include <ngx_core.h>
#include <ngx_http.h>

#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#define SYNC_PREFIX "/__rack_proof__/"
#define SYNC_PREFIX_LEN (sizeof(SYNC_PREFIX) - 1)

extern ngx_module_t ngx_http_rack_proof_module;

typedef struct {
    ngx_flag_t enable;
} ngx_http_rack_proof_loc_conf_t;

typedef struct {
    ngx_str_t name_hex;
    ngx_str_t value_hex;
} rp_header_pair_t;

typedef struct {
    ngx_int_t     present;
    ngx_int_t     has_status;
    ngx_int_t     status;
    ngx_array_t  *headers; /* array of rp_header_pair_t */
    ngx_int_t     has_body;
    ngx_str_t     body_hex;
    ngx_int_t     reads_body;
    ngx_msec_t    delay_ms;
} rp_directive_t;

typedef struct {
    rp_directive_t     directive;
    ngx_event_t        timer;
    ngx_http_request_t *r;
    ngx_int_t          counted_in_flight;
} rp_ctx_t;

static ngx_int_t rp_in_flight = 0;

/* ---------- Hex helpers ---------- */

static ngx_str_t
rp_to_hex(ngx_pool_t *pool, const u_char *data, size_t len)
{
    static const u_char hex[] = "0123456789abcdef";
    ngx_str_t out;
    u_char *p;
    size_t i;

    out.len = len * 2;
    if (out.len == 0) {
        out.data = (u_char *) "";
        return out;
    }

    p = ngx_pnalloc(pool, out.len);
    if (p == NULL) {
        out.len = 0;
        out.data = NULL;
        return out;
    }

    for (i = 0; i < len; i++) {
        p[i * 2]     = hex[data[i] >> 4];
        p[i * 2 + 1] = hex[data[i] & 0x0f];
    }

    out.data = p;
    return out;
}

static int
rp_hex_digit(u_char c)
{
    if (c >= '0' && c <= '9') return c - '0';
    if (c >= 'a' && c <= 'f') return c - 'a' + 10;
    if (c >= 'A' && c <= 'F') return c - 'A' + 10;
    return -1;
}

static ngx_int_t
rp_from_hex(ngx_pool_t *pool, ngx_str_t hex, ngx_str_t *out)
{
    size_t i;
    u_char *p;

    if (hex.len % 2 != 0) {
        return NGX_ERROR;
    }

    out->len = hex.len / 2;
    if (out->len == 0) {
        out->data = (u_char *) "";
        return NGX_OK;
    }

    p = ngx_pnalloc(pool, out->len);
    if (p == NULL) {
        return NGX_ERROR;
    }

    for (i = 0; i < out->len; i++) {
        int hi = rp_hex_digit(hex.data[i * 2]);
        int lo = rp_hex_digit(hex.data[i * 2 + 1]);
        if (hi < 0 || lo < 0) {
            return NGX_ERROR;
        }
        p[i] = (u_char) ((hi << 4) | lo);
    }

    out->data = p;
    return NGX_OK;
}

/* ---------- Minimal JSON parser for RACK_PROOF_RESPOND ---------- */

typedef struct {
    const u_char *p;
    const u_char *end;
    ngx_pool_t   *pool;
} rp_json_t;

static void
rp_json_skip_ws(rp_json_t *j)
{
    while (j->p < j->end && (*j->p == ' ' || *j->p == '\t' || *j->p == '\r' || *j->p == '\n')) {
        j->p++;
    }
}

static ngx_int_t
rp_json_parse_string(rp_json_t *j, ngx_str_t *out)
{
    const u_char *start;
    u_char *buf, *dst;
    size_t max_len;

    rp_json_skip_ws(j);
    if (j->p >= j->end || *j->p != '"') {
        return NGX_ERROR;
    }
    j->p++;
    start = j->p;

    /* Scan to find closing quote to bound buffer size. */
    while (j->p < j->end && *j->p != '"') {
        if (*j->p == '\\') {
            j->p++;
            if (j->p >= j->end) {
                return NGX_ERROR;
            }
        }
        j->p++;
    }
    if (j->p >= j->end) {
        return NGX_ERROR;
    }

    max_len = (size_t) (j->p - start);
    buf = ngx_pnalloc(j->pool, max_len + 1);
    if (buf == NULL) {
        return NGX_ERROR;
    }

    dst = buf;
    {
        const u_char *s = start;
        const u_char *s_end = j->p;
        while (s < s_end) {
            if (*s == '\\' && s + 1 < s_end) {
                s++;
                switch (*s) {
                case '"':  *dst++ = '"';  break;
                case '\\': *dst++ = '\\'; break;
                case '/':  *dst++ = '/';  break;
                case 'b':  *dst++ = '\b'; break;
                case 'f':  *dst++ = '\f'; break;
                case 'n':  *dst++ = '\n'; break;
                case 'r':  *dst++ = '\r'; break;
                case 't':  *dst++ = '\t'; break;
                case 'u':
                    if (s + 4 < s_end) {
                        int d0 = rp_hex_digit(s[1]);
                        int d1 = rp_hex_digit(s[2]);
                        int d2 = rp_hex_digit(s[3]);
                        int d3 = rp_hex_digit(s[4]);
                        if (d0 >= 0 && d1 >= 0 && d2 >= 0 && d3 >= 0) {
                            unsigned cp = (unsigned) ((d0 << 12) | (d1 << 8) | (d2 << 4) | d3);
                            *dst++ = (u_char) (cp & 0xff);
                            s += 4;
                        }
                    }
                    break;
                default:
                    *dst++ = *s;
                    break;
                }
                s++;
            } else {
                *dst++ = *s++;
            }
        }
    }
    *dst = '\0';
    j->p++; /* consume closing '"' */

    if (out != NULL) {
        out->data = buf;
        out->len = (size_t) (dst - buf);
    }
    return NGX_OK;
}

static ngx_int_t
rp_json_parse_int(rp_json_t *j, ngx_int_t *out)
{
    ngx_int_t sign = 1;
    ngx_int_t val = 0;
    ngx_int_t any = 0;

    rp_json_skip_ws(j);
    if (j->p < j->end && *j->p == '-') {
        sign = -1;
        j->p++;
    }
    while (j->p < j->end && *j->p >= '0' && *j->p <= '9') {
        val = val * 10 + (*j->p - '0');
        j->p++;
        any = 1;
    }
    if (!any) {
        return NGX_ERROR;
    }
    /* Skip fractional/exponent part if present. */
    if (j->p < j->end && *j->p == '.') {
        j->p++;
        while (j->p < j->end && *j->p >= '0' && *j->p <= '9') j->p++;
    }
    if (j->p < j->end && (*j->p == 'e' || *j->p == 'E')) {
        j->p++;
        if (j->p < j->end && (*j->p == '+' || *j->p == '-')) j->p++;
        while (j->p < j->end && *j->p >= '0' && *j->p <= '9') j->p++;
    }
    if (out != NULL) {
        *out = sign * val;
    }
    return NGX_OK;
}

static ngx_int_t rp_json_skip_value(rp_json_t *j);

static ngx_int_t
rp_json_skip_value(rp_json_t *j)
{
    rp_json_skip_ws(j);
    if (j->p >= j->end) {
        return NGX_ERROR;
    }

    if (*j->p == '"') {
        return rp_json_parse_string(j, NULL);
    }
    if (*j->p == '{') {
        j->p++;
        rp_json_skip_ws(j);
        if (j->p < j->end && *j->p == '}') {
            j->p++;
            return NGX_OK;
        }
        for (;;) {
            if (rp_json_parse_string(j, NULL) != NGX_OK) return NGX_ERROR;
            rp_json_skip_ws(j);
            if (j->p >= j->end || *j->p != ':') return NGX_ERROR;
            j->p++;
            if (rp_json_skip_value(j) != NGX_OK) return NGX_ERROR;
            rp_json_skip_ws(j);
            if (j->p < j->end && *j->p == ',') {
                j->p++;
                continue;
            }
            if (j->p < j->end && *j->p == '}') {
                j->p++;
                return NGX_OK;
            }
            return NGX_ERROR;
        }
    }
    if (*j->p == '[') {
        j->p++;
        rp_json_skip_ws(j);
        if (j->p < j->end && *j->p == ']') {
            j->p++;
            return NGX_OK;
        }
        for (;;) {
            if (rp_json_skip_value(j) != NGX_OK) return NGX_ERROR;
            rp_json_skip_ws(j);
            if (j->p < j->end && *j->p == ',') {
                j->p++;
                continue;
            }
            if (j->p < j->end && *j->p == ']') {
                j->p++;
                return NGX_OK;
            }
            return NGX_ERROR;
        }
    }
    if (j->end - j->p >= 4 && ngx_strncmp(j->p, "true", 4) == 0) {
        j->p += 4;
        return NGX_OK;
    }
    if (j->end - j->p >= 5 && ngx_strncmp(j->p, "false", 5) == 0) {
        j->p += 5;
        return NGX_OK;
    }
    if (j->end - j->p >= 4 && ngx_strncmp(j->p, "null", 4) == 0) {
        j->p += 4;
        return NGX_OK;
    }
    return rp_json_parse_int(j, NULL);
}

static ngx_int_t
rp_json_parse_headers(rp_json_t *j, ngx_array_t **out_headers)
{
    ngx_array_t *arr;

    rp_json_skip_ws(j);
    if (j->p >= j->end || *j->p != '[') {
        return rp_json_skip_value(j);
    }
    j->p++;

    arr = ngx_array_create(j->pool, 8, sizeof(rp_header_pair_t));
    if (arr == NULL) {
        return NGX_ERROR;
    }

    rp_json_skip_ws(j);
    if (j->p < j->end && *j->p == ']') {
        j->p++;
        *out_headers = arr;
        return NGX_OK;
    }

    for (;;) {
        rp_header_pair_t *pair;
        rp_json_skip_ws(j);
        if (j->p >= j->end || *j->p != '[') return NGX_ERROR;
        j->p++;

        pair = ngx_array_push(arr);
        if (pair == NULL) return NGX_ERROR;

        if (rp_json_parse_string(j, &pair->name_hex) != NGX_OK) return NGX_ERROR;
        rp_json_skip_ws(j);
        if (j->p >= j->end || *j->p != ',') return NGX_ERROR;
        j->p++;
        if (rp_json_parse_string(j, &pair->value_hex) != NGX_OK) return NGX_ERROR;
        rp_json_skip_ws(j);
        if (j->p >= j->end || *j->p != ']') return NGX_ERROR;
        j->p++;

        rp_json_skip_ws(j);
        if (j->p < j->end && *j->p == ',') {
            j->p++;
            continue;
        }
        if (j->p < j->end && *j->p == ']') {
            j->p++;
            *out_headers = arr;
            return NGX_OK;
        }
        return NGX_ERROR;
    }
}

static ngx_int_t
rp_json_parse_directive(rp_json_t *j, rp_directive_t *d)
{
    ngx_memzero(d, sizeof(*d));
    d->present = 1;
    d->status = NGX_HTTP_OK;
    d->reads_body = 1;

    rp_json_skip_ws(j);
    if (j->p >= j->end || *j->p != '{') {
        return NGX_ERROR;
    }
    j->p++;

    rp_json_skip_ws(j);
    if (j->p < j->end && *j->p == '}') {
        j->p++;
        return NGX_OK;
    }

    for (;;) {
        ngx_str_t key;
        if (rp_json_parse_string(j, &key) != NGX_OK) return NGX_ERROR;
        rp_json_skip_ws(j);
        if (j->p >= j->end || *j->p != ':') return NGX_ERROR;
        j->p++;
        rp_json_skip_ws(j);

        if (key.len == 6 && ngx_strncmp(key.data, "status", 6) == 0) {
            if (j->end - j->p >= 4 && ngx_strncmp(j->p, "null", 4) == 0) {
                j->p += 4;
            } else {
                if (rp_json_parse_int(j, &d->status) != NGX_OK) return NGX_ERROR;
                d->has_status = 1;
            }
        } else if (key.len == 7 && ngx_strncmp(key.data, "headers", 7) == 0) {
            if (rp_json_parse_headers(j, &d->headers) != NGX_OK) return NGX_ERROR;
        } else if (key.len == 4 && ngx_strncmp(key.data, "body", 4) == 0) {
            if (j->end - j->p >= 4 && ngx_strncmp(j->p, "null", 4) == 0) {
                j->p += 4;
            } else {
                if (rp_json_parse_string(j, &d->body_hex) != NGX_OK) return NGX_ERROR;
                d->has_body = 1;
            }
        } else if (key.len == 10 && ngx_strncmp(key.data, "reads_body", 10) == 0) {
            if (j->end - j->p >= 4 && ngx_strncmp(j->p, "true", 4) == 0) {
                d->reads_body = 1;
                j->p += 4;
            } else if (j->end - j->p >= 5 && ngx_strncmp(j->p, "false", 5) == 0) {
                d->reads_body = 0;
                j->p += 5;
            } else {
                if (rp_json_skip_value(j) != NGX_OK) return NGX_ERROR;
            }
        } else if (key.len == 8 && ngx_strncmp(key.data, "delay_ms", 8) == 0) {
            ngx_int_t ms = 0;
            if (j->end - j->p >= 4 && ngx_strncmp(j->p, "null", 4) == 0) {
                j->p += 4;
            } else {
                if (rp_json_parse_int(j, &ms) != NGX_OK) return NGX_ERROR;
                d->delay_ms = ms > 0 ? (ngx_msec_t) ms : 0;
            }
        } else {
            if (rp_json_skip_value(j) != NGX_OK) return NGX_ERROR;
        }

        rp_json_skip_ws(j);
        if (j->p < j->end && *j->p == ',') {
            j->p++;
            continue;
        }
        if (j->p < j->end && *j->p == '}') {
            j->p++;
            return NGX_OK;
        }
        return NGX_ERROR;
    }
}

static u_char *
rp_read_file(ngx_pool_t *pool, const char *path, size_t *out_len)
{
    int fd;
    struct stat st;
    u_char *buf;
    ssize_t n, total = 0;

    fd = open(path, O_RDONLY);
    if (fd < 0) {
        return NULL;
    }
    if (fstat(fd, &st) != 0 || st.st_size < 0) {
        close(fd);
        return NULL;
    }

    buf = ngx_pnalloc(pool, (size_t) st.st_size + 1);
    if (buf == NULL) {
        close(fd);
        return NULL;
    }

    while (total < st.st_size) {
        n = read(fd, buf + total, (size_t) (st.st_size - total));
        if (n <= 0) break;
        total += n;
    }
    close(fd);
    buf[total] = '\0';
    *out_len = (size_t) total;
    return buf;
}

static void
rp_next_respond_directive(ngx_pool_t *pool, rp_directive_t *out)
{
    const char *respond_path;
    u_char *raw;
    size_t raw_len = 0;
    rp_json_t j;

    ngx_memzero(out, sizeof(*out));
    out->present = 0;
    out->status = NGX_HTTP_OK;
    out->reads_body = 1;

    respond_path = getenv("RACK_PROOF_RESPOND");
    if (respond_path == NULL || respond_path[0] == '\0') {
        return;
    }

    raw = rp_read_file(pool, respond_path, &raw_len);
    if (raw == NULL || raw_len == 0) {
        return;
    }

    j.p = raw;
    j.end = raw + raw_len;
    j.pool = pool;
    rp_json_skip_ws(&j);
    if (j.p >= j.end) {
        return;
    }

    if (*j.p == '[') {
        ngx_array_t *list;
        rp_directive_t *elts;
        size_t count_path_len;
        char *count_path;
        u_char *cnt_raw;
        size_t cnt_len = 0;
        ngx_uint_t idx = 0;

        j.p++;
        list = ngx_array_create(pool, 4, sizeof(rp_directive_t));
        if (list == NULL) return;

        rp_json_skip_ws(&j);
        if (j.p >= j.end || *j.p == ']') {
            return;
        }

        for (;;) {
            rp_directive_t *item = ngx_array_push(list);
            if (item == NULL) return;
            if (rp_json_parse_directive(&j, item) != NGX_OK) return;
            rp_json_skip_ws(&j);
            if (j.p < j.end && *j.p == ',') {
                j.p++;
                continue;
            }
            if (j.p < j.end && *j.p == ']') {
                j.p++;
                break;
            }
            return;
        }

        if (list->nelts == 0) {
            return;
        }

        count_path_len = strlen(respond_path) + sizeof(".count");
        count_path = ngx_pnalloc(pool, count_path_len);
        if (count_path != NULL) {
            snprintf(count_path, count_path_len, "%s.count", respond_path);
            cnt_raw = rp_read_file(pool, count_path, &cnt_len);
            if (cnt_raw != NULL && cnt_len > 0) {
                long parsed = strtol((const char *) cnt_raw, NULL, 10);
                if (parsed > 0) {
                    idx = (ngx_uint_t) parsed;
                }
            }
            {
                int fd = open(count_path, O_WRONLY | O_CREAT | O_TRUNC, 0644);
                if (fd >= 0) {
                    char numbuf[32];
                    int n = snprintf(numbuf, sizeof(numbuf), "%lu", (unsigned long) (idx + 1));
                    if (n > 0) {
                        ssize_t nw = write(fd, numbuf, (size_t) n);
                        (void) nw;
                    }
                    close(fd);
                }
            }
        }

        if (idx >= list->nelts) {
            idx = list->nelts - 1;
        }
        elts = list->elts;
        *out = elts[idx];
    } else if (*j.p == '{') {
        rp_directive_t d;
        if (rp_json_parse_directive(&j, &d) == NGX_OK) {
            *out = d;
        }
    }
}

/* ---------- Observation logging ---------- */

static ngx_str_t
rp_extract_target(ngx_http_request_t *r)
{
    /*
     * For absolute-form requests (e.g. GET http://example.com/p?q HTTP/1.1),
     * nginx strips the scheme+authority out of r->unparsed_uri, so recover the
     * full request-target token from r->request_line.
     */
    if (r->schema_start != NULL && r->request_line.len > 0) {
        u_char *p = r->request_line.data;
        u_char *end = p + r->request_line.len;
        u_char *tok_start, *tok_end;

        while (p < end && *p != ' ') p++;
        while (p < end && *p == ' ') p++;
        tok_start = p;
        while (p < end && *p != ' ') p++;
        tok_end = p;

        if (tok_end > tok_start) {
            ngx_str_t target;
            target.data = tok_start;
            target.len = (size_t) (tok_end - tok_start);
            return target;
        }
    }

    return r->unparsed_uri;
}

static ngx_str_t
rp_collect_request_body(ngx_http_request_t *r)
{
    ngx_str_t empty = ngx_null_string;
    ngx_chain_t *cl;
    size_t total = 0;
    u_char *buf, *p;

    if (r->request_body == NULL || r->request_body->bufs == NULL) {
        return empty;
    }

    for (cl = r->request_body->bufs; cl != NULL; cl = cl->next) {
        ngx_buf_t *b = cl->buf;
        if (b->in_file) {
            total += (size_t) (b->file_last - b->file_pos);
        } else {
            total += (size_t) (b->last - b->pos);
        }
    }

    if (total == 0) {
        return empty;
    }

    buf = ngx_pnalloc(r->pool, total);
    if (buf == NULL) {
        return empty;
    }
    p = buf;

    for (cl = r->request_body->bufs; cl != NULL; cl = cl->next) {
        ngx_buf_t *b = cl->buf;
        if (b->in_file) {
            size_t len = (size_t) (b->file_last - b->file_pos);
            if (len > 0 && b->file != NULL && b->file->fd != NGX_INVALID_FILE) {
                ssize_t n = pread(b->file->fd, p, len, b->file_pos);
                if (n > 0) {
                    p += n;
                }
            }
        } else {
            size_t len = (size_t) (b->last - b->pos);
            if (len > 0) {
                p = ngx_cpymem(p, b->pos, len);
            }
        }
    }

    {
        ngx_str_t out;
        out.data = buf;
        out.len = (size_t) (p - buf);
        return out;
    }
}

typedef struct {
    u_char *data;
    size_t  len;
    size_t  cap;
    ngx_pool_t *pool;
} rp_strbuf_t;

static void
rp_sb_init(rp_strbuf_t *sb, ngx_pool_t *pool, size_t initial_cap)
{
    sb->pool = pool;
    sb->len = 0;
    sb->cap = initial_cap > 64 ? initial_cap : 64;
    sb->data = ngx_pnalloc(pool, sb->cap);
}

static void
rp_sb_append(rp_strbuf_t *sb, const u_char *data, size_t len)
{
    if (sb->data == NULL || len == 0) return;
    if (sb->len + len > sb->cap) {
        size_t new_cap = sb->cap * 2;
        u_char *new_data;
        while (new_cap < sb->len + len) {
            new_cap *= 2;
        }
        new_data = ngx_pnalloc(sb->pool, new_cap);
        if (new_data == NULL) {
            sb->data = NULL;
            return;
        }
        ngx_memcpy(new_data, sb->data, sb->len);
        sb->data = new_data;
        sb->cap = new_cap;
    }
    ngx_memcpy(sb->data + sb->len, data, len);
    sb->len += len;
}

static void
rp_sb_append_cstr(rp_strbuf_t *sb, const char *s)
{
    rp_sb_append(sb, (const u_char *) s, strlen(s));
}

static ngx_str_t
rp_append_log(ngx_http_request_t *r, ngx_int_t include_fields, ngx_str_t body,
              ngx_int_t has_in_flight, ngx_int_t in_flight_val)
{
    rp_strbuf_t sb;
    ngx_str_t target = rp_extract_target(r);
    ngx_str_t method_hex = rp_to_hex(r->pool, r->method_name.data, r->method_name.len);
    ngx_str_t target_hex = rp_to_hex(r->pool, target.data, target.len);
    ngx_str_t proto_hex  = rp_to_hex(r->pool, r->http_protocol.data, r->http_protocol.len);
    ngx_str_t body_hex   = rp_to_hex(r->pool, body.data, body.len);
    ngx_str_t line;
    const char *log_path;

    rp_sb_init(&sb, r->pool, 512 + body_hex.len);

    rp_sb_append_cstr(&sb, "{\"http\":{\"method\":\"");
    rp_sb_append(&sb, method_hex.data, method_hex.len);
    rp_sb_append_cstr(&sb, "\",\"target\":\"");
    rp_sb_append(&sb, target_hex.data, target_hex.len);
    rp_sb_append_cstr(&sb, "\",\"protocol\":\"");
    rp_sb_append(&sb, proto_hex.data, proto_hex.len);
    rp_sb_append_cstr(&sb, "\"");

    if (include_fields && r->host_start != NULL && r->host_end != NULL
        && r->host_end > r->host_start)
    {
        ngx_str_t host_hex = rp_to_hex(r->pool, r->host_start,
                                       (size_t) (r->host_end - r->host_start));
        rp_sb_append_cstr(&sb, ",\"host\":\"");
        rp_sb_append(&sb, host_hex.data, host_hex.len);
        rp_sb_append_cstr(&sb, "\"");
    }

    rp_sb_append_cstr(&sb, ",\"fields\":[");
    if (include_fields) {
        ngx_list_part_t *part = &r->headers_in.headers.part;
        ngx_table_elt_t *h = part->elts;
        ngx_uint_t i;
        ngx_int_t first = 1;

        for (i = 0; /* void */; i++) {
            if (i >= part->nelts) {
                if (part->next == NULL) break;
                part = part->next;
                h = part->elts;
                i = 0;
            }
            {
                ngx_str_t k_hex = rp_to_hex(r->pool, h[i].key.data, h[i].key.len);
                ngx_str_t v_hex = rp_to_hex(r->pool, h[i].value.data, h[i].value.len);
                if (!first) {
                    rp_sb_append_cstr(&sb, ",");
                }
                first = 0;
                rp_sb_append_cstr(&sb, "[\"");
                rp_sb_append(&sb, k_hex.data, k_hex.len);
                rp_sb_append_cstr(&sb, "\",\"");
                rp_sb_append(&sb, v_hex.data, v_hex.len);
                rp_sb_append_cstr(&sb, "\"]");
            }
        }
    }
    rp_sb_append_cstr(&sb, "]},\"body\":\"");
    rp_sb_append(&sb, body_hex.data, body_hex.len);
    rp_sb_append_cstr(&sb, "\"");

    if (has_in_flight) {
        char numbuf[32];
        int n = snprintf(numbuf, sizeof(numbuf), ",\"in_flight\":%ld", (long) in_flight_val);
        if (n > 0) {
            rp_sb_append(&sb, (const u_char *) numbuf, (size_t) n);
        }
    }
    rp_sb_append_cstr(&sb, "}");

    line.data = sb.data;
    line.len = sb.len;

    log_path = getenv("RACK_PROOF_LOG");
    if (log_path != NULL && log_path[0] != '\0' && line.data != NULL) {
        int fd = open(log_path, O_WRONLY | O_CREAT | O_APPEND, 0644);
        if (fd >= 0) {
            u_char *with_nl = ngx_pnalloc(r->pool, line.len + 1);
            if (with_nl != NULL) {
                ngx_memcpy(with_nl, line.data, line.len);
                with_nl[line.len] = '\n';
                {
                    ssize_t nw = write(fd, with_nl, line.len + 1);
                    (void) nw;
                }
            }
            close(fd);
        }
    }

    return line;
}

/* ---------- Response sending ---------- */

static ngx_int_t
rp_send_response(ngx_http_request_t *r, ngx_int_t status, ngx_str_t body,
                 ngx_int_t set_default_json_ct, rp_directive_t *directive)
{
    ngx_int_t rc;
    ngx_buf_t *b;
    ngx_chain_t out;
    ngx_int_t has_explicit_cl = 0;
    ngx_int_t has_explicit_te = 0;
    ngx_int_t has_content_type = 0;
    ngx_int_t no_body;

    if (status < 100 || status > 999) {
        return NGX_HTTP_INTERNAL_SERVER_ERROR;
    }

    r->headers_out.status = (ngx_uint_t) status;

    if (directive != NULL && directive->present && directive->headers != NULL) {
        rp_header_pair_t *pairs = directive->headers->elts;
        ngx_uint_t i;

        for (i = 0; i < directive->headers->nelts; i++) {
            ngx_str_t name, val;
            if (rp_from_hex(r->pool, pairs[i].name_hex, &name) != NGX_OK
                || rp_from_hex(r->pool, pairs[i].value_hex, &val) != NGX_OK)
            {
                return NGX_HTTP_INTERNAL_SERVER_ERROR;
            }

            if (name.len == 12 && ngx_strncasecmp(name.data, (u_char *) "content-type", 12) == 0
                && !has_content_type)
            {
                r->headers_out.content_type = val;
                r->headers_out.content_type_len = val.len;
                has_content_type = 1;
            } else if (name.len == 14
                       && ngx_strncasecmp(name.data, (u_char *) "content-length", 14) == 0)
            {
                ngx_int_t cl = ngx_atoi(val.data, val.len);
                if (cl >= 0 && !has_explicit_cl) {
                    r->headers_out.content_length_n = cl;
                    has_explicit_cl = 1;
                } else {
                    ngx_table_elt_t *h = ngx_list_push(&r->headers_out.headers);
                    if (h == NULL) return NGX_HTTP_INTERNAL_SERVER_ERROR;
                    h->hash = 1;
                    h->key = name;
                    h->value = val;
                    has_explicit_cl = 1;
                }
            } else {
                ngx_table_elt_t *h = ngx_list_push(&r->headers_out.headers);
                if (h == NULL) return NGX_HTTP_INTERNAL_SERVER_ERROR;
                h->hash = 1;
                h->key = name;
                h->value = val;
                if (name.len == 17
                    && ngx_strncasecmp(name.data, (u_char *) "transfer-encoding", 17) == 0)
                {
                    has_explicit_te = 1;
                }
            }
        }
    } else if (set_default_json_ct) {
        ngx_str_set(&r->headers_out.content_type, "application/json");
        r->headers_out.content_type_len = r->headers_out.content_type.len;
    }

    no_body = (r->method == NGX_HTTP_HEAD)
              || (status == NGX_HTTP_NO_CONTENT)
              || (status == NGX_HTTP_NOT_MODIFIED)
              || (status >= 100 && status < 200);

    if (no_body) {
        if (!has_explicit_cl && !has_explicit_te
            && status != NGX_HTTP_NO_CONTENT
            && status != NGX_HTTP_NOT_MODIFIED
            && !(status >= 100 && status < 200))
        {
            r->headers_out.content_length_n = (off_t) body.len;
        }
        r->header_only = 1;
        return ngx_http_send_header(r);
    }

    if (!has_explicit_cl && !has_explicit_te) {
        r->headers_out.content_length_n = (off_t) body.len;
    }

    rc = ngx_http_send_header(r);
    if (rc == NGX_ERROR || rc > NGX_OK || r->header_only) {
        return rc;
    }

    b = ngx_calloc_buf(r->pool);
    if (b == NULL) {
        return NGX_HTTP_INTERNAL_SERVER_ERROR;
    }

    if (body.len > 0) {
        b->pos = body.data;
        b->last = body.data + body.len;
        b->memory = 1;
    }
    b->last_buf = (r == r->main) ? 1 : 0;
    b->last_in_chain = 1;

    out.buf = b;
    out.next = NULL;

    return ngx_http_output_filter(r, &out);
}

static ngx_int_t
rp_finish_request(ngx_http_request_t *r, rp_ctx_t *ctx)
{
    ngx_str_t req_body;
    ngx_str_t record;
    ngx_str_t resp_body;
    ngx_int_t status;

    if (ctx->directive.reads_body) {
        req_body = rp_collect_request_body(r);
    } else {
        req_body.data = (u_char *) "";
        req_body.len = 0;
    }

    record = rp_append_log(r, 1, req_body, 0, 0);

    status = ctx->directive.present && ctx->directive.has_status
             ? ctx->directive.status
             : NGX_HTTP_OK;

    if (ctx->directive.present && ctx->directive.has_body) {
        if (rp_from_hex(r->pool, ctx->directive.body_hex, &resp_body) != NGX_OK) {
            return NGX_HTTP_INTERNAL_SERVER_ERROR;
        }
    } else {
        resp_body = record;
    }

    return rp_send_response(r, status, resp_body, !ctx->directive.present, &ctx->directive);
}

/* ---------- Cleanup, timer, and body callbacks ---------- */

static void
rp_cleanup_handler(void *data)
{
    rp_ctx_t *ctx = data;

    if (ctx->timer.timer_set) {
        ngx_del_timer(&ctx->timer);
    }
    if (ctx->counted_in_flight) {
        rp_in_flight--;
        ctx->counted_in_flight = 0;
    }
}

static void
rp_timer_handler(ngx_event_t *ev)
{
    rp_ctx_t *ctx = ev->data;
    ngx_http_request_t *r = ctx->r;
    ngx_int_t rc;

    rc = rp_finish_request(r, ctx);
    ngx_http_finalize_request(r, rc);
}

static void
rp_body_handler(ngx_http_request_t *r)
{
    rp_ctx_t *ctx;
    ngx_int_t rc;

    ctx = ngx_http_get_module_ctx(r, ngx_http_rack_proof_module);
    if (ctx == NULL) {
        ngx_http_finalize_request(r, NGX_HTTP_INTERNAL_SERVER_ERROR);
        return;
    }

    if (ctx->directive.delay_ms > 0) {
        ctx->timer.handler = rp_timer_handler;
        ctx->timer.data = ctx;
        ctx->timer.log = r->connection->log;
        ngx_add_timer(&ctx->timer, ctx->directive.delay_ms);
        return;
    }

    rc = rp_finish_request(r, ctx);
    ngx_http_finalize_request(r, rc);
}

/* ---------- Main content phase handler ---------- */

static ngx_int_t
ngx_http_rack_proof_handler(ngx_http_request_t *r)
{
    ngx_http_rack_proof_loc_conf_t *lcf;
    rp_ctx_t *ctx;
    ngx_pool_cleanup_t *cln;
    ngx_str_t target;
    ngx_int_t rc;

    lcf = ngx_http_get_module_loc_conf(r, ngx_http_rack_proof_module);
    if (lcf == NULL || !lcf->enable) {
        return NGX_DECLINED;
    }

    target = rp_extract_target(r);
    if (target.len >= SYNC_PREFIX_LEN
        && ngx_strncmp(target.data, SYNC_PREFIX, SYNC_PREFIX_LEN) == 0)
    {
        ngx_str_t empty = ngx_null_string;
        ngx_str_t ok_body = ngx_string("ok");

        rc = ngx_http_discard_request_body(r);
        if (rc != NGX_OK) {
            return rc;
        }

        (void) rp_append_log(r, 0, empty, 1, rp_in_flight);

        ngx_str_set(&r->headers_out.content_type, "text/plain");
        r->headers_out.content_type_len = r->headers_out.content_type.len;
        return rp_send_response(r, NGX_HTTP_OK, ok_body, 0, NULL);
    }

    ctx = ngx_pcalloc(r->pool, sizeof(rp_ctx_t));
    if (ctx == NULL) {
        return NGX_HTTP_INTERNAL_SERVER_ERROR;
    }
    ctx->r = r;
    ngx_http_set_ctx(r, ctx, ngx_http_rack_proof_module);

    cln = ngx_pool_cleanup_add(r->pool, 0);
    if (cln == NULL) {
        return NGX_HTTP_INTERNAL_SERVER_ERROR;
    }
    cln->handler = rp_cleanup_handler;
    cln->data = ctx;

    rp_in_flight++;
    ctx->counted_in_flight = 1;

    rp_next_respond_directive(r->pool, &ctx->directive);

    if (ctx->directive.reads_body) {
        rc = ngx_http_read_client_request_body(r, rp_body_handler);
        if (rc >= NGX_HTTP_SPECIAL_RESPONSE) {
            return rc;
        }
        return NGX_DONE;
    }

    rc = ngx_http_discard_request_body(r);
    if (rc != NGX_OK) {
        return rc;
    }

    if (ctx->directive.delay_ms > 0) {
        r->main->count++;
        ctx->timer.handler = rp_timer_handler;
        ctx->timer.data = ctx;
        ctx->timer.log = r->connection->log;
        ngx_add_timer(&ctx->timer, ctx->directive.delay_ms);
        return NGX_DONE;
    }

    return rp_finish_request(r, ctx);
}

/* ---------- Module boilerplate ---------- */

static void *
ngx_http_rack_proof_create_loc_conf(ngx_conf_t *cf)
{
    ngx_http_rack_proof_loc_conf_t *conf;

    conf = ngx_pcalloc(cf->pool, sizeof(ngx_http_rack_proof_loc_conf_t));
    if (conf == NULL) {
        return NULL;
    }
    conf->enable = NGX_CONF_UNSET;
    return conf;
}

static char *
ngx_http_rack_proof_merge_loc_conf(ngx_conf_t *cf, void *parent, void *child)
{
    ngx_http_rack_proof_loc_conf_t *prev = parent;
    ngx_http_rack_proof_loc_conf_t *conf = child;

    ngx_conf_merge_value(conf->enable, prev->enable, 0);
    return NGX_CONF_OK;
}

static ngx_int_t
ngx_http_rack_proof_init(ngx_conf_t *cf)
{
    ngx_http_handler_pt        *h;
    ngx_http_core_main_conf_t  *cmcf;

    cmcf = ngx_http_conf_get_module_main_conf(cf, ngx_http_core_module);
    h = ngx_array_push(&cmcf->phases[NGX_HTTP_CONTENT_PHASE].handlers);
    if (h == NULL) {
        return NGX_ERROR;
    }

    *h = ngx_http_rack_proof_handler;
    return NGX_OK;
}

static ngx_command_t ngx_http_rack_proof_commands[] = {
    {
        ngx_string("rack_proof"),
        NGX_HTTP_SRV_CONF | NGX_HTTP_LOC_CONF | NGX_CONF_FLAG,
        ngx_conf_set_flag_slot,
        NGX_HTTP_LOC_CONF_OFFSET,
        offsetof(ngx_http_rack_proof_loc_conf_t, enable),
        NULL
    },
    ngx_null_command
};

static ngx_http_module_t ngx_http_rack_proof_module_ctx = {
    NULL,                                 /* preconfiguration */
    ngx_http_rack_proof_init,             /* postconfiguration */
    NULL,                                 /* create main configuration */
    NULL,                                 /* init main configuration */
    NULL,                                 /* create server configuration */
    NULL,                                 /* merge server configuration */
    ngx_http_rack_proof_create_loc_conf,  /* create location configuration */
    ngx_http_rack_proof_merge_loc_conf    /* merge location configuration */
};

ngx_module_t ngx_http_rack_proof_module = {
    NGX_MODULE_V1,
    &ngx_http_rack_proof_module_ctx,      /* module context */
    ngx_http_rack_proof_commands,         /* module directives */
    NGX_HTTP_MODULE,                      /* module type */
    NULL,                                 /* init master */
    NULL,                                 /* init module */
    NULL,                                 /* init process */
    NULL,                                 /* init thread */
    NULL,                                 /* exit thread */
    NULL,                                 /* exit process */
    NULL,                                 /* exit master */
    NGX_MODULE_V1_PADDING
};
