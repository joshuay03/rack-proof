# Requests a server must not deliver

The oracle gives one of five verdicts. `accept` means the application must be
invoked once and must observe what the oracle lists. This page shows
`reject`, `incomplete` and `unsupported`; [alternatives.md](alternatives.md)
shows `choice`. Every example is run as a test.

## Rejection

When the oracle's verdict is `reject`, the application must not be invoked,
and the verdict cites the requirement that says so.

A client sends this request head:

```http
GET / HTTP/1.1
Accept: */*
```

The oracle requires the server to reject it, citing "HTTP-HOST-MISSING".

The server "puma" passes.

Whitespace between a field name and its colon is a classic source of request
smuggling, and RFC 9112 §5.1 requires a 400.

A client sends this request head:

```http
GET / HTTP/1.1
Host: example.com
Content-Length : 0
```

The oracle requires the server to reject it, citing "HTTP-FIELD-WS-BEFORE-COLON".

The server "puma" passes.

Where the RFCs leave a dangerous case open, the Rack Proof Security Policy
decides it, and the requirement's identifier and citation say that it is
project policy rather than a standard.

A client sends this request head:

```http
GET /
Host: example.com
```

The oracle requires the server to reject it, citing "SEC-REQUEST-LINE-SYNTAX".

The server "puma" passes.

## Incomplete input

Until the empty line that ends the head has arrived there is no request, and
until every octet its framing announces has arrived there is no body. The
oracle's verdict is `incomplete`: the application must not complete, and any
response is an error.

A client sends these lines, but not the empty line that ends the head:

```http
GET / HTTP/1.1
Host: example.com
```

The oracle's verdict is "incomplete".

The server "puma" passes.

A client sends this request head:

```http
POST /upload HTTP/1.1
Host: example.com
Content-Length: 5
```

The head is followed by this body:

```text
hel
```

The oracle's verdict is "incomplete".

The server "puma" passes.

## Unsupported input

The oracle can also answer `unsupported`, for input outside the modeled
domain. Such a scenario is reported as such and never counted as passing. As
the specification has grown to cover bodies, connections and every
alternative the RFCs permit, no hand-authored or generated scenario is
unsupported any more; the verdict remains so that a gap in the model is
visible rather than silently judged.

## A known failure

Rack Proof found that Puma 8.1.4 delivers a request with two Host field lines
to the application, where RFC 9112 §3.2 requires a 400. The failure is
recorded in `baselines/puma.json`, so it is reported as known while any new
failure fails the run.

A client sends this request head:

```http
GET / HTTP/1.1
Host: example.com
Host: example.org
```

The oracle requires the server to reject it, citing "HTTP-HOST-DUPLICATE".

The server "puma" fails, violating "HTTP-HOST-DUPLICATE".
