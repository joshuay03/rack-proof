// Minimal HTTP/1.x probe server backed by Go's standard library `net/http`.
// Speaks Rack Proof's file-based observation protocol (RACK_PROOF_LOG, RACK_PROOF_RESPOND,
// RACK_PROOF_PORT_FILE) using native HTTP observations (no Rack CGI mapping).

package main

import (
	"encoding/hex"
	"encoding/json"
	"flag"
	"fmt"
	"io"
	"net"
	"net/http"
	"os"
	"os/signal"
	"sort"
	"strconv"
	"strings"
	"sync"
	"sync/atomic"
	"syscall"
	"time"
)

const syncPrefix = "/__rack_proof__/"

var (
	logPath     = os.Getenv("RACK_PROOF_LOG")
	respondPath = os.Getenv("RACK_PROOF_RESPOND")
	portFile    = os.Getenv("RACK_PROOF_PORT_FILE")
	logMu       sync.Mutex
	respondMu   sync.Mutex
	inFlight    atomic.Int64
)

type httpObs struct {
	Method   string     `json:"method"`
	Target   string     `json:"target"`
	Protocol string     `json:"protocol"`
	Host     string     `json:"host,omitempty"`
	Fields   [][]string `json:"fields"`
}

type logRecord struct {
	HTTP     httpObs `json:"http"`
	Body     string  `json:"body"`
	InFlight *int64  `json:"in_flight,omitempty"`
}

type respondDirective struct {
	Status    *int       `json:"status"`
	Headers   [][]string `json:"headers"`
	Body      *string    `json:"body"`
	ReadsBody *bool      `json:"reads_body"`
	DelayMs   int        `json:"delay_ms"`
}

func appendLog(rec logRecord) string {
	b, _ := json.Marshal(rec)
	line := string(b)
	if logPath != "" {
		logMu.Lock()
		defer logMu.Unlock()
		f, err := os.OpenFile(logPath, os.O_APPEND|os.O_CREATE|os.O_WRONLY, 0644)
		if err == nil {
			_, _ = f.WriteString(line + "\n")
			_ = f.Close()
		}
	}
	return line
}

func nextRespondDirective() *respondDirective {
	if respondPath == "" {
		return nil
	}
	respondMu.Lock()
	defer respondMu.Unlock()

	raw, err := os.ReadFile(respondPath)
	if err != nil {
		return nil
	}
	trimmed := strings.TrimSpace(string(raw))
	if trimmed == "" {
		return nil
	}
	if strings.HasPrefix(trimmed, "[") {
		var list []respondDirective
		if err := json.Unmarshal(raw, &list); err != nil || len(list) == 0 {
			return nil
		}
		countPath := respondPath + ".count"
		idx := 0
		if cb, err := os.ReadFile(countPath); err == nil {
			if n, err := strconv.Atoi(strings.TrimSpace(string(cb))); err == nil {
				idx = n
			}
		}
		_ = os.WriteFile(countPath, []byte(strconv.Itoa(idx+1)), 0644)
		if idx >= len(list) {
			idx = len(list) - 1
		}
		d := list[idx]
		return &d
	}
	var d respondDirective
	if err := json.Unmarshal(raw, &d); err != nil {
		return nil
	}
	return &d
}

func collectFields(r *http.Request) [][]string {
	keys := make([]string, 0, len(r.Header))
	for k := range r.Header {
		keys = append(keys, k)
	}
	sort.Strings(keys)
	fields := make([][]string, 0, len(keys))
	for _, k := range keys {
		for _, v := range r.Header[k] {
			fields = append(fields, []string{
				hex.EncodeToString([]byte(k)),
				hex.EncodeToString([]byte(v)),
			})
		}
	}
	return fields
}

