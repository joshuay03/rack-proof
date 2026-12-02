# Where the standards give a server a choice

The RFCs often permit more than one behavior. Rack Proof does not pick a
favorite: the oracle's verdict is then `choice`, listing every permitted
alternative, and a server conforms if it satisfies any one of them. Every
example on this page is run as a test.

## Line folding

RFC 9112 §5.2: a server that receives a folded field line must either reject
the message with a 400, or replace each fold with one or more spaces.

A client sends this request head:

```http
GET / HTTP/1.1
Host: example.com
X-Folded: one
  two
```

The oracle permits a choice, citing "HTTP-OBS-FOLD".

The permitted alternatives are:

| alternative         |
| ------------------- |
| reject (status-400) |
| accept              |

The server "puma" passes.

The server "toy" passes.

What is not permitted is to join the lines with nothing between them, which
turns `one` and `two` into a value the client never sent.

A client sends this request head:

```http
GET / HTTP/1.1
Host: example.com
X-Folded: one
  two
```

The server "toy:unfold-without-space" fails, violating "HTTP-OBS-FOLD".

## Methods a server need not implement

A method is any token, and it is case-sensitive. A server delivers the request
with the method unchanged, or answers with an error. It must not "correct" it.

A client sends this request head:

```http
get / HTTP/1.1
Host: example.com
```

The oracle permits a choice, citing "RACK-METHOD-FAITHFUL".

The server "puma" passes.

The server "toy:upcase-method" fails, violating "RACK-METHOD-FAITHFUL".

## Transfer-Encoding with Content-Length

This is the shape of a request-smuggling attack. RFC 9112 §6.3 lets a server
reject it, or frame the body by Transfer-Encoding alone. Framing it by
Content-Length is not among the alternatives.

A client sends this request head:

```http
POST /upload HTTP/1.1
Host: example.com
Content-Length: 3
Transfer-Encoding: chunked
```

The head is followed by these lines of a chunked body:

```text
5
hello
0

```

The oracle permits a choice, citing "HTTP-TRANSFER-ENCODING-AND-CONTENT-LENGTH".

The server "puma" passes.

The server "toy:content-length-over-chunked" fails, violating "HTTP-TRANSFER-ENCODING-AND-CONTENT-LENGTH".

## Request bodies

A body is framed by Content-Length or by the chunked transfer coding. Either
way the application must read exactly the content the client sent.

RFC 9112 §6.3 lets a server refuse a body that has no Content-Length with 411
(Length Required), so the verdict is a choice; if the server delivers the
request instead, the application reads the decoded content.

A client sends this request head:

```http
POST /upload HTTP/1.1
Host: example.com
Transfer-Encoding: chunked
```

The head is followed by these lines of a chunked body:

```text
5
hello
6
 world
0

```

The oracle's verdict is "choice".

The application must read the body "hello world".

The server "puma" passes.

The server "toy:raw-chunked-body" fails, violating "RACK-INPUT-BODY".

## An absolute-form target

RFC 9112 §3.2.2 requires a server to accept a request-target in
absolute-form, and an origin server to ignore Host in favor of the target's
own authority. In a Rack server that authority is what HTTP_HOST must carry,
since that is what an application builds URLs from.

A client sends this request head:

```http
GET http://example.org/a/b?c=d HTTP/1.1
Host: example.com
```

The application must observe:

| key          | value       |
| ------------ | ----------- |
| PATH_INFO    | /a/b        |
| QUERY_STRING | c=d         |
| HTTP_HOST    | example.org |

The server "toy" passes.

The server "toy:reject-absolute-form" fails, violating "HTTP-TARGET-ABSOLUTE-FORM".

Puma 8.1.4 puts the Host field in HTTP_HOST instead. That failure is recorded
in its baseline.

A client sends this request head:

```http
GET http://example.org/a/b?c=d HTTP/1.1
Host: example.com
```

The server "puma" fails, violating "HTTP-TARGET-ABSOLUTE-FORM".
