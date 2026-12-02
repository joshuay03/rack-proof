# The first request

This page follows one request through Rack Proof. Every example on it is run
as a test: the sentences are bound to the Lean oracle and to the Ruby harness,
so the page fails if either stops doing what it says.

## What the specification permits

A client sends this request head:

```http
GET /hello?name=world HTTP/1.1
Host: example.com
```

The oracle's verdict is "accept".

The head occupies exactly 53 octets.

The application must observe:

| key             | value       |
| --------------- | ----------- |
| REQUEST_METHOD  | GET         |
| SCRIPT_NAME     |             |
| PATH_INFO       | /hello      |
| QUERY_STRING    | name=world  |
| SERVER_PROTOCOL | HTTP/1.1    |
| HTTP_HOST       | example.com |

Each line of the block above is sent with a CRLF, followed by the empty line
that ends the head. None of these expectations are written in Ruby. The oracle
is compiled from the Lean specification in `formal/`, and the harness only
asks it.

## What a server does

The harness starts an unmodified server on a free port, has it run a probe
application, writes the request to a socket and compares what the application
saw with what the oracle permits.

A client sends this request head:

```http
GET /hello?name=world HTTP/1.1
Host: example.com
```

The server "toy" passes.

The toy server is Rack Proof's own small server, judged like any other. An
unmodified Puma fails the same request: it adds keys of its own without a
period, such as `REQUEST_URI`, and the Rack specification reserves those
names.

A client sends this request head:

```http
GET /hello?name=world HTTP/1.1
Host: example.com
```

The server "puma" fails, violating "RACK-ENV-OWN-KEYS-DOTTED".

## HTTP/1.0

HTTP/1.0 requests are in scope too. HTTP/1.0 does not require a Host field,
but without one the target URI's authority is empty, and RFC 9112 §3.3 lets a
server refuse such a request with a 4xx status (`HTTP-EMPTY-AUTHORITY`). This
example sends one, so the request must be delivered.

A client sends this request head:

```http
GET /hello?name=world HTTP/1.0
Host: example.com
```

The application must observe:

| key             | value      |
| --------------- | ---------- |
| PATH_INFO       | /hello     |
| QUERY_STRING    | name=world |
| SERVER_PROTOCOL | HTTP/1.0   |

The server "toy" passes.

## Fragmentation

How the client's writes are split must not matter. That is a theorem about the
oracle (`receive_eq_parseHead`), and for a server it is something to test.

A client sends this request head:

```http
GET /split HTTP/1.1
Host: example.com
Accept: text/html
```

The client writes it one octet at a time.

The server "toy" passes.
