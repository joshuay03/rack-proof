# The grammar the oracle reads

The oracle reads octets with a handful of classifiers: which octets may be in
a method or field name, which are optional whitespace, which may appear in a
field value or a request-target. Each is defined by an ABNF rule in a pinned
text. For every one, a Lean theorem proves that the classifier accepts
exactly the octets the rule allows, by checking all 256 octet values. Every
example on this page is run as a test: the rule must be quoted word for word
from the cited section, and the theorem must be machine-checked without
`sorry` from Lean's three standard axioms.

ABNF strings are case-insensitive (RFC 5234 section 2.3), so `"A"` in HEXDIG
also allows `a`.

## DIGIT

"RFC 5234" section "B.1" defines:

```text
DIGIT = %x30-39 ; 0-9
```

It is formalized by the Lean theorem "RackProof.isDigit_abnf".

The Lean theorem "RackProof.isDigit_abnf" is machine-checked.

## ALPHA

"RFC 5234" section "B.1" defines:

```text
ALPHA = %x41-5A / %x61-7A ; A-Z / a-z
```

It is formalized by the Lean theorem "RackProof.isAlpha_abnf".

The Lean theorem "RackProof.isAlpha_abnf" is machine-checked.

## HEXDIG, the digits of a chunk size

"RFC 5234" section "B.1" defines:

```text
HEXDIG = DIGIT / "A" / "B" / "C" / "D" / "E" / "F"
```

"RFC 9112" section "7.1" defines:

```text
chunk-size = 1*HEXDIG
```

It is formalized by the Lean theorem "RackProof.isHexDigit_abnf".

The Lean theorem "RackProof.isHexDigit_abnf" is machine-checked.

## Optional whitespace

"RFC 5234" section "B.1" defines:

```text
HTAB = %x09 ; horizontal tab
```

"RFC 5234" section "B.1" defines:

```text
SP = %x20
```

"RFC 9110" section "5.6.3" defines:

```text
OWS = *( SP / HTAB )
```

It is formalized by the Lean theorem "RackProof.isOWS_abnf".

The Lean theorem "RackProof.isOWS_abnf" is machine-checked.

## tchar, the octets of methods and field names

"RFC 9110" section "5.6.2" defines:

```text
token = 1*tchar tchar = "!" / "#" / "$" / "%" / "&" / "'" / "*" / "+" / "-" / "." / "^" / "_" / "`" / "|" / "~" / DIGIT / ALPHA
```

It is formalized by the Lean theorem "RackProof.isTchar_abnf".

The Lean theorem "RackProof.isTchar_abnf" is machine-checked.

## Field content

"RFC 9110" section "5.5" defines:

```text
field-vchar = VCHAR / obs-text obs-text = %x80-FF
```

"RFC 5234" section "B.1" defines:

```text
VCHAR = %x21-7E ; visible (printing) characters
```

It is formalized by the Lean theorem "RackProof.isFieldByte_abnf".

The Lean theorem "RackProof.isFieldByte_abnf" is machine-checked.

## URI characters

"RFC 3986" section "2.3" defines:

```text
unreserved = ALPHA / DIGIT / "-" / "." / "_" / "~"
```

It is formalized by the Lean theorem "RackProof.isUnreserved_abnf".

The Lean theorem "RackProof.isUnreserved_abnf" is machine-checked.

"RFC 3986" section "2.2" defines:

```text
sub-delims = "!" / "$" / "&" / "'" / "(" / ")" / "*" / "+" / "," / ";" / "="
```

It is formalized by the Lean theorem "RackProof.isSubDelim_abnf".

The Lean theorem "RackProof.isSubDelim_abnf" is machine-checked.

"RFC 3986" section "3.3" defines:

```text
pchar = unreserved / pct-encoded / sub-delims / ":" / "@"
```

It is formalized by the Lean theorem "RackProof.isPcharByte_abnf".

The Lean theorem "RackProof.isPcharByte_abnf" is machine-checked.

## Octets not allowed in a request-target

"RFC 5234" section "B.1" defines:

```text
CTL = %x00-1F / %x7F ; controls
```

"RFC 9112" section "3" defines:

```text
request-line = method SP request-target SP HTTP-version
```

It is formalized by the Lean theorem "RackProof.isControl_abnf".

The Lean theorem "RackProof.isControl_abnf" is machine-checked.