func handler(w http.ResponseWriter, r *http.Request) {
	target := r.RequestURI
	if target == "" && r.URL != nil {
		target = r.URL.RequestURI()
	}

	if strings.HasPrefix(target, syncPrefix) {
		n := inFlight.Load()
		appendLog(logRecord{
			HTTP: httpObs{
				Method:   hex.EncodeToString([]byte(r.Method)),
				Target:   hex.EncodeToString([]byte(target)),
				Protocol: hex.EncodeToString([]byte(r.Proto)),
				Fields:   [][]string{},
			},
			Body:     "",
			InFlight: &n,
		})
		w.Header().Set("Content-Type", "text/plain")
		w.WriteHeader(http.StatusOK)
		_, _ = w.Write([]byte("ok"))
		return
	}

	inFlight.Add(1)
	defer inFlight.Add(-1)

	directive := nextRespondDirective()
	readsBody := true
	if directive != nil && directive.ReadsBody != nil {
		readsBody = *directive.ReadsBody
	}

	var body []byte
	if readsBody && r.Body != nil {
		var err error
		body, err = io.ReadAll(r.Body)
		if err != nil {
			// Incomplete or aborted request body: do not log an invocation.
			if hj, ok := w.(http.Hijacker); ok {
				if conn, _, herr := hj.Hijack(); herr == nil {
					_ = conn.Close()
					return
				}
			}
			w.WriteHeader(http.StatusBadRequest)
			return
		}
	}

	if directive != nil && directive.DelayMs > 0 {
		time.Sleep(time.Duration(directive.DelayMs) * time.Millisecond)
	}

	obs := httpObs{
		Method:   hex.EncodeToString([]byte(r.Method)),
		Target:   hex.EncodeToString([]byte(target)),
		Protocol: hex.EncodeToString([]byte(r.Proto)),
		Fields:   collectFields(r),
	}
	if r.Host != "" {
		obs.Host = hex.EncodeToString([]byte(r.Host))
	}

	record := appendLog(logRecord{
		HTTP: obs,
		Body: hex.EncodeToString(body),
	})

	status := http.StatusOK
	if directive != nil && directive.Status != nil {
		status = *directive.Status
	}

	if directive != nil {
		for _, pair := range directive.Headers {
			if len(pair) != 2 {
				continue
			}
			nameBytes, err1 := hex.DecodeString(pair[0])
			valBytes, err2 := hex.DecodeString(pair[1])
			if err1 != nil || err2 != nil {
				continue
			}
			name := string(nameBytes)
			val := string(valBytes)
			w.Header().Add(name, val)
		}
	} else {
		w.Header().Set("Content-Type", "application/json")
	}

	var respBody []byte
	if directive != nil && directive.Body != nil {
		if decoded, err := hex.DecodeString(*directive.Body); err == nil {
			respBody = decoded
		}
	} else {
		respBody = []byte(record)
	}

	// Go's WriteHeader panics on status < 100 or > 999; catch it as 500.
	defer func() {
		if recover() != nil {
			w.WriteHeader(http.StatusInternalServerError)
		}
	}()

	w.WriteHeader(status)
	if r.Method != http.MethodHead && status != http.StatusNoContent && status != http.StatusNotModified && (status < 100 || status >= 200) {
		_, _ = w.Write(respBody)
	}
}

func main() {
	port := flag.Int("port", 0, "TCP port to listen on")
	flag.Parse()

	ln, err := net.Listen("tcp", fmt.Sprintf("127.0.0.1:%d", *port))
	if err != nil {
		fmt.Fprintf(os.Stderr, "listen failed: %v\n", err)
		os.Exit(1)
	}
	actualPort := ln.Addr().(*net.TCPAddr).Port
	if portFile != "" {
		tmp := portFile + ".tmp"
		_ = os.WriteFile(tmp, []byte(fmt.Sprintf("%d\n", actualPort)), 0644)
		_ = os.Rename(tmp, portFile)
	}

	srv := &http.Server{
		Handler: http.HandlerFunc(handler),
	}

	sigCh := make(chan os.Signal, 1)
	signal.Notify(sigCh, syscall.SIGTERM, syscall.SIGINT)
	go func() {
		<-sigCh
		_ = srv.Close()
	}()

	if err := srv.Serve(ln); err != nil && err != http.ErrServerClosed {
		fmt.Fprintf(os.Stderr, "serve failed: %v\n", err)
		os.Exit(1)
	}
}
