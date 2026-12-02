# Does the suite catch incorrect servers?

A conformance suite that passes everything proves nothing. Rack Proof ships a
toy server with switchable defects, each of a kind real servers have had, and
its own tests require that the unmutated toy server passes and that every
mutant is caught (`test/conformance_test.rb`). `rack-proof servers` lists the
defects. This page shows three. Every example is run as a test.

## The unmutated toy server

A client sends this request head:

```http
GET /a%2Fb?x=1 HTTP/1.1
Host: example.com
Accept: text/html
accept: application/json
```

The application must observe:

| key          | value                      |
| ------------ | -------------------------- |
| PATH_INFO    | /a%2Fb                     |
| QUERY_STRING | x=1                        |
| HTTP_ACCEPT  | text/html,application/json |

The server "toy" passes.

## A server that decodes the path

A client sends this request head:

```http
GET /a%2Fb?x=1 HTTP/1.1
Host: example.com
```

The server "toy:decode-path" fails, violating "RACK-ENV-PATH-INFO".

## A server that keeps only the last of repeated fields

A client sends this request head:

```http
GET / HTTP/1.1
Host: example.com
Accept: text/html
accept: application/json
```

The server "toy:last-field-wins" fails, violating "RACK-ENV-HTTP-FIELDS".

## A server that runs the application too early

A client sends these lines, but not the empty line that ends the head:

```http
GET / HTTP/1.1
Host: example.com
```

The server "toy:eager-dispatch" fails, violating "SEC-INCOMPLETE-HEAD".
