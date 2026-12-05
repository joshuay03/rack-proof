# frozen_string_literal: true

require "json"
require "rack_proof"

# Maps each RFC/Rack quote (and each plain-English security policy rule)
# in docs/ directly to its Lean formalization and an executable oracle example.
module RequirementSteps
  Entry = Data.define(:id, :lean, :input, :respond)

  module_function

  def response_for(spec)
    case spec
    when nil then nil
    when /\AThe application answers with status (\d+) and no content\.\z/
      RackProof::Response.new(status: Regexp.last_match(1).to_i, headers: [], body: "")
    when /\AThe application answers with status (\d+) and then with status (\d+)\.\z/
      [RackProof::Response.new(status: Regexp.last_match(1).to_i, headers: [%w[content-type text/plain]], body: "hello"),
       RackProof::Response.new(status: Regexp.last_match(2).to_i, headers: [], body: "")]
    when /\AThe application returns a "([^"]+)" body\.\z/
      RackProof::Response.new(status: 200, headers: [%w[content-type text/plain]], body: "hello", body_kind: Regexp.last_match(1))
    when /\AThe application asks to switch to "([^"]+)"\.\z/
      RackProof::Response.new(status: 200, headers: [%w[content-type text/plain]], body: "", protocol: Regexp.last_match(1))
    when /\AThe application appends a callable to rack\.response_finished\.\z/
      RackProof::Response.new(status: 200, headers: [%w[content-type text/plain]], body: "ok", response_finished: true)
    when /\AThe application raises an error after appending to rack\.response_finished\.\z/
      RackProof::Response.new(status: 200, headers: [%w[content-type text/plain]], body: "ok", response_finished: true, raise_error: true)
    when /\AThe application sends early hints\.\z/
      RackProof::Response.new(status: 200, headers: [%w[content-type text/html]], body: "ok", early_hints: [[["link", "</style.css>; rel=preload; as=style"]]])
    when /\AThe application reads rack\.input with "([^"]+)"\.\z/
      mode = Regexp.last_match(1)
      RackProof::Response.new(status: 200, headers: [%w[content-type text/plain]], body: "ok", input_mode: mode, reads_body: mode != "close")
    when /\AThe application writes to rack\.errors\.\z/
      RackProof::Response.new(status: 200, headers: [%w[content-type text/plain]], body: "ok", write_errors: true)
    when /\AThe application returns a multi-value header\.\z/
      RackProof::Response.new(status: 200, headers: [%w[content-type text/plain], %w[x-multi one], %w[x-multi two]], body: "ok")
    when /\AThe application does not read the request body\.\z/
      RackProof::Response.new(status: 200, headers: [%w[content-length 2]], body: "ok", reads_body: false)
    else raise "unknown response spec: #{spec}"
    end
  end

  def verify!(id)
    @verified ||= {}
    return if @verified[id]

    entry = ENTRIES.fetch(id)
    raise "the Lean registry has no requirement #{id}" unless DocSteps.oracle.requirements.key?(id)

    entry.lean.each do |kind, decl|
      actual = RackProofTest::Formal.kind(decl)
      raise "Lean #{kind} #{decl} missing (got #{actual.inspect})" unless actual == kind
    end

    verdict = DocSteps.oracle.judge(DocSteps.unescape(entry.input), respond: response_for(entry.respond))
    unless JSON.generate(verdict.raw).include?("\"#{id}\"")
      raise "the oracle's #{verdict.kind} verdict does not cite #{id}"
    end

    @verified[id] = true
  end

  ENTRIES = {
    "HTTP-FIELD-WS-BEFORE-COLON" => Entry.new(id: "HTTP-FIELD-WS-BEFORE-COLON", lean: [["definition", "RackProof.HTTP.parseFieldLine"], ["theorem", "RackProof.HTTP.parseFieldLine_some"], ["definition", "RackProof.Rack.lenientFields"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\nX-Spaced : value\\r\\n\\r\\n", respond: nil),
    "HTTP-HOST-MISSING" => Entry.new(id: "HTTP-HOST-MISSING", lean: [["definition", "RackProof.Rack.decide"]], input: "GET / HTTP/1.1\\r\\nAccept: */*\\r\\n\\r\\n", respond: nil),
    "HTTP-HOST-DUPLICATE" => Entry.new(id: "HTTP-HOST-DUPLICATE", lean: [["definition", "RackProof.Rack.decide"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\nHost: example.org\\r\\n\\r\\n", respond: nil),
    "HTTP-CONTENT-LENGTH-INVALID" => Entry.new(id: "HTTP-CONTENT-LENGTH-INVALID", lean: [["definition", "RackProof.Rack.frame"], ["definition", "RackProof.Rack.decimal?"]], input: "POST / HTTP/1.1\\r\\nHost: example.com\\r\\nContent-Length: abc\\r\\n\\r\\n", respond: nil),
    "HTTP-LINE-TERMINATOR" => Entry.new(id: "HTTP-LINE-TERMINATOR", lean: [["definition", "RackProof.HTTP.scan"], ["theorem", "RackProof.HTTP.scan_sound"], ["definition", "RackProof.Rack.lenientScan"], ["definition", "RackProof.Rack.lenientOutcome"]], input: "GET / HTTP/1.1\\nHost: example.com\\n\\n", respond: nil),
    "HTTP-LEADING-EMPTY-LINE" => Entry.new(id: "HTTP-LEADING-EMPTY-LINE", lean: [["definition", "RackProof.Rack.lenientScan"]], input: "\\r\\nGET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-REQUEST-LINE-WHITESPACE" => Entry.new(id: "HTTP-REQUEST-LINE-WHITESPACE", lean: [["definition", "RackProof.Rack.lenientRequestLine"]], input: "GET  /  HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-WHITESPACE-BEFORE-FIELDS" => Entry.new(id: "HTTP-WHITESPACE-BEFORE-FIELDS", lean: [["definition", "RackProof.Rack.lenientFields"]], input: "GET / HTTP/1.1\\r\\n not a field\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-OBS-FOLD" => Entry.new(id: "HTTP-OBS-FOLD", lean: [["definition", "RackProof.Rack.lenientFields"], ["definition", "RackProof.Rack.foldedField"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\nX-Folded: one\\r\\n two\\r\\n\\r\\n", respond: nil),
    "HTTP-FIELD-VALUE-NUL" => Entry.new(id: "HTTP-FIELD-VALUE-NUL", lean: [["definition", "RackProof.Rack.cleanValue"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\nX-Nul: a\\x00b\\r\\n\\r\\n", respond: nil),
    "HTTP-FIELD-VALUE-CONTROL" => Entry.new(id: "HTTP-FIELD-VALUE-CONTROL", lean: [["definition", "RackProof.Rack.cleanValue"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\nX-Ctl: a\\x01b\\r\\n\\r\\n", respond: nil),
    "HTTP-REQUEST-TARGET-INVALID" => Entry.new(id: "HTTP-REQUEST-TARGET-INVALID", lean: [["definition", "RackProof.Rack.classifyTarget"], ["definition", "RackProof.Rack.decide"]], input: "GET /page#fragment HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-TARGET-ABSOLUTE-FORM" => Entry.new(id: "HTTP-TARGET-ABSOLUTE-FORM", lean: [["definition", "RackProof.Rack.classifyTarget"], ["definition", "RackProof.Rack.targetParts"]], input: "GET http://example.org/a?b HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-VERSION-MAJOR" => Entry.new(id: "HTTP-VERSION-MAJOR", lean: [["definition", "RackProof.Rack.decide"]], input: "GET / HTTP/2.0\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-VERSION-MINOR" => Entry.new(id: "HTTP-VERSION-MINOR", lean: [["definition", "RackProof.Rack.decide"]], input: "GET / HTTP/1.2\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-EXPECT-UNKNOWN" => Entry.new(id: "HTTP-EXPECT-UNKNOWN", lean: [["definition", "RackProof.Rack.decide"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\nExpect: something-else\\r\\n\\r\\n", respond: nil),
    "HTTP-CONTENT-LENGTH-REPEATED" => Entry.new(id: "HTTP-CONTENT-LENGTH-REPEATED", lean: [["definition", "RackProof.Rack.frame"]], input: "POST / HTTP/1.1\\r\\nHost: example.com\\r\\nContent-Length: 5, 5\\r\\n\\r\\nhello", respond: nil),
    "HTTP-TRANSFER-ENCODING-AND-CONTENT-LENGTH" => Entry.new(id: "HTTP-TRANSFER-ENCODING-AND-CONTENT-LENGTH", lean: [["definition", "RackProof.Rack.frame"]], input: "POST / HTTP/1.1\\r\\nHost: example.com\\r\\nContent-Length: 3\\r\\nTransfer-Encoding: chunked\\r\\n\\r\\n5\\r\\nhello\\r\\n0\\r\\n\\r\\n", respond: nil),
    "HTTP-TRANSFER-ENCODING-IN-1.0" => Entry.new(id: "HTTP-TRANSFER-ENCODING-IN-1.0", lean: [["definition", "RackProof.Rack.frame"]], input: "POST / HTTP/1.0\\r\\nTransfer-Encoding: chunked\\r\\n\\r\\n1\\r\\nx\\r\\n0\\r\\n\\r\\n", respond: nil),
    "HTTP-TRANSFER-ENCODING-NOT-CHUNKED" => Entry.new(id: "HTTP-TRANSFER-ENCODING-NOT-CHUNKED", lean: [["definition", "RackProof.Rack.frame"]], input: "POST / HTTP/1.1\\r\\nHost: example.com\\r\\nTransfer-Encoding: gzip\\r\\n\\r\\n", respond: nil),
    "HTTP-TRANSFER-CODING-UNKNOWN" => Entry.new(id: "HTTP-TRANSFER-CODING-UNKNOWN", lean: [["definition", "RackProof.Rack.frame"]], input: "POST / HTTP/1.1\\r\\nHost: example.com\\r\\nTransfer-Encoding: gzip, chunked\\r\\n\\r\\n0\\r\\n\\r\\n", respond: nil),
    "HTTP-BODY-INCOMPLETE" => Entry.new(id: "HTTP-BODY-INCOMPLETE", lean: [["definition", "RackProof.Rack.frame"]], input: "POST / HTTP/1.1\\r\\nHost: example.com\\r\\nContent-Length: 10\\r\\n\\r\\nhello", respond: nil),
    "HTTP-CHUNKED-MALFORMED" => Entry.new(id: "HTTP-CHUNKED-MALFORMED", lean: [["definition", "RackProof.HTTP.decodeChunked"], ["definition", "RackProof.HTTP.chunkSizeLine"], ["definition", "RackProof.HTTP.chunkExt"]], input: "POST / HTTP/1.1\\r\\nHost: example.com\\r\\nTransfer-Encoding: chunked\\r\\n\\r\\n5 \\r\\nhello\\r\\n0\\r\\n\\r\\n", respond: nil),
    "HTTP-CHUNK-SIZE-OVERFLOW" => Entry.new(id: "HTTP-CHUNK-SIZE-OVERFLOW", lean: [["definition", "RackProof.HTTP.decodeChunked"]], input: "POST / HTTP/1.1\\r\\nHost: example.com\\r\\nTransfer-Encoding: chunked\\r\\n\\r\\n100000005\\r\\nhello\\r\\n0\\r\\n\\r\\n", respond: nil),
    "HTTP-CHUNK-EXT-IGNORED" => Entry.new(id: "HTTP-CHUNK-EXT-IGNORED", lean: [["definition", "RackProof.HTTP.chunkExt"], ["definition", "RackProof.Rack.frame"]], input: "POST / HTTP/1.1\\r\\nHost: example.com\\r\\nTransfer-Encoding: chunked\\r\\n\\r\\n5 ; name = value\\r\\nhello\\r\\n0\\r\\n\\r\\n", respond: nil),
    "HTTP-TRAILER-NOT-MERGED" => Entry.new(id: "HTTP-TRAILER-NOT-MERGED", lean: [["definition", "RackProof.HTTP.trailerSection"], ["definition", "RackProof.Rack.expectations"]], input: "POST / HTTP/1.1\\r\\nHost: example.com\\r\\nTransfer-Encoding: chunked\\r\\n\\r\\n5\\r\\nhello\\r\\n0\\r\\nX-Trailer: t\\r\\nHost: evil.example\\r\\n\\r\\n", respond: nil),
    "HTTP-CONTENT-LENGTH-OVERFLOW" => Entry.new(id: "HTTP-CONTENT-LENGTH-OVERFLOW", lean: [["definition", "RackProof.Rack.frame"], ["definition", "RackProof.Rack.decimal?"]], input: "POST / HTTP/1.1\\r\\nHost: example.com\\r\\nContent-Length: 18446744073709551621\\r\\n\\r\\nhello", respond: nil),
    "HTTP-HOST-INVALID" => Entry.new(id: "HTTP-HOST-INVALID", lean: [["definition", "RackProof.Rack.isHostValue"], ["definition", "RackProof.Rack.decide"]], input: "GET / HTTP/1.1\\r\\nHost: user@example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-CONNECTION-CLOSE" => Entry.new(id: "HTTP-CONNECTION-CLOSE", lean: [["definition", "RackProof.Rack.decide"], ["definition", "RackProof.Rack.judgeConnection"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\nConnection: close\\r\\n\\r\\nGET /after HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-CONNECTION-CLOSE-ANNOUNCED" => Entry.new(id: "HTTP-CONNECTION-CLOSE-ANNOUNCED", lean: [["definition", "RackProof.Rack.responseFor"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\nConnection: close\\r\\n\\r\\n", respond: nil),
    "HTTP-1.0-CLOSE" => Entry.new(id: "HTTP-1.0-CLOSE", lean: [["definition", "RackProof.Rack.decide"], ["definition", "RackProof.Rack.judgeConnection"]], input: "GET / HTTP/1.0\\r\\n\\r\\nGET /second HTTP/1.0\\r\\n\\r\\n", respond: nil),
    "HTTP-TRANSFER-ENCODING-CLOSE" => Entry.new(id: "HTTP-TRANSFER-ENCODING-CLOSE", lean: [["definition", "RackProof.Rack.frame"], ["definition", "RackProof.Rack.decide"]], input: "POST / HTTP/1.1\\r\\nHost: example.com\\r\\nContent-Length: 0\\r\\nTransfer-Encoding: chunked\\r\\n\\r\\n0\\r\\n\\r\\nGET /smuggled HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-FRAMING-ERROR-CLOSE" => Entry.new(id: "HTTP-FRAMING-ERROR-CLOSE", lean: [["definition", "RackProof.Rack.frame"]], input: "POST / HTTP/1.1\\r\\nHost: example.com\\r\\nContent-Length: 0\\r\\nContent-Length: 5\\r\\n\\r\\nhello", respond: nil),
    "HTTP-PIPELINE-ORDER" => Entry.new(id: "HTTP-PIPELINE-ORDER", lean: [["definition", "RackProof.Rack.inOrder"], ["definition", "RackProof.Rack.judgeConnection"]], input: "GET /one HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\nGET /two HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-READ-BODY-OR-CLOSE" => Entry.new(id: "HTTP-READ-BODY-OR-CLOSE", lean: [["definition", "RackProof.Rack.judgeConnectionFuel"], ["definition", "RackProof.Rack.relabel"]], input: "POST / HTTP/1.1\\r\\nHost: example.com\\r\\nContent-Length: 5\\r\\n\\r\\nhelloGET /next HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: "The application does not read the request body."),
    "HTTP-HEAD-NO-CONTENT" => Entry.new(id: "HTTP-HEAD-NO-CONTENT", lean: [["definition", "RackProof.Rack.responseFor"]], input: "HEAD / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-HEAD-CONTENT-LENGTH" => Entry.new(id: "HTTP-HEAD-CONTENT-LENGTH", lean: [["definition", "RackProof.Rack.responseFor"]], input: "HEAD / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-NO-CONTENT-STATUS" => Entry.new(id: "HTTP-NO-CONTENT-STATUS", lean: [["definition", "RackProof.Rack.responseFor"], ["definition", "RackProof.Rack.isNoContentStatus"]], input: "DELETE / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: "The application answers with status 204 and no content."),
    "HTTP-NO-1XX-TO-1.0" => Entry.new(id: "HTTP-NO-1XX-TO-1.0", lean: [["definition", "RackProof.Rack.responseFor"], ["definition", "RackProof.Rack.judgeWritten"]], input: "POST / HTTP/1.0\\r\\nExpect: 100-continue\\r\\nContent-Length: 2\\r\\n\\r\\nok", respond: nil),
    "HTTP-NO-CHUNKED-TO-1.0" => Entry.new(id: "HTTP-NO-CHUNKED-TO-1.0", lean: [["definition", "RackProof.Rack.responseFor"]], input: "GET / HTTP/1.0\\r\\n\\r\\n", respond: nil),
    "HTTP-RESPONSE-VERSION" => Entry.new(id: "HTTP-RESPONSE-VERSION", lean: [["definition", "RackProof.Rack.responseFor"]], input: "GET / HTTP/1.0\\r\\n\\r\\n", respond: nil),
    "HTTP-FIELDS-TOO-LARGE" => Entry.new(id: "HTTP-FIELDS-TOO-LARGE", lean: [["definition", "RackProof.Rack.sizeRefusals"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\nX-Long: vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv\\r\\n\\r\\n", respond: nil),
    "HTTP-TARGET-TOO-LONG" => Entry.new(id: "HTTP-TARGET-TOO-LONG", lean: [["definition", "RackProof.Rack.sizeRefusals"]], input: "GET /aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-MALFORMED-CLOSE" => Entry.new(id: "HTTP-MALFORMED-CLOSE", lean: [["definition", "RackProof.Rack.lenientOutcome"]], input: "GET / HTTP/1.1\\nHost: example.com\\n\\n", respond: nil),
    "HTTP-METHOD-NOT-IMPLEMENTED" => Entry.new(id: "HTTP-METHOD-NOT-IMPLEMENTED", lean: [["definition", "RackProof.Rack.decide"]], input: "BREW / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-LENGTH-REQUIRED" => Entry.new(id: "HTTP-LENGTH-REQUIRED", lean: [["definition", "RackProof.Rack.frame"]], input: "POST / HTTP/1.1\\r\\nHost: example.com\\r\\nTransfer-Encoding: chunked\\r\\n\\r\\n0\\r\\n\\r\\n", respond: nil),
    "HTTP-CONNECT-RESPONSE" => Entry.new(id: "HTTP-CONNECT-RESPONSE", lean: [["definition", "RackProof.Rack.responseFor"], ["definition", "RackProof.Rack.respond"]], input: "CONNECT example.com:443 HTTP/1.1\\r\\nHost: example.com:443\\r\\n\\r\\n", respond: nil),
    "HTTP-CONNECT-PORT" => Entry.new(id: "HTTP-CONNECT-PORT", lean: [["definition", "RackProof.Rack.decide"]], input: "CONNECT example.com: HTTP/1.1\\r\\nHost: example.com:\\r\\n\\r\\n", respond: nil),
    "HTTP-URI-EMPTY-HOST" => Entry.new(id: "HTTP-URI-EMPTY-HOST", lean: [["definition", "RackProof.Rack.hasEmptyHost"], ["definition", "RackProof.Rack.decide"]], input: "GET http://:80/x HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-TARGET-USERINFO" => Entry.new(id: "HTTP-TARGET-USERINFO", lean: [["definition", "RackProof.Rack.hasUserinfo"], ["definition", "RackProof.Rack.decide"]], input: "GET http://user:pass@example.com/x HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-LIST-EMPTY-ELEMENTS" => Entry.new(id: "HTTP-LIST-EMPTY-ELEMENTS", lean: [["definition", "RackProof.Rack.decide"], ["definition", "RackProof.Rack.frame"]], input: "POST / HTTP/1.1\\r\\nHost: example.com\\r\\nTransfer-Encoding: , chunked\\r\\n\\r\\n5\\r\\nhello\\r\\n0\\r\\n\\r\\n", respond: nil),
    "HTTP-CHUNKED-PARAMETERS" => Entry.new(id: "HTTP-CHUNKED-PARAMETERS", lean: [["definition", "RackProof.Rack.frame"], ["definition", "RackProof.Rack.decide"]], input: "POST / HTTP/1.1\\r\\nHost: example.com\\r\\nTransfer-Encoding: chunked;foo=bar\\r\\n\\r\\n5\\r\\nhello\\r\\n0\\r\\n\\r\\n", respond: nil),
    "HTTP-CONNECT-REJECT-CLOSE" => Entry.new(id: "HTTP-CONNECT-REJECT-CLOSE", lean: [["definition", "RackProof.Rack.decide"], ["definition", "RackProof.Rack.respond"]], input: "CONNECT example.com: HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-CONNECTION-NO-CARRYOVER" => Entry.new(id: "HTTP-CONNECTION-NO-CARRYOVER", lean: [["definition", "RackProof.Rack.noCarryover"], ["definition", "RackProof.Rack.judgeConnectionFuel"]], input: "GET /one HTTP/1.1\\r\\nHost: example.com\\r\\nX-First: one\\r\\n\\r\\nGET /two HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-REQUEST-LINE-8000" => Entry.new(id: "HTTP-REQUEST-LINE-8000", lean: [["definition", "RackProof.Rack.decide"]], input: "GET /aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-CONTENT-TOO-LARGE" => Entry.new(id: "HTTP-CONTENT-TOO-LARGE", lean: [["definition", "RackProof.Rack.frame"]], input: "POST / HTTP/1.1\\r\\nHost: example.com\\r\\nContent-Length: 5\\r\\n\\r\\nhello", respond: nil),
    "HTTP-1.0-REQUEST-LINE-TOLERANT" => Entry.new(id: "HTTP-1.0-REQUEST-LINE-TOLERANT", lean: [["definition", "RackProof.Rack.lenientOutcome"]], input: "GET  /path HTTP/1.0\\r\\n\\r\\n", respond: nil),
    "HTTP-FIELD-WHITESPACE-NORMALIZED" => Entry.new(id: "HTTP-FIELD-WHITESPACE-NORMALIZED", lean: [["definition", "RackProof.Rack.normalizedPattern"], ["definition", "RackProof.Rack.expectations"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\nAccept: text/html,  application/json\\r\\n\\r\\n", respond: nil),
    "HTTP-UPGRADE-IGNORED-IN-1.0" => Entry.new(id: "HTTP-UPGRADE-IGNORED-IN-1.0", lean: [["definition", "RackProof.Rack.environmentFacts"]], input: "GET /chat HTTP/1.0\\r\\nConnection: upgrade\\r\\nUpgrade: websocket\\r\\n\\r\\n", respond: nil),
    "HTTP-RESPONSE-SYNTAX" => Entry.new(id: "HTTP-RESPONSE-SYNTAX", lean: [["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-RESPONSE-VERSION-CONFORMANT" => Entry.new(id: "HTTP-RESPONSE-VERSION-CONFORMANT", lean: [["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-DATE-ORIGIN" => Entry.new(id: "HTTP-DATE-ORIGIN", lean: [["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-RESPONSE-DATE-FORMAT" => Entry.new(id: "HTTP-RESPONSE-DATE-FORMAT", lean: [["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-DATE-ACCURATE" => Entry.new(id: "HTTP-DATE-ACCURATE", lean: [["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-RESPONSE-FIELD-NOT-REPEATED" => Entry.new(id: "HTTP-RESPONSE-FIELD-NOT-REPEATED", lean: [["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-RESPONSE-NO-CONTENT-LENGTH-WITH-TE" => Entry.new(id: "HTTP-RESPONSE-NO-CONTENT-LENGTH-WITH-TE", lean: [["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-RESPONSE-CHUNKED-ONCE" => Entry.new(id: "HTTP-RESPONSE-CHUNKED-ONCE", lean: [["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-RESPONSE-TRANSFER-CODING-FINAL" => Entry.new(id: "HTTP-RESPONSE-TRANSFER-CODING-FINAL", lean: [["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-RESPONSE-LENGTH-DELIMITED" => Entry.new(id: "HTTP-RESPONSE-LENGTH-DELIMITED", lean: [["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-RESPONSE-CONTENT-LENGTH-KNOWN" => Entry.new(id: "HTTP-RESPONSE-CONTENT-LENGTH-KNOWN", lean: [["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-ERROR-RESPONSE-EXPLANATION" => Entry.new(id: "HTTP-ERROR-RESPONSE-EXPLANATION", lean: [["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-RESPONSE-CONTENT-TYPE" => Entry.new(id: "HTTP-RESPONSE-CONTENT-TYPE", lean: [["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-1.0-RESPONSE-EMPTY-CONTENT-LENGTH" => Entry.new(id: "HTTP-1.0-RESPONSE-EMPTY-CONTENT-LENGTH", lean: [["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-RESPONSE-LIST-NO-EMPTY-ELEMENT" => Entry.new(id: "HTTP-RESPONSE-LIST-NO-EMPTY-ELEMENT", lean: [["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-RESPONSE-COMMON-FORM" => Entry.new(id: "HTTP-RESPONSE-COMMON-FORM", lean: [["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-RESPONSE-HOP-FIELD-LISTED" => Entry.new(id: "HTTP-RESPONSE-HOP-FIELD-LISTED", lean: [["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-RESPONSE-CONNECTION-OPTION-HOP-ONLY" => Entry.new(id: "HTTP-RESPONSE-CONNECTION-OPTION-HOP-ONLY", lean: [["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-RESPONSE-405-ALLOW" => Entry.new(id: "HTTP-RESPONSE-405-ALLOW", lean: [["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-RESPONSE-401-CHALLENGE" => Entry.new(id: "HTTP-RESPONSE-401-CHALLENGE", lean: [["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-UPGRADE-426" => Entry.new(id: "HTTP-UPGRADE-426", lean: [["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-RESPONSE-511-NOT-GENERATED" => Entry.new(id: "HTTP-RESPONSE-511-NOT-GENERATED", lean: [["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-RESPONSE-431-FIELD-NAMED" => Entry.new(id: "HTTP-RESPONSE-431-FIELD-NAMED", lean: [["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-RESPONSE-ROLE-ELEMENTS" => Entry.new(id: "HTTP-RESPONSE-ROLE-ELEMENTS", lean: [["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-UPGRADE-101-HEADER" => Entry.new(id: "HTTP-UPGRADE-101-HEADER", lean: [["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-UPGRADE-ONLY-OFFERED" => Entry.new(id: "HTTP-UPGRADE-ONLY-OFFERED", lean: [["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-UPGRADE-EXPECT-CONTINUE" => Entry.new(id: "HTTP-UPGRADE-EXPECT-CONTINUE", lean: [["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-WEBSOCKET-EXTENSIONS-REQUESTED" => Entry.new(id: "HTTP-WEBSOCKET-EXTENSIONS-REQUESTED", lean: [["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-RESPONSE-TRAILER-FIELDS" => Entry.new(id: "HTTP-RESPONSE-TRAILER-FIELDS", lean: [["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-RESPONSE-TRAILER-DECLARED" => Entry.new(id: "HTTP-RESPONSE-TRAILER-DECLARED", lean: [["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-RESPONSE-304-NO-ADDED-METADATA" => Entry.new(id: "HTTP-RESPONSE-304-NO-ADDED-METADATA", lean: [["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-RESPONSE-CONTENT-LENGTH-304" => Entry.new(id: "HTTP-RESPONSE-CONTENT-LENGTH-304", lean: [["definition", "RackProof.Rack.responseFor"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\nGET / HTTP/1.1\\r\\nHost: example.com\\r\\nIf-None-Match: *\\r\\n\\r\\n", respond: "The application answers with status 200 and then with status 304."),
    "HTTP-RESPONSE-304-FIELDS" => Entry.new(id: "HTTP-RESPONSE-304-FIELDS", lean: [["definition", "RackProof.Rack.responseFor"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: "The application answers with status 304 and no content."),
    "HTTP-HEAD-SAME-FIELDS" => Entry.new(id: "HTTP-HEAD-SAME-FIELDS", lean: [["definition", "RackProof.Rack.sameFields"], ["definition", "RackProof.Rack.judgeConnectionFuel"]], input: "GET /page HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\nHEAD /page HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-PERSISTENT-CONNECTIONS" => Entry.new(id: "HTTP-PERSISTENT-CONNECTIONS", lean: [["definition", "RackProof.Rack.afterRules"], ["definition", "RackProof.Rack.judgeConnectionFuel"]], input: "GET /one HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\nGET /two HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-CLOSE-ANNOUNCED" => Entry.new(id: "HTTP-CLOSE-ANNOUNCED", lean: [["definition", "RackProof.Rack.afterRules"]], input: "GET /one HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\nGET /two HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-CLOSE-AFTER-CLOSE-SENT" => Entry.new(id: "HTTP-CLOSE-AFTER-CLOSE-SENT", lean: [["definition", "RackProof.Rack.afterRules"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-CLIENT-CLOSE-HONORED" => Entry.new(id: "HTTP-CLIENT-CLOSE-HONORED", lean: [["definition", "RackProof.Rack.clientCloseRule"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-LINGERING-CLOSE" => Entry.new(id: "HTTP-LINGERING-CLOSE", lean: [["definition", "RackProof.Rack.resetRule"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-EXPECT-CONTINUE" => Entry.new(id: "HTTP-EXPECT-CONTINUE", lean: [["definition", "RackProof.Rack.respond"]], input: "POST /upload HTTP/1.1\\r\\nHost: example.com\\r\\nContent-Length: 5\\r\\nExpect: 100-continue\\r\\n\\r\\nhello", respond: nil),
    "HTTP-EMPTY-AUTHORITY" => Entry.new(id: "HTTP-EMPTY-AUTHORITY", lean: [["definition", "RackProof.Rack.decide"]], input: "GET / HTTP/1.1\\r\\nHost: \\r\\n\\r\\n", respond: nil),
    "HTTP-URI-NORMALIZATION" => Entry.new(id: "HTTP-URI-NORMALIZATION", lean: [["definition", "RackProof.Rack.pathVariants"], ["definition", "RackProof.Rack.queryVariants"], ["definition", "RackProof.Rack.removeDotSegments"]], input: "GET /a/./%7euser HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-SET-COOKIE-NOT-FOLDED" => Entry.new(id: "HTTP-SET-COOKIE-NOT-FOLDED", lean: [["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-WEBSOCKET-SUBPROTOCOL-NOT-ADDED" => Entry.new(id: "HTTP-WEBSOCKET-SUBPROTOCOL-NOT-ADDED", lean: [["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-PRECONDITION-FIELDS-DELIVERED" => Entry.new(id: "HTTP-PRECONDITION-FIELDS-DELIVERED", lean: [["definition", "RackProof.Rack.preconditionFields"], ["definition", "RackProof.Rack.expectations"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\nIf-None-Match: *\\r\\n\\r\\n", respond: nil),
    "HTTP-RESPONSE-TE-NEGOTIATED" => Entry.new(id: "HTTP-RESPONSE-TE-NEGOTIATED", lean: [["definition", "RackProof.Rack.teAccepts"], ["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\nConnection: TE\\r\\nTE: trailers\\r\\n\\r\\n", respond: nil),
    "HTTP-RESPONSE-206-CONTENT-RANGE" => Entry.new(id: "HTTP-RESPONSE-206-CONTENT-RANGE", lean: [["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\nRange: bytes=0-4\\r\\n\\r\\n", respond: nil),
    "HTTP-RESPONSE-206-FIELDS" => Entry.new(id: "HTTP-RESPONSE-206-FIELDS", lean: [["definition", "RackProof.Rack.partialContent"], ["definition", "RackProof.Rack.responseFor"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\nGET / HTTP/1.1\\r\\nHost: example.com\\r\\nRange: bytes=0-1\\r\\n\\r\\n", respond: "The application answers with status 200 and then with status 206."),
    "HTTP-RESPONSE-416-CONTENT-RANGE" => Entry.new(id: "HTTP-RESPONSE-416-CONTENT-RANGE", lean: [["definition", "RackProof.Rack.isUnsatisfiedByteRange"], ["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\nRange: bytes=500-999\\r\\n\\r\\n", respond: nil),
    "HTTP-RESPONSE-301-LOCATION" => Entry.new(id: "HTTP-RESPONSE-301-LOCATION", lean: [["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-TRACE-LOOPBACK" => Entry.new(id: "HTTP-TRACE-LOOPBACK", lean: [["definition", "RackProof.Rack.decide"], ["definition", "RackProof.Rack.judgeWritten"]], input: "TRACE / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "HTTP-RESPONSE-408-CLOSE" => Entry.new(id: "HTTP-RESPONSE-408-CLOSE", lean: [["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "RACK-ENV-REQUEST-METHOD" => Entry.new(id: "RACK-ENV-REQUEST-METHOD", lean: [["definition", "RackProof.Rack.expectations"], ["theorem", "RackProof.HTTP.parseRequestLine_some"]], input: "GET /hello?name=world HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "RACK-ENV-SCRIPT-NAME" => Entry.new(id: "RACK-ENV-SCRIPT-NAME", lean: [["definition", "RackProof.Rack.expectations"]], input: "GET /hello?name=world HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "RACK-ENV-PATH-INFO" => Entry.new(id: "RACK-ENV-PATH-INFO", lean: [["definition", "RackProof.Rack.originParts"], ["definition", "RackProof.Rack.expectations"]], input: "GET /a%2Fb?c HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "RACK-ENV-QUERY-STRING" => Entry.new(id: "RACK-ENV-QUERY-STRING", lean: [["definition", "RackProof.Rack.originParts"], ["definition", "RackProof.Rack.expectations"]], input: "GET /search?q=a?b HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "RACK-ENV-SERVER-PROTOCOL" => Entry.new(id: "RACK-ENV-SERVER-PROTOCOL", lean: [["definition", "RackProof.Rack.expectations"]], input: "GET / HTTP/1.0\\r\\n\\r\\n", respond: nil),
    "RACK-ENV-HTTP-FIELDS" => Entry.new(id: "RACK-ENV-HTTP-FIELDS", lean: [["definition", "RackProof.Rack.expectations"], ["definition", "RackProof.Rack.combined"], ["definition", "RackProof.Rack.combinedFor"], ["definition", "RackProof.Rack.envKey"], ["theorem", "RackProof.HTTP.parseFieldLine_complete"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\nAccept:  text/html \\r\\naccept: */*\\r\\n\\r\\n", respond: nil),
    "RACK-ENV-CONTENT-FIELDS" => Entry.new(id: "RACK-ENV-CONTENT-FIELDS", lean: [["definition", "RackProof.Rack.envKey"], ["definition", "RackProof.Rack.expectations"]], input: "POST / HTTP/1.1\\r\\nHost: example.com\\r\\nContent-Type: text/plain\\r\\nContent-Length: 2\\r\\n\\r\\nok", respond: nil),
    "RACK-ENV-NO-HTTP-CONTENT" => Entry.new(id: "RACK-ENV-NO-HTTP-CONTENT", lean: [["definition", "RackProof.Rack.expectations"]], input: "POST / HTTP/1.1\\r\\nHost: example.com\\r\\nContent-Type: text/plain\\r\\n\\r\\n", respond: nil),
    "RACK-ENV-HTTP-CORRESPONDENCE" => Entry.new(id: "RACK-ENV-HTTP-CORRESPONDENCE", lean: [["definition", "RackProof.Rack.expectations"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\nX-Present: 1\\r\\n\\r\\n", respond: nil),
    "RACK-APP-INVOKED-ONCE" => Entry.new(id: "RACK-APP-INVOKED-ONCE", lean: [["definition", "RackProof.Rack.judge"], ["theorem", "RackProof.Rack.judge_accept_sound"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "RACK-RESPONSE-DELIVERED" => Entry.new(id: "RACK-RESPONSE-DELIVERED", lean: [["definition", "RackProof.Rack.judge"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "RACK-METHOD-FAITHFUL" => Entry.new(id: "RACK-METHOD-FAITHFUL", lean: [["definition", "RackProof.Rack.decide"], ["definition", "RackProof.Rack.supportedMethods"]], input: "get / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "RACK-OPTIONS-ASTERISK" => Entry.new(id: "RACK-OPTIONS-ASTERISK", lean: [["definition", "RackProof.Rack.decide"]], input: "OPTIONS * HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "RACK-FIELD-REPEATED-SINGLETON" => Entry.new(id: "RACK-FIELD-REPEATED-SINGLETON", lean: [["definition", "RackProof.Rack.decide"], ["definition", "RackProof.Rack.singletonFields"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\nUser-Agent: a\\r\\nUser-Agent: b\\r\\n\\r\\n", respond: nil),
    "RACK-INPUT-BODY" => Entry.new(id: "RACK-INPUT-BODY", lean: [["definition", "RackProof.Rack.frame"], ["definition", "RackProof.HTTP.decodeChunked"]], input: "POST / HTTP/1.1\\r\\nHost: example.com\\r\\nTransfer-Encoding: chunked\\r\\n\\r\\n5\\r\\nhello\\r\\n0\\r\\n\\r\\n", respond: nil),
    "RACK-ENV-HASH" => Entry.new(id: "RACK-ENV-HASH", lean: [["definition", "RackProof.Rack.environmentFacts"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "RACK-URL-SCHEME" => Entry.new(id: "RACK-URL-SCHEME", lean: [["definition", "RackProof.Rack.expectations"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "RACK-URL-SCHEME-LAST-HOP" => Entry.new(id: "RACK-URL-SCHEME-LAST-HOP", lean: [["definition", "RackProof.Rack.expectations"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "RACK-SERVER-NAME" => Entry.new(id: "RACK-SERVER-NAME", lean: [["definition", "RackProof.Rack.hostRegex"], ["definition", "RackProof.Rack.expectations"]], input: "GET / HTTP/1.1\\r\\nHost: [::1]:8080\\r\\n\\r\\n", respond: nil),
    "RACK-SERVER-PORT" => Entry.new(id: "RACK-SERVER-PORT", lean: [["definition", "RackProof.Rack.expectations"]], input: "GET / HTTP/1.1\\r\\nHost: example.com:\\r\\n\\r\\n", respond: nil),
    "RACK-CGI-BINARY" => Entry.new(id: "RACK-CGI-BINARY", lean: [["definition", "RackProof.Rack.environmentFacts"]], input: "GET /caf%C3%A9 HTTP/1.1\\r\\nHost: example.com\\r\\nX-Name: caf\\xc3\\xa9\\r\\n\\r\\n", respond: nil),
    "RACK-INPUT-INTERFACE" => Entry.new(id: "RACK-INPUT-INTERFACE", lean: [["definition", "RackProof.Rack.environmentFacts"]], input: "POST / HTTP/1.1\\r\\nHost: example.com\\r\\nContent-Length: 5\\r\\n\\r\\nhello", respond: nil),
    "RACK-INPUT-EOF" => Entry.new(id: "RACK-INPUT-EOF", lean: [["definition", "RackProof.Rack.environmentFacts"]], input: "POST / HTTP/1.1\\r\\nHost: example.com\\r\\nContent-Length: 5\\r\\n\\r\\nhello", respond: nil),
    "RACK-ERRORS-INTERFACE" => Entry.new(id: "RACK-ERRORS-INTERFACE", lean: [["definition", "RackProof.Rack.environmentFacts"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "RACK-PROTOCOL" => Entry.new(id: "RACK-PROTOCOL", lean: [["definition", "RackProof.Rack.environmentFacts"]], input: "GET /chat HTTP/1.1\\r\\nHost: example.com\\r\\nConnection: upgrade\\r\\nUpgrade: websocket\\r\\n\\r\\n", respond: nil),
    "RACK-CALLABLES" => Entry.new(id: "RACK-CALLABLES", lean: [["definition", "RackProof.Rack.environmentFacts"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "RACK-PATH-INFO-FORM" => Entry.new(id: "RACK-PATH-INFO-FORM", lean: [["definition", "RackProof.Rack.decide"], ["definition", "RackProof.Rack.decideCorrecting"]], input: "GET * HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "RACK-PATH-INFO-RESTRICTED" => Entry.new(id: "RACK-PATH-INFO-RESTRICTED", lean: [["definition", "RackProof.Rack.objectionablePath"], ["definition", "RackProof.Rack.decide"]], input: "GET /a/../b HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "RACK-ENV-CONTENT-LENGTH-PRESENCE" => Entry.new(id: "RACK-ENV-CONTENT-LENGTH-PRESENCE", lean: [["definition", "RackProof.Rack.frame"], ["definition", "RackProof.Rack.expectations"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "RACK-ENV-CGI-STRING-VALUES" => Entry.new(id: "RACK-ENV-CGI-STRING-VALUES", lean: [["definition", "RackProof.Rack.environmentFacts"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "RACK-ENV-OWN-KEYS-DOTTED" => Entry.new(id: "RACK-ENV-OWN-KEYS-DOTTED", lean: [["definition", "RackProof.Rack.cgiVariables"], ["definition", "RackProof.Rack.environmentFacts"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "RACK-ENV-LOGGER" => Entry.new(id: "RACK-ENV-LOGGER", lean: [["definition", "RackProof.Rack.environmentFacts"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "RACK-RESPONSE-RACK-HEADERS-HIDDEN" => Entry.new(id: "RACK-RESPONSE-RACK-HEADERS-HIDDEN", lean: [["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "RACK-RESPONSE-CONTENT-TYPE-NOT-ADDED" => Entry.new(id: "RACK-RESPONSE-CONTENT-TYPE-NOT-ADDED", lean: [["definition", "RackProof.Rack.judgeWritten"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "RACK-BODY-CLOSED" => Entry.new(id: "RACK-BODY-CLOSED", lean: [["definition", "RackProof.Rack.bodyFacts"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: "The application returns a \"enumerable\" body."),
    "RACK-BODY-EACH-ONCE" => Entry.new(id: "RACK-BODY-EACH-ONCE", lean: [["definition", "RackProof.Rack.bodyFacts"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: "The application returns a \"enumerable\" body."),
    "RACK-BODY-EACH-PREFERRED" => Entry.new(id: "RACK-BODY-EACH-PREFERRED", lean: [["definition", "RackProof.Rack.bodyFacts"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: "The application returns a \"each_and_call\" body."),
    "RACK-BODY-NOT-CONSUMED-AFTER-CLOSE" => Entry.new(id: "RACK-BODY-NOT-CONSUMED-AFTER-CLOSE", lean: [["definition", "RackProof.Rack.bodyFacts"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: "The application returns a \"enumerable\" body."),
    "RACK-STREAMING-BODY-CALL" => Entry.new(id: "RACK-STREAMING-BODY-CALL", lean: [["definition", "RackProof.Rack.bodyFacts"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: "The application returns a \"streaming\" body."),
    "RACK-STREAMING-BODY-STREAM" => Entry.new(id: "RACK-STREAMING-BODY-STREAM", lean: [["definition", "RackProof.Rack.bodyFacts"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: "The application returns a \"streaming\" body."),
    "RACK-STREAMING-BODY-WRITE" => Entry.new(id: "RACK-STREAMING-BODY-WRITE", lean: [["definition", "RackProof.Rack.respond"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: "The application returns a \"streaming\" body."),
    "RACK-FULL-HIJACK" => Entry.new(id: "RACK-FULL-HIJACK", lean: [["definition", "RackProof.Rack.respond"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: "The application returns a \"hijack_full\" body."),
    "RACK-PARTIAL-HIJACK" => Entry.new(id: "RACK-PARTIAL-HIJACK", lean: [["definition", "RackProof.Rack.respond"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: "The application returns a \"hijack_partial\" body."),
    "RACK-RESPONSE-FINISHED" => Entry.new(id: "RACK-RESPONSE-FINISHED", lean: [["definition", "RackProof.Rack.bodyFacts"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: "The application appends a callable to rack.response_finished."),
    "RACK-RESPONSE-FINISHED-ORDER" => Entry.new(id: "RACK-RESPONSE-FINISHED-ORDER", lean: [["definition", "RackProof.Rack.bodyFacts"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: "The application appends a callable to rack.response_finished."),
    "RACK-RESPONSE-FINISHED-ERROR" => Entry.new(id: "RACK-RESPONSE-FINISHED-ERROR", lean: [["definition", "RackProof.Rack.bodyFacts"], ["definition", "RackProof.Rack.respond"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: "The application raises an error after appending to rack.response_finished."),
    "RACK-EARLY-HINTS-PAYLOAD" => Entry.new(id: "RACK-EARLY-HINTS-PAYLOAD", lean: [["definition", "RackProof.Rack.responseFor"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: "The application sends early hints."),
    "RACK-INPUT-READ" => Entry.new(id: "RACK-INPUT-READ", lean: [["definition", "RackProof.Rack.inputFacts"]], input: "POST / HTTP/1.1\\r\\nHost: example.com\\r\\nContent-Length: 12\\r\\n\\r\\nhello world!", respond: "The application reads rack.input with \"read_length\"."),
    "RACK-INPUT-GETS" => Entry.new(id: "RACK-INPUT-GETS", lean: [["definition", "RackProof.Rack.inputFacts"], ["definition", "RackProof.Rack.lineCount"]], input: "POST / HTTP/1.1\\r\\nHost: example.com\\r\\nContent-Length: 18\\r\\n\\r\\nline1\\nline2\\r\\nline3", respond: "The application reads rack.input with \"gets\"."),
    "RACK-INPUT-EACH" => Entry.new(id: "RACK-INPUT-EACH", lean: [["definition", "RackProof.Rack.inputFacts"]], input: "POST / HTTP/1.1\\r\\nHost: example.com\\r\\nContent-Length: 5\\r\\n\\r\\nhello", respond: "The application reads rack.input with \"each\"."),
    "RACK-INPUT-CLOSE" => Entry.new(id: "RACK-INPUT-CLOSE", lean: [["definition", "RackProof.Rack.inputFacts"]], input: "POST / HTTP/1.1\\r\\nHost: example.com\\r\\nContent-Length: 5\\r\\n\\r\\nhello", respond: "The application reads rack.input with \"close\"."),
    "RACK-ERRORS-WRITABLE" => Entry.new(id: "RACK-ERRORS-WRITABLE", lean: [["definition", "RackProof.Rack.bodyFacts"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: "The application writes to rack.errors."),
    "RACK-BODY-TO-PATH" => Entry.new(id: "RACK-BODY-TO-PATH", lean: [["definition", "RackProof.Rack.bodyFacts"], ["definition", "RackProof.Rack.respond"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: "The application returns a \"to_path\" body."),
    "RACK-RESPONSE-ARRAY-HEADERS" => Entry.new(id: "RACK-RESPONSE-ARRAY-HEADERS", lean: [["definition", "RackProof.Rack.responseFor"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: "The application returns a multi-value header."),
    "RACK-RESPONSE-PROTOCOL-UPGRADE" => Entry.new(id: "RACK-RESPONSE-PROTOCOL-UPGRADE", lean: [["definition", "RackProof.Rack.respond"]], input: "GET /chat HTTP/1.1\\r\\nHost: example.com\\r\\nConnection: upgrade\\r\\nUpgrade: websocket\\r\\n\\r\\n", respond: "The application asks to switch to \"websocket\"."),
    "SEC-REQUEST-LINE-SYNTAX" => Entry.new(id: "SEC-REQUEST-LINE-SYNTAX", lean: [["definition", "RackProof.HTTP.parseRequestLine"], ["theorem", "RackProof.HTTP.parseRequestLine_some"], ["definition", "RackProof.Rack.lenientRequestLine"]], input: "GET /\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "SEC-TARGET-CONTROL-OCTET" => Entry.new(id: "SEC-TARGET-CONTROL-OCTET", lean: [["definition", "RackProof.Rack.decide"], ["definition", "RackProof.Rack.isControl"]], input: "GET /a\\x01b HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "SEC-FIELD-LINE-SYNTAX" => Entry.new(id: "SEC-FIELD-LINE-SYNTAX", lean: [["definition", "RackProof.HTTP.parseFieldLine"], ["theorem", "RackProof.HTTP.parseFieldLine_some"], ["definition", "RackProof.Rack.lenientFields"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\nnot a field line\\r\\n\\r\\n", respond: nil),
    "SEC-INCOMPLETE-HEAD" => Entry.new(id: "SEC-INCOMPLETE-HEAD", lean: [["definition", "RackProof.HTTP.parseHead"], ["theorem", "RackProof.Rack.judge_prefix_incomplete"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\n", respond: nil),
    "SEC-FIELD-NAME-UNDERSCORE" => Entry.new(id: "SEC-FIELD-NAME-UNDERSCORE", lean: [["definition", "RackProof.Rack.decide"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\nX-Auth-User: alice\\r\\nX_Auth_User: mallory\\r\\n\\r\\n", respond: nil),
    "SEC-VERSION-MAJOR" => Entry.new(id: "SEC-VERSION-MAJOR", lean: [["definition", "RackProof.Rack.decide"]], input: "GET / HTTP/2.0\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "SEC-OBS-FOLD" => Entry.new(id: "SEC-OBS-FOLD", lean: [["definition", "RackProof.Rack.lenientOutcome"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\nX-Folded: one\\r\\n two\\r\\n\\r\\n", respond: nil),
    "SEC-FIELD-VALUE-CONTROL" => Entry.new(id: "SEC-FIELD-VALUE-CONTROL", lean: [["definition", "RackProof.Rack.lenientOutcome"], ["definition", "RackProof.Rack.cleanValue"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\nX-Ctl: a\\x01b\\r\\n\\r\\n", respond: nil),
    "SEC-TRANSFER-ENCODING-AND-CONTENT-LENGTH" => Entry.new(id: "SEC-TRANSFER-ENCODING-AND-CONTENT-LENGTH", lean: [["definition", "RackProof.Rack.decide"], ["definition", "RackProof.Rack.frame"]], input: "POST / HTTP/1.1\\r\\nHost: example.com\\r\\nContent-Length: 3\\r\\nTransfer-Encoding: chunked\\r\\n\\r\\n5\\r\\nhello\\r\\n0\\r\\n\\r\\n", respond: nil),
    "SEC-CONTENT-LENGTH-LEADING-ZERO" => Entry.new(id: "SEC-CONTENT-LENGTH-LEADING-ZERO", lean: [["definition", "RackProof.Rack.hasLeadingZero"], ["definition", "RackProof.Rack.decide"]], input: "POST / HTTP/1.1\\r\\nHost: example.com\\r\\nContent-Length: 05\\r\\n\\r\\nhello", respond: nil),
    "SEC-ABSOLUTE-URI-HOST-MISMATCH" => Entry.new(id: "SEC-ABSOLUTE-URI-HOST-MISMATCH", lean: [["definition", "RackProof.Rack.hasAbsoluteHostMismatch"], ["definition", "RackProof.Rack.decide"]], input: "GET http://example.org/a HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "SEC-METHOD-CONTENT" => Entry.new(id: "SEC-METHOD-CONTENT", lean: [["definition", "RackProof.Rack.methodDisallowsContent"], ["definition", "RackProof.Rack.decide"]], input: "GET / HTTP/1.1\\r\\nHost: example.com\\r\\nContent-Length: 5\\r\\n\\r\\nhello", respond: nil),
    "SEC-TRAILER-FORBIDDEN" => Entry.new(id: "SEC-TRAILER-FORBIDDEN", lean: [["definition", "RackProof.Rack.hasForbiddenTrailer"], ["definition", "RackProof.Rack.decide"]], input: "POST / HTTP/1.1\\r\\nHost: example.com\\r\\nTransfer-Encoding: chunked\\r\\n\\r\\n5\\r\\nhello\\r\\n0\\r\\nHost: evil.example\\r\\n\\r\\n", respond: nil),
    "SEC-OVERSIZED-REQUEST" => Entry.new(id: "SEC-OVERSIZED-REQUEST", lean: [["definition", "RackProof.Rack.sizeRefusals"], ["definition", "RackProof.Rack.limitMethod"], ["definition", "RackProof.Rack.decide"]], input: "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA / HTTP/1.1\\r\\nHost: example.com\\r\\n\\r\\n", respond: nil),
    "SEC-SIZE-LIMITS" => Entry.new(id: "SEC-SIZE-LIMITS", lean: [["definition", "RackProof.Rack.sizeRefusals"], ["definition", "RackProof.Rack.limitFieldSection"]], input: "POST / HTTP/1.1\\r\\nHost: example.com\\r\\nTransfer-Encoding: chunked\\r\\n\\r\\n5;ext=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\\r\\nhello\\r\\n0\\r\\n\\r\\n", respond: nil),
  }.freeze
end

steps(-> { {} }) do
  sensor("A server MUST reject, with a response status code of 400 \\(Bad Request\\), any received request message that contains whitespace between a header field name and colon.") do |_state|
    RequirementSteps.verify!("HTTP-FIELD-WS-BEFORE-COLON")
    nil
  end
  sensor("A server MUST respond with a 400 \\(Bad Request\\) status code to any HTTP\\/1.1 request message that lacks a Host header field and to any request message that contains more than one Host header field line or a Host header field with an invalid field value.") do |_state|
    RequirementSteps.verify!("HTTP-HOST-MISSING")
    RequirementSteps.verify!("HTTP-HOST-DUPLICATE")
    RequirementSteps.verify!("HTTP-HOST-INVALID")
    nil
  end
  sensor("If a message is received without Transfer-Encoding and with an invalid Content-Length header field, then the message framing is invalid and the recipient MUST treat it as an unrecoverable error, unless the field value can be successfully parsed as a comma-separated list \\(Section 5.6.1 of [HTTP]\\), all values in the list are valid, and all values in the list are the same \\(in which case, the message is processed with that single value used as the Content-Length field value\\).") do |_state|
    RequirementSteps.verify!("HTTP-CONTENT-LENGTH-INVALID")
    RequirementSteps.verify!("HTTP-CONTENT-LENGTH-REPEATED")
    nil
  end
  sensor("If the unrecoverable error is in a request message, the server MUST respond with a 400 \\(Bad Request\\) status code and then close the connection.") do |_state|
    RequirementSteps.verify!("HTTP-CONTENT-LENGTH-INVALID")
    RequirementSteps.verify!("HTTP-FRAMING-ERROR-CLOSE")
    nil
  end
  sensor("A valid Content-Length field value is required on all HTTP\\/1.0 request messages containing an entity body.") do |_state|
    RequirementSteps.verify!("HTTP-CONTENT-LENGTH-INVALID")
    RequirementSteps.verify!("HTTP-TRANSFER-ENCODING-IN-1.0")
    nil
  end
  sensor("Although the line terminator for the start-line and fields is the sequence CRLF, a recipient MAY recognize a single LF as a line terminator and ignore any preceding CR.") do |_state|
    RequirementSteps.verify!("HTTP-LINE-TERMINATOR")
    nil
  end
  sensor("A recipient of such a bare CR MUST consider that element to be invalid or replace each bare CR with SP before processing the element or forwarding the message.") do |_state|
    RequirementSteps.verify!("HTTP-LINE-TERMINATOR")
    nil
  end
  sensor("Field values containing CR, LF, or NUL characters are invalid and dangerous, due to the varying ways that implementations might parse and interpret those characters; a recipient of CR, LF, or NUL within a field value MUST either reject the message or replace each of those characters with SP before further processing or forwarding of that message.") do |_state|
    RequirementSteps.verify!("HTTP-LINE-TERMINATOR")
    RequirementSteps.verify!("HTTP-FIELD-VALUE-NUL")
    nil
  end
  sensor("Unless noted otherwise, a recipient MAY attempt to recover a usable protocol element from an invalid construct.") do |_state|
    RequirementSteps.verify!("HTTP-LINE-TERMINATOR")
    RequirementSteps.verify!("HTTP-LEADING-EMPTY-LINE")
    RequirementSteps.verify!("HTTP-REQUEST-LINE-WHITESPACE")
    RequirementSteps.verify!("HTTP-WHITESPACE-BEFORE-FIELDS")
    RequirementSteps.verify!("HTTP-OBS-FOLD")
    RequirementSteps.verify!("HTTP-FIELD-VALUE-NUL")
    RequirementSteps.verify!("HTTP-FIELD-VALUE-CONTROL")
    RequirementSteps.verify!("HTTP-CONTENT-LENGTH-REPEATED")
    nil
  end
  sensor("In the interest of robustness, a server that is expecting to receive and parse a request-line SHOULD ignore at least one empty line \\(CRLF\\) received prior to the request-line.") do |_state|
    RequirementSteps.verify!("HTTP-LEADING-EMPTY-LINE")
    nil
  end
  sensor("Although the request-line grammar rule requires that each of the component elements be separated by a single SP octet, recipients MAY instead parse on whitespace-delimited word boundaries and, aside from the CRLF terminator, treat any form of whitespace as the SP separator while ignoring preceding or trailing whitespace; such whitespace includes one or more of the following octets: SP, HTAB, VT \\(%x0B\\), FF \\(%x0C\\), or bare CR.") do |_state|
    RequirementSteps.verify!("HTTP-REQUEST-LINE-WHITESPACE")
    nil
  end
  sensor("Recipients of an invalid request-line SHOULD respond with either a 400 \\(Bad Request\\) error or a 301 \\(Moved Permanently\\) redirect with the request-target properly encoded.") do |_state|
    RequirementSteps.verify!("HTTP-REQUEST-LINE-WHITESPACE")
    RequirementSteps.verify!("HTTP-REQUEST-TARGET-INVALID")
    nil
  end
  sensor("A recipient that receives whitespace between the start-line and the first header field MUST either reject the message as invalid or consume each whitespace-preceded line without further processing of it \\(i.e., ignore the entire line, along with any subsequent lines preceded by whitespace, until a properly formed header field is received or the header section is terminated\\).") do |_state|
    RequirementSteps.verify!("HTTP-WHITESPACE-BEFORE-FIELDS")
    nil
  end
  sensor("A server that receives an obs-fold in a request message that is not within a \"message\\/http\" container MUST either reject the message by sending a 400 \\(Bad Request\\), preferably with a representation explaining that obsolete line folding is unacceptable, or replace each received obs-fold with one or more SP octets prior to interpreting the field value or forwarding the message downstream.") do |_state|
    RequirementSteps.verify!("HTTP-OBS-FOLD")
    nil
  end
  sensor("Similarly, a header field that spans multiple lines MUST be merged onto a single line.") do |_state|
    RequirementSteps.verify!("HTTP-OBS-FOLD")
    nil
  end
  sensor("CRLF = CR LF HTTP\\/1.0 headers may be folded onto multiple lines if each continuation line begins with a space or horizontal tab.") do |_state|
    RequirementSteps.verify!("HTTP-OBS-FOLD")
    nil
  end
  sensor("Field values containing other CTL characters are also invalid; however, recipients MAY retain such characters for the sake of robustness when they appear within a safe context \\(e.g., an application-specific quoted string that will not be processed by any downstream HTTP parser\\).") do |_state|
    RequirementSteps.verify!("HTTP-FIELD-VALUE-CONTROL")
    nil
  end
  sensor("A recipient SHOULD NOT attempt to autocorrect and then process the request without a redirect, since the invalid request-line might be deliberately crafted to bypass security filters along the request chain.") do |_state|
    RequirementSteps.verify!("HTTP-REQUEST-TARGET-INVALID")
    nil
  end
  sensor("The authority component is preceded by a double slash \\(\"\\/\\/\"\\) and is terminated by the next slash \\(\"\\/\"\\), question mark \\(\"?\"\\), or number sign \\(\"#\"\\) character, or by the end of the URI.") do |_state|
    RequirementSteps.verify!("HTTP-REQUEST-TARGET-INVALID")
    RequirementSteps.verify!("HTTP-TARGET-ABSOLUTE-FORM")
    RequirementSteps.verify!("RACK-ENV-PATH-INFO")
    RequirementSteps.verify!("RACK-ENV-QUERY-STRING")
    nil
  end
  sensor("A recipient MUST parse an HTTP message as a sequence of octets in an encoding that is a superset of US-ASCII [USASCII].") do |_state|
    RequirementSteps.verify!("HTTP-REQUEST-TARGET-INVALID")
    RequirementSteps.verify!("RACK-ENV-HTTP-FIELDS")
    RequirementSteps.verify!("RACK-APP-INVOKED-ONCE")
    nil
  end
  sensor("URI = scheme \":\" hier-part [ \"?\" query ] [ \"#\" fragment ] hier-part = \"\\/\\/\" authority path-abempty \\/ path-absolute \\/ path-rootless \\/ path-empty The scheme and path components are required, though the path may be empty \\(no characters\\).") do |_state|
    RequirementSteps.verify!("HTTP-REQUEST-TARGET-INVALID")
    RequirementSteps.verify!("HTTP-TARGET-ABSOLUTE-FORM")
    RequirementSteps.verify!("RACK-ENV-PATH-INFO")
    nil
  end
  sensor("When authority is present, the path must either be empty or begin with a slash \\(\"\\/\"\\) character.") do |_state|
    RequirementSteps.verify!("HTTP-REQUEST-TARGET-INVALID")
    RequirementSteps.verify!("RACK-ENV-PATH-INFO")
    nil
  end
  sensor("If a URI contains an authority component, then the path component must either be empty or begin with a slash \\(\"\\/\"\\) character.") do |_state|
    RequirementSteps.verify!("HTTP-REQUEST-TARGET-INVALID")
    RequirementSteps.verify!("RACK-ENV-PATH-INFO")
    nil
  end
  sensor("Non-ASCII characters must first be encoded according to UTF-8 [STD63], and then each octet of the corresponding UTF-8 sequence must be percent-encoded to be represented as URI characters.") do |_state|
    RequirementSteps.verify!("HTTP-REQUEST-TARGET-INVALID")
    RequirementSteps.verify!("HTTP-HOST-INVALID")
    nil
  end
  sensor("The port subcomponent of authority is designated by an optional port number in decimal following the host and delimited from it by a single colon \\(\":\"\\) character.") do |_state|
    RequirementSteps.verify!("HTTP-REQUEST-TARGET-INVALID")
    RequirementSteps.verify!("HTTP-HOST-INVALID")
    nil
  end
  sensor("A server MUST accept the absolute-form in requests even though most HTTP\\/1.1 clients will only send the absolute-form to a proxy.") do |_state|
    RequirementSteps.verify!("HTTP-TARGET-ABSOLUTE-FORM")
    nil
  end
  sensor("When an origin server receives a request with an absolute-form of request-target, the origin server MUST ignore the received Host header field \\(if any\\) and instead use the host information of the request-target.") do |_state|
    RequirementSteps.verify!("HTTP-TARGET-ABSOLUTE-FORM")
    nil
  end
  sensor("The 505 \\(HTTP Version Not Supported\\) status code indicates that the server does not support, or refuses to support, the major version of HTTP that was used in the request message.") do |_state|
    RequirementSteps.verify!("HTTP-VERSION-MAJOR")
    nil
  end
  sensor("A server can send a 505 \\(HTTP Version Not Supported\\) response if it wishes, for any reason, to refuse service of the client's major protocol version.") do |_state|
    RequirementSteps.verify!("HTTP-VERSION-MAJOR")
    nil
  end
  sensor("A recipient that receives a message with a major version number that it implements and a minor version number higher than what it implements SHOULD process the message as if it were in the highest minor version within that major version to which the recipient is conformant.") do |_state|
    RequirementSteps.verify!("HTTP-VERSION-MINOR")
    nil
  end
  sensor("A server that receives an Expect field value containing a member other than 100-continue MAY respond with a 417 \\(Expectation Failed\\) status code to indicate that the unexpected expectation cannot be met.") do |_state|
    RequirementSteps.verify!("HTTP-EXPECT-UNKNOWN")
    nil
  end
  sensor("a recipient of a Content-Length header field value consisting of the same decimal value repeated as a comma-separated list \\(e.g, \"Content-Length: 42, 42\"\\) MAY either reject the message as invalid or replace that invalid field value with a single instance of the decimal value, since this likely indicates that a duplicate was generated or combined by an upstream message processor.") do |_state|
    RequirementSteps.verify!("HTTP-CONTENT-LENGTH-REPEATED")
    nil
  end
  sensor("If a message is received with both a Transfer-Encoding and a Content-Length header field, the Transfer-Encoding overrides the Content-Length.") do |_state|
    RequirementSteps.verify!("HTTP-TRANSFER-ENCODING-AND-CONTENT-LENGTH")
    nil
  end
  sensor("A server MAY reject a request that contains both Content-Length and Transfer-Encoding or process such a request in accordance with the Transfer-Encoding alone.") do |_state|
    RequirementSteps.verify!("HTTP-TRANSFER-ENCODING-AND-CONTENT-LENGTH")
    nil
  end
  sensor("A server or client that receives an HTTP\\/1.0 message containing a Transfer-Encoding header field MUST treat the message as if the framing is faulty, even if a Content-Length is present, and close the connection after processing the message.") do |_state|
    RequirementSteps.verify!("HTTP-TRANSFER-ENCODING-IN-1.0")
    RequirementSteps.verify!("HTTP-TRANSFER-ENCODING-CLOSE")
    nil
  end
  sensor("If a request contains an entity body and Content-Length is not specified, and the server does not recognize or cannot calculate the length from other fields, then the server should send a 400 \\(bad request\\) response.") do |_state|
    RequirementSteps.verify!("HTTP-TRANSFER-ENCODING-IN-1.0")
    nil
  end
  sensor("An HTTP\\/1.0 server should respond with a 400 \\(bad request\\) message if it cannot determine the length of the request message's content.") do |_state|
    RequirementSteps.verify!("HTTP-TRANSFER-ENCODING-IN-1.0")
    nil
  end
  sensor("If a Transfer-Encoding header field is present in a request and the chunked transfer coding is not the final encoding, the message body length cannot be determined reliably; the server MUST respond with the 400 \\(Bad Request\\) status code and then close the connection.") do |_state|
    RequirementSteps.verify!("HTTP-TRANSFER-ENCODING-NOT-CHUNKED")
    RequirementSteps.verify!("HTTP-FRAMING-ERROR-CLOSE")
    nil
  end
  sensor("A server that receives a request message with a transfer coding it does not understand SHOULD respond with 501 \\(Not Implemented\\).") do |_state|
    RequirementSteps.verify!("HTTP-TRANSFER-ENCODING-NOT-CHUNKED")
    RequirementSteps.verify!("HTTP-TRANSFER-CODING-UNKNOWN")
    nil
  end
  sensor("A recipient SHOULD consider \"x-compress\" to be equivalent to \"compress\".") do |_state|
    RequirementSteps.verify!("HTTP-TRANSFER-ENCODING-NOT-CHUNKED")
    RequirementSteps.verify!("HTTP-TRANSFER-CODING-UNKNOWN")
    nil
  end
  sensor("A recipient SHOULD consider \"x-gzip\" to be equivalent to \"gzip\".") do |_state|
    RequirementSteps.verify!("HTTP-TRANSFER-ENCODING-NOT-CHUNKED")
    RequirementSteps.verify!("HTTP-TRANSFER-CODING-UNKNOWN")
    nil
  end
  sensor("If this is not possible \\(for example, because of large buffering requirements\\), the server SHOULD reject the client request.") do |_state|
    RequirementSteps.verify!("HTTP-TRANSFER-CODING-UNKNOWN")
    nil
  end
  sensor("The presence of parameters with any of these compression codings SHOULD be treated as an error.") do |_state|
    RequirementSteps.verify!("HTTP-TRANSFER-CODING-UNKNOWN")
    nil
  end
  sensor("If the sender closes the connection or the recipient times out before the indicated number of octets are received, the recipient MUST consider the message to be incomplete and close the connection.") do |_state|
    RequirementSteps.verify!("HTTP-BODY-INCOMPLETE")
    nil
  end
  sensor("A server that receives an incomplete request message, usually due to a canceled request or a triggered timeout exception, MAY send an error response prior to closing the connection.") do |_state|
    RequirementSteps.verify!("HTTP-BODY-INCOMPLETE")
    RequirementSteps.verify!("HTTP-RESPONSE-408-CLOSE")
    nil
  end
  sensor("Both clients and servers should be aware that either party may close the connection prematurely, due to user action, automated time-out, or program failure, and should handle such closing in a predictable fashion.") do |_state|
    RequirementSteps.verify!("HTTP-BODY-INCOMPLETE")
    nil
  end
  sensor("A client, server, or proxy MAY close the transport connection at any time.") do |_state|
    RequirementSteps.verify!("HTTP-BODY-INCOMPLETE")
    RequirementSteps.verify!("HTTP-PIPELINE-ORDER")
    RequirementSteps.verify!("HTTP-READ-BODY-OR-CLOSE")
    nil
  end
  sensor("A recipient MUST be able to parse and decode the chunked transfer coding.") do |_state|
    RequirementSteps.verify!("HTTP-CHUNKED-MALFORMED")
    RequirementSteps.verify!("HTTP-CHUNK-SIZE-OVERFLOW")
    RequirementSteps.verify!("HTTP-CHUNK-EXT-IGNORED")
    RequirementSteps.verify!("RACK-APP-INVOKED-ONCE")
    RequirementSteps.verify!("RACK-INPUT-BODY")
    nil
  end
  sensor("When a server listening only for HTTP request messages, or processing what appears from the start-line to be an HTTP request message, receives a sequence of octets that does not match the HTTP-message grammar aside from the robustness exceptions listed above, the server SHOULD respond with a 400 \\(Bad Request\\) response and close the connection.") do |_state|
    RequirementSteps.verify!("HTTP-CHUNKED-MALFORMED")
    RequirementSteps.verify!("HTTP-MALFORMED-CLOSE")
    nil
  end
  sensor("Therefore, recipients MUST anticipate potentially large hexadecimal numerals and prevent parsing errors due to integer conversion overflows or precision loss due to integer representation.") do |_state|
    RequirementSteps.verify!("HTTP-CHUNK-SIZE-OVERFLOW")
    nil
  end
  sensor("At a minimum, a recipient MUST be able to parse and process protocol element lengths that are at least as long as the values that it generates for those same protocol elements in other messages.") do |_state|
    RequirementSteps.verify!("HTTP-CHUNK-SIZE-OVERFLOW")
    RequirementSteps.verify!("HTTP-CONTENT-LENGTH-OVERFLOW")
    RequirementSteps.verify!("RACK-APP-INVOKED-ONCE")
    RequirementSteps.verify!("RACK-INPUT-BODY")
    nil
  end
  sensor("A recipient MUST ignore unrecognized chunk extensions.") do |_state|
    RequirementSteps.verify!("HTTP-CHUNK-EXT-IGNORED")
    nil
  end
  sensor("A recipient MUST parse for such bad whitespace and remove it before interpreting the protocol element.") do |_state|
    RequirementSteps.verify!("HTTP-CHUNK-EXT-IGNORED")
    nil
  end
  sensor("Recipients that process the value of a quoted-string MUST handle a quoted-pair as if it were replaced by the octet following the backslash.") do |_state|
    RequirementSteps.verify!("HTTP-CHUNK-EXT-IGNORED")
    nil
  end
  sensor("An implementation which does not include a particular option MUST be prepared to interoperate with another implementation which does include the option, though perhaps with reduced functionality.") do |_state|
    RequirementSteps.verify!("HTTP-CHUNK-EXT-IGNORED")
    RequirementSteps.verify!("HTTP-PIPELINE-ORDER")
    RequirementSteps.verify!("RACK-APP-INVOKED-ONCE")
    RequirementSteps.verify!("RACK-INPUT-BODY")
    nil
  end
  sensor("A recipient MUST NOT merge a trailer field into a header section unless the recipient understands the corresponding header field definition and that definition explicitly permits and defines how trailer field values can be safely merged.") do |_state|
    RequirementSteps.verify!("HTTP-TRAILER-NOT-MERGED")
    nil
  end
  sensor("A recipient MUST NOT merge a received trailer field into the header section unless its corresponding header field definition explicitly permits and instructs how the trailer field value can be safely merged.") do |_state|
    RequirementSteps.verify!("HTTP-TRAILER-NOT-MERGED")
    nil
  end
  sensor("At the end of a message, a recipient MAY treat the set of received trailer fields as a data structure of name\\/value pairs, similar to \\(but separate from\\) the header fields.") do |_state|
    RequirementSteps.verify!("HTTP-TRAILER-NOT-MERGED")
    nil
  end
  sensor("A recipient that retains a received trailer field MUST either store\\/ forward the trailer field separately from the received header fields or merge the received trailer field into the header section.") do |_state|
    RequirementSteps.verify!("HTTP-TRAILER-NOT-MERGED")
    nil
  end
  sensor("The proper use and limitations of trailer fields are defined in Section 6.5 of [HTTP].") do |_state|
    RequirementSteps.verify!("HTTP-TRAILER-NOT-MERGED")
    RequirementSteps.verify!("RACK-APP-INVOKED-ONCE")
    RequirementSteps.verify!("RACK-INPUT-BODY")
    nil
  end
  sensor("Since there is no predefined limit to the length of content, a recipient MUST anticipate potentially large decimal numerals and prevent parsing errors due to integer conversion overflows or precision loss due to integer conversion \\(Section 17.5\\).") do |_state|
    RequirementSteps.verify!("HTTP-CONTENT-LENGTH-OVERFLOW")
    RequirementSteps.verify!("RACK-APP-INVOKED-ONCE")
    RequirementSteps.verify!("RACK-INPUT-BODY")
    nil
  end
  sensor("Optionally, the least-significant two pieces may instead be represented in IPv4 address textual format.") do |_state|
    RequirementSteps.verify!("HTTP-HOST-INVALID")
    nil
  end
  sensor("A sequence of one or more consecutive zero-valued 16-bit pieces within the address may be elided, omitting all their digits and leaving exactly two consecutive colons in their place to mark the elision.") do |_state|
    RequirementSteps.verify!("HTTP-HOST-INVALID")
    nil
  end
  sensor("IPv4address = dec-octet \".\" dec-octet \".\" dec-octet \".\" dec-octet dec-octet = DIGIT ; 0-9 \\/ %x31-39 DIGIT ; 10-99 \\/ \"1\" 2DIGIT ; 100-199 \\/ \"2\" %x30-34 DIGIT ; 200-249 \\/ \"25\" %x30-35 ; 250-255 A host identified by a registered name is a sequence of characters usually intended for lookup within a locally defined host or service name registry, though the URI's scheme-specific semantics may require that a specific registry \\(or fixed name table\\) be used instead.") do |_state|
    RequirementSteps.verify!("HTTP-HOST-INVALID")
    nil
  end
  sensor("The rightmost domain label of a fully qualified domain name in DNS may be followed by a single \".\" and should be if it is necessary to distinguish between the complete domain name and some local domain.") do |_state|
    RequirementSteps.verify!("HTTP-HOST-INVALID")
    nil
  end
  sensor("A server that receives a \"close\" connection option MUST initiate closure of the connection \\(see below\\) after it sends the final response to the request that contained the \"close\" connection option.") do |_state|
    RequirementSteps.verify!("HTTP-CONNECTION-CLOSE")
    nil
  end
  sensor("The server MUST NOT process any further requests received on that connection.") do |_state|
    RequirementSteps.verify!("HTTP-CONNECTION-CLOSE")
    nil
  end
  sensor("When a specific version of HTTP allows such whitespace to appear in a message, a field parsing implementation MUST exclude such whitespace prior to evaluating the field value.") do |_state|
    RequirementSteps.verify!("HTTP-CONNECTION-CLOSE")
    RequirementSteps.verify!("RACK-ENV-HTTP-FIELDS")
    RequirementSteps.verify!("RACK-ENV-CONTENT-FIELDS")
    RequirementSteps.verify!("RACK-APP-INVOKED-ONCE")
    RequirementSteps.verify!("RACK-INPUT-BODY")
    nil
  end
  sensor("The server SHOULD send a \"close\" connection option in its final response on that connection.") do |_state|
    RequirementSteps.verify!("HTTP-CONNECTION-CLOSE-ANNOUNCED")
    nil
  end
  sensor("A client MAY send additional requests on a persistent connection until it sends or receives a \"close\" connection option or receives an HTTP\\/1.0 response without a \"keep-alive\" connection option.") do |_state|
    RequirementSteps.verify!("HTTP-1.0-CLOSE")
    nil
  end
  sensor("In the same vein an implementation which does include a particular option MUST be prepared to interoperate with another implementation which does not include the option \\(except, of course, for the feature the option provides.") do |_state|
    RequirementSteps.verify!("HTTP-1.0-CLOSE")
    RequirementSteps.verify!("HTTP-NO-1XX-TO-1.0")
    RequirementSteps.verify!("HTTP-NO-CHUNKED-TO-1.0")
    RequirementSteps.verify!("RACK-APP-INVOKED-ONCE")
    nil
  end
  sensor("Regardless, the server MUST close the connection after responding to such a request to avoid the potential attacks.") do |_state|
    RequirementSteps.verify!("HTTP-TRANSFER-ENCODING-CLOSE")
    RequirementSteps.verify!("HTTP-FRAMING-ERROR-CLOSE")
    nil
  end
  sensor("A server MAY process a sequence of pipelined requests in parallel if they all have safe methods \\(Section 9.2.1 of [HTTP]\\), but it MUST send the corresponding responses in the same order that the requests were received.") do |_state|
    RequirementSteps.verify!("HTTP-PIPELINE-ORDER")
    nil
  end
  sensor("A server MUST read the entire request message body or close the connection after sending its response; otherwise, the remaining data on a persistent connection would be misinterpreted as the next request.") do |_state|
    RequirementSteps.verify!("HTTP-READ-BODY-OR-CLOSE")
    nil
  end
  sensor("The HEAD method is identical to GET except that the server MUST NOT send content in the response.") do |_state|
    RequirementSteps.verify!("HTTP-HEAD-NO-CONTENT")
    nil
  end
  sensor("Any response to a HEAD request and any response with a 1xx \\(Informational\\), 204 \\(No Content\\), or 304 \\(Not Modified\\) status code is always terminated by the first empty line after the header fields, regardless of the header fields present in the message, and thus cannot contain a message body or trailer section.") do |_state|
    RequirementSteps.verify!("HTTP-HEAD-NO-CONTENT")
    RequirementSteps.verify!("HTTP-NO-CONTENT-STATUS")
    nil
  end
  sensor("This specification defines a number of standardized methods that are commonly used in HTTP, as outlined by the following table.") do |_state|
    RequirementSteps.verify!("HTTP-HEAD-NO-CONTENT")
    RequirementSteps.verify!("RACK-ENV-REQUEST-METHOD")
    RequirementSteps.verify!("RACK-APP-INVOKED-ONCE")
    nil
  end
  sensor("The HEAD method is identical to GET except that the server must not return any Entity-Body in the response.") do |_state|
    RequirementSteps.verify!("HTTP-HEAD-NO-CONTENT")
    nil
  end
  sensor("All responses to the HEAD request method must not include a body, even though the presence of entity header fields may lead one to believe they do.") do |_state|
    RequirementSteps.verify!("HTTP-HEAD-NO-CONTENT")
    nil
  end
  sensor("The information returned with the response is dependent on the method used in the request, as follows: GET an entity corresponding to the requested resource is sent in the response; HEAD the response must only contain the header information and no Entity-Body; POST an entity describing or containing the result of the action.") do |_state|
    RequirementSteps.verify!("HTTP-HEAD-NO-CONTENT")
    nil
  end
  sensor("If it does, then the server MUST discard the message-body when reading the response from the script.") do |_state|
    RequirementSteps.verify!("HTTP-HEAD-NO-CONTENT")
    nil
  end
  sensor("The server MUST make any appropriate modifications to the script's output to ensure that the response to the client complies with the response protocol version.") do |_state|
    RequirementSteps.verify!("HTTP-HEAD-NO-CONTENT")
    RequirementSteps.verify!("HTTP-NO-CONTENT-STATUS")
    RequirementSteps.verify!("HTTP-NO-1XX-TO-1.0")
    RequirementSteps.verify!("HTTP-NO-CHUNKED-TO-1.0")
    RequirementSteps.verify!("RACK-RESPONSE-DELIVERED")
    nil
  end
  sensor("The message-body SHOULD be sent unmodified to the client, except for HEAD requests or any required transfer-codings, content-codings or charset conversions.") do |_state|
    RequirementSteps.verify!("HTTP-HEAD-NO-CONTENT")
    RequirementSteps.verify!("RACK-RESPONSE-DELIVERED")
    nil
  end
  sensor("A server MAY send a Content-Length header field in a response to a HEAD request \\(Section 9.3.2\\); a server MUST NOT send Content-Length in such a response unless its field value equals the decimal number of octets that would have been sent in the content of a response if the same request had used the GET method.") do |_state|
    RequirementSteps.verify!("HTTP-HEAD-CONTENT-LENGTH")
    nil
  end
  sensor("A server MUST NOT send a Content-Length header field in any response with a status code of 1xx \\(Informational\\) or 204 \\(No Content\\).") do |_state|
    RequirementSteps.verify!("HTTP-NO-CONTENT-STATUS")
    nil
  end
  sensor("A server MUST NOT send a Transfer-Encoding header field in any response with a status code of 1xx \\(Informational\\) or 204 \\(No Content\\).") do |_state|
    RequirementSteps.verify!("HTTP-NO-CONTENT-STATUS")
    nil
  end
  sensor("All 1xx \\(informational\\), 204 \\(no content\\), and 304 \\(not modified\\) responses must not include a body.") do |_state|
    RequirementSteps.verify!("HTTP-NO-CONTENT-STATUS")
    RequirementSteps.verify!("HTTP-NO-1XX-TO-1.0")
    nil
  end
  sensor("Note: When automatically redirecting a POST request after receiving a 302 status code, some existing user agents will erroneously change it into a GET request.") do |_state|
    RequirementSteps.verify!("HTTP-NO-CONTENT-STATUS")
    nil
  end
  sensor("Since HTTP\\/1.0 did not define any 1xx status codes, a server MUST NOT send a 1xx response to an HTTP\\/1.0 client.") do |_state|
    RequirementSteps.verify!("HTTP-NO-1XX-TO-1.0")
    nil
  end
  sensor("A server that receives a 100-continue expectation in an HTTP\\/1.0 request MUST ignore that expectation.") do |_state|
    RequirementSteps.verify!("HTTP-NO-1XX-TO-1.0")
    nil
  end
  sensor("A server that receives an Upgrade header field in an HTTP\\/1.0 request MUST ignore that Upgrade field.") do |_state|
    RequirementSteps.verify!("HTTP-NO-1XX-TO-1.0")
    RequirementSteps.verify!("HTTP-UPGRADE-IGNORED-IN-1.0")
    nil
  end
  sensor("A server MUST NOT send a response containing Transfer-Encoding unless the corresponding request indicates HTTP\\/1.1 \\(or later minor revisions\\).") do |_state|
    RequirementSteps.verify!("HTTP-NO-CHUNKED-TO-1.0")
    nil
  end
  sensor("A server SHOULD send a response version equal to the highest version to which the server is conformant that has a major version less than or equal to the one received in the request.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-VERSION")
    nil
  end
  sensor("A server MAY send an HTTP\\/1.0 response to an HTTP\\/1.1 request if it is known or suspected that the client incorrectly implements the HTTP specification and is incapable of correctly processing later version responses, such as when a client fails to parse the version number correctly or when an intermediary is known to blindly forward the HTTP-version even when it doesn't conform to the given minor version of the protocol.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-VERSION")
    nil
  end
  sensor("Such protocol downgrades SHOULD NOT be performed unless triggered by specific client attributes, such as when one or more of the request header fields \\(e.g., User-Agent\\) uniquely match the values sent by a client known to be in error.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-VERSION")
    nil
  end
  sensor("Response = Simple-Response | Full-Response Simple-Response = [ Entity-Body ] Full-Response = Status-Line ; Section 6.1 *\\( General-Header ; Section 4.3 | Response-Header ; Section 6.2 | Entity-Header \\) ; Section 7.1 CRLF [ Entity-Body ] ; Section 7.2 A Simple-Response should only be sent in response to an HTTP\\/0.9 Simple-Request or if the server only supports the more limited HTTP\\/0.9 protocol.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-VERSION")
    RequirementSteps.verify!("RACK-RESPONSE-DELIVERED")
    nil
  end
  sensor("This MAY differ from the protocol version used by the server in its communication with the client.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-VERSION")
    RequirementSteps.verify!("RACK-ENV-SERVER-PROTOCOL")
    nil
  end
  sensor("A server that receives a request header field line, field value, or set of fields larger than it wishes to process MUST respond with an appropriate 4xx \\(Client Error\\) status code.") do |_state|
    RequirementSteps.verify!("HTTP-FIELDS-TOO-LARGE")
    nil
  end
  sensor("A server that receives a request-target longer than any URI it wishes to parse MUST respond with a 414 \\(URI Too Long\\) status code \\(see Section 15.5.15 of [HTTP]\\).") do |_state|
    RequirementSteps.verify!("HTTP-TARGET-TOO-LONG")
    nil
  end
  sensor("A recipient SHOULD parse a received protocol element defensively, with only marginal expectations that the element will conform to its ABNF grammar and fit within a reasonable buffer size.") do |_state|
    RequirementSteps.verify!("HTTP-MALFORMED-CLOSE")
    nil
  end
  sensor("If the invalid data is sent during the WebSocket handshake, the server SHOULD return an appropriate HTTP [RFC2616] status code.") do |_state|
    RequirementSteps.verify!("HTTP-MALFORMED-CLOSE")
    nil
  end
  sensor("An origin server that receives a request method that is unrecognized or not implemented SHOULD respond with the 501 \\(Not Implemented\\) status code.") do |_state|
    RequirementSteps.verify!("HTTP-METHOD-NOT-IMPLEMENTED")
    RequirementSteps.verify!("RACK-METHOD-FAITHFUL")
    nil
  end
  sensor("A server that receives a method longer than any that it implements SHOULD respond with a 501 \\(Not Implemented\\) status code.") do |_state|
    RequirementSteps.verify!("HTTP-METHOD-NOT-IMPLEMENTED")
    nil
  end
  sensor("Servers should return the status code 501 \\(not implemented\\) if the method is unrecognized or not implemented.") do |_state|
    RequirementSteps.verify!("HTTP-METHOD-NOT-IMPLEMENTED")
    nil
  end
  sensor("A server MAY reject a request that contains a message body but not a Content-Length by responding with 411 \\(Length Required\\).") do |_state|
    RequirementSteps.verify!("HTTP-LENGTH-REQUIRED")
    nil
  end
  sensor("A server MUST NOT send any Transfer-Encoding or Content-Length header fields in a 2xx \\(Successful\\) response to CONNECT.") do |_state|
    RequirementSteps.verify!("HTTP-CONNECT-RESPONSE")
    nil
  end
  sensor("A server MUST NOT send a Content-Length header field in any 2xx \\(Successful\\) response to a CONNECT request \\(Section 9.3.6\\).") do |_state|
    RequirementSteps.verify!("HTTP-CONNECT-RESPONSE")
    nil
  end
  sensor("A server MUST NOT send a Transfer-Encoding header field in any 2xx \\(Successful\\) response to a CONNECT request \\(Section 9.3.6 of [HTTP]\\).") do |_state|
    RequirementSteps.verify!("HTTP-CONNECT-RESPONSE")
    nil
  end
  sensor("For example, CONNECT server.example.com:80 HTTP\\/1.1 Host: server.example.com A server MUST reject a CONNECT request that targets an empty or invalid port number, typically by responding with a 400 \\(Bad Request\\) status code.") do |_state|
    RequirementSteps.verify!("HTTP-CONNECT-PORT")
    nil
  end
  sensor("A recipient that processes such a URI reference MUST reject it as invalid.") do |_state|
    RequirementSteps.verify!("HTTP-URI-EMPTY-HOST")
    nil
  end
  sensor("Before making use of an \"http\" or \"https\" URI reference received from an untrusted source, a recipient SHOULD parse for userinfo and treat its presence as an error; it is likely being used to obscure the authority for the sake of phishing attacks.") do |_state|
    RequirementSteps.verify!("HTTP-TARGET-USERINFO")
    nil
  end
  sensor("When presented with a URI that violates one or more scheme-specific restrictions, the scheme-specific resolution process should flag the reference as an error rather than ignore the unused parts; doing so reduces the number of equivalent URIs and helps detect abuses of the generic syntax, which might indicate that the URI has been constructed to mislead the user \\(Section 7.6\\).") do |_state|
    RequirementSteps.verify!("HTTP-TARGET-USERINFO")
    nil
  end
  sensor("Applications may choose to ignore or reject such data when it is received as part of a reference and should reject the storage of such data in unencrypted form.") do |_state|
    RequirementSteps.verify!("HTTP-TARGET-USERINFO")
    nil
  end
  sensor("A password appearing within the userinfo component is deprecated and should be considered an error \\(or simply ignored\\) except in those rare cases where the 'password' parameter is intended to be public.") do |_state|
    RequirementSteps.verify!("HTTP-TARGET-USERINFO")
    nil
  end
  sensor("A recipient MUST parse and ignore a reasonable number of empty list elements: enough to handle common mistakes by senders that merge values, but not so much that they could be used as a denial-of-service mechanism.") do |_state|
    RequirementSteps.verify!("HTTP-LIST-EMPTY-ELEMENTS")
    nil
  end
  sensor("In other words, a recipient MUST accept lists that satisfy the following syntax: #element => [ element ] *\\( OWS \",\" OWS [ element ] \\) Note that because of the potential presence of empty list elements, the RFC 5234 ABNF cannot enforce the cardinality of list elements, and consequently all cases are mapped as if there was no cardinality specified.") do |_state|
    RequirementSteps.verify!("HTTP-LIST-EMPTY-ELEMENTS")
    nil
  end
  sensor("Their presence SHOULD be treated as an error.") do |_state|
    RequirementSteps.verify!("HTTP-CHUNKED-PARAMETERS")
    nil
  end
  sensor("As a mitigation, proxy servers MUST close the underlying connection when rejecting a CONNECT request without processing any further requests on that connection.") do |_state|
    RequirementSteps.verify!("HTTP-CONNECT-REJECT-CLOSE")
    nil
  end
  sensor("As a performance optimization, proxy servers MAY disable this mitigation if the client is known to wait for a 2xx \\(Successful\\) response before forwarding untrusted TCP payload data \\(i.e., complying with item 1 above\\).") do |_state|
    RequirementSteps.verify!("HTTP-CONNECT-REJECT-CLOSE")
    nil
  end
  sensor("As a result, a server MUST NOT assume that two requests on the same connection are from the same user agent unless the connection is secured and specific to that agent.") do |_state|
    RequirementSteps.verify!("HTTP-CONNECTION-NO-CARRYOVER")
    nil
  end
  sensor("It is RECOMMENDED that all senders and recipients support, at a minimum, URIs with lengths of 8000 octets in protocol elements.") do |_state|
    RequirementSteps.verify!("HTTP-REQUEST-LINE-8000")
    nil
  end
  sensor("It is RECOMMENDED that all HTTP senders and recipients support, at a minimum, request-line lengths of 8000 octets.") do |_state|
    RequirementSteps.verify!("HTTP-REQUEST-LINE-8000")
    nil
  end
  sensor("The server MAY terminate the request, if the protocol version in use allows it; otherwise, the server MAY close the connection.") do |_state|
    RequirementSteps.verify!("HTTP-CONTENT-TOO-LARGE")
    nil
  end
  sensor("Clients should be tolerant in parsing the Status-Line and servers tolerant when parsing the Request-Line.") do |_state|
    RequirementSteps.verify!("HTTP-1.0-REQUEST-LINE-TOLERANT")
    nil
  end
  sensor("In particular, they should accept any amount of SP or HT characters between fields, even though only a single SP is required.") do |_state|
    RequirementSteps.verify!("HTTP-1.0-REQUEST-LINE-TOLERANT")
    nil
  end
  sensor("Any content known to be defined as OWS or RWS MAY be replaced with a single SP before interpreting it or forwarding the message downstream.") do |_state|
    RequirementSteps.verify!("HTTP-FIELD-WHITESPACE-NORMALIZED")
    nil
  end
  sensor("Any content known to be defined as BWS MAY be removed before interpreting it or forwarding the message downstream.") do |_state|
    RequirementSteps.verify!("HTTP-FIELD-WHITESPACE-NORMALIZED")
    nil
  end
  sensor("A sender MUST NOT generate protocol elements that do not match the grammar defined by the corresponding ABNF rules.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-SYNTAX")
    nil
  end
  sensor("A sender MUST NOT generate BWS in messages.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-SYNTAX")
    nil
  end
  sensor("A sender MUST NOT generate a bare CR \\(a CR character not immediately followed by LF\\) within any protocol elements other than the content.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-SYNTAX")
    nil
  end
  sensor("A sender MUST NOT send whitespace between the start-line and the first header field.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-SYNTAX")
    nil
  end
  sensor("A server MUST send the space that separates the status-code from the reason-phrase even when the reason-phrase is absent \\(i.e., the status-line would end with the space\\).") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-SYNTAX")
    nil
  end
  sensor("This specification deprecates such line folding except within the \"message\\/http\" media type \\(Section 10.1\\).") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-SYNTAX")
    nil
  end
  sensor("LWS = [CRLF] 1*\\( SP | HT \\) However, folding of header lines is not expected by some applications, and should not be generated by HTTP\\/1.0 applications.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-SYNTAX")
    nil
  end
  sensor("These special characters must be in a quoted string to be used within a parameter value.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-SYNTAX")
    nil
  end
  sensor("LWS must not be generated between the type and subtype, nor between an attribute and its value.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-SYNTAX")
    nil
  end
  sensor("This flexibility regarding line breaks applies only to text media in the Entity-Body; a bare CR or LF should not be substituted for CRLF within any of the HTTP control structures \\(such as header fields and multipart boundaries\\).") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-SYNTAX")
    nil
  end
  sensor("A server MUST NOT send a version to which it is not conformant.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-VERSION-CONFORMANT")
    nil
  end
  sensor("Applications sending Full-Request or Full-Response messages, as defined by this specification, must include an HTTP-Version of \"HTTP\\/1.0\".") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-VERSION-CONFORMANT")
    nil
  end
  sensor("An origin server with a clock \\(as defined in Section 5.6.7\\) MUST generate a Date header field in all 2xx \\(Successful\\), 3xx \\(Redirection\\), and 4xx \\(Client Error\\) responses, and MAY generate a Date header field in 1xx \\(Informational\\) and 5xx \\(Server Error\\) responses.") do |_state|
    RequirementSteps.verify!("HTTP-DATE-ORIGIN")
    nil
  end
  sensor("A server that generates a 206 response MUST generate the following header fields, in addition to those required in the subsections below, if the field would have been sent in a 200 \\(OK\\) response to the same request: Date, Cache-Control, ETag, Expires, Content-Location, and Vary.") do |_state|
    RequirementSteps.verify!("HTTP-DATE-ORIGIN")
    RequirementSteps.verify!("HTTP-RESPONSE-206-FIELDS")
    nil
  end
  sensor("However, since the date--as it is believed by the origin--is important for evaluating cached responses, origin servers should always include a Date header.") do |_state|
    RequirementSteps.verify!("HTTP-DATE-ORIGIN")
    nil
  end
  sensor("When a sender generates a field that contains one or more timestamps defined as HTTP-date, the sender MUST generate those timestamps in the IMF-fixdate format.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-DATE-FORMAT")
    nil
  end
  sensor("A sender MUST NOT generate additional whitespace in an HTTP-date beyond that specifically included as SP in the grammar.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-DATE-FORMAT")
    nil
  end
  sensor("HTTP\\/1.0 clients and servers that parse the date value should accept all three formats, though they must never generate the third \\(asctime\\) format.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-DATE-FORMAT")
    nil
  end
  sensor("All HTTP\\/1.0 date\\/time stamps must be represented in Universal Time \\(UT\\), also known as Greenwich Mean Time \\(GMT\\), without exception.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-DATE-FORMAT")
    nil
  end
  sensor("Date = HTTP-date An example is Date: Tue, 15 Nov 1994 08:12:31 GMT A sender that generates a Date header field SHOULD generate its field value as the best available approximation of the date and time of message generation.") do |_state|
    RequirementSteps.verify!("HTTP-DATE-ACCURATE")
    nil
  end
  sensor("In theory, the date should represent the moment just before the entity is generated.") do |_state|
    RequirementSteps.verify!("HTTP-DATE-ACCURATE")
    nil
  end
  sensor("This means that, aside from the well-known exception noted below, a sender MUST NOT generate multiple field lines with the same name in a message \\(whether in the headers or trailers\\) or append a field line when a field line of the same name already exists in the message, unless that field's definition allows multiple field line values to be recombined as a comma-separated list \\(i.e., at least one alternative of the field's definition allows a comma-separated list, such as an ABNF rule of #\\(values\\) defined in Section 5.6.1\\).") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-FIELD-NOT-REPEATED")
    nil
  end
  sensor("Multiple HTTP-header fields with the same field-name may be present in a message if and only if the entire field-value for that header field is defined as a comma-separated list [i.e., #\\(values\\)].") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-FIELD-NOT-REPEATED")
    nil
  end
  sensor("It SHOULD resolve any conflicts between header fields returned by the script and header fields that it would otherwise send itself.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-FIELD-NOT-REPEATED")
    nil
  end
  sensor("However, the |Sec-WebSocket-Extensions| header field MUST NOT appear more than once in an HTTP response.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-FIELD-NOT-REPEATED")
    nil
  end
  sensor("The |Sec-WebSocket-Accept| header MUST NOT appear more than once in an HTTP response.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-FIELD-NOT-REPEATED")
    nil
  end
  sensor("However, the |Sec-WebSocket-Protocol| header field MUST NOT appear more than once in an HTTP response.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-FIELD-NOT-REPEATED")
    nil
  end
  sensor("A sender MUST NOT send a Content-Length header field in any message that contains a Transfer-Encoding header field.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-NO-CONTENT-LENGTH-WITH-TE")
    nil
  end
  sensor("A sender MUST NOT apply the chunked transfer coding more than once to a message body \\(i.e., chunking an already chunked message is not allowed\\).") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-CHUNKED-ONCE")
    nil
  end
  sensor("If any transfer coding other than chunked is applied to a response's content, the sender MUST either apply chunked as the final transfer coding or terminate the message by closing the connection.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-TRANSFER-CODING-FINAL")
    nil
  end
  sensor("Since there is no way to distinguish a successfully completed, close-delimited response message from a partially received message interrupted by network failure, a server SHOULD generate encoding or length-delimited messages whenever possible.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-LENGTH-DELIMITED")
    nil
  end
  sensor("Aside from the cases defined above, in the absence of Transfer-Encoding, an origin server SHOULD send a Content-Length header field when the content size is known prior to sending the complete header section.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-CONTENT-LENGTH-KNOWN")
    nil
  end
  sensor("Content-Length = \"Content-Length\" \":\" 1*DIGIT An example is Content-Length: 3495 Applications should use this field to indicate the size of the Entity-Body to be transferred, regardless of the media type of the entity.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-CONTENT-LENGTH-KNOWN")
    nil
  end
  sensor("In HTTP, it should be used whenever the entity's length can be determined prior to being transferred.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-CONTENT-LENGTH-KNOWN")
    nil
  end
  sensor("Except when responding to a HEAD request, the server SHOULD send a representation containing an explanation of the error situation, and whether it is a temporary or permanent condition.") do |_state|
    RequirementSteps.verify!("HTTP-ERROR-RESPONSE-EXPLANATION")
    nil
  end
  sensor("The server SHOULD generate a representation for the 505 response that describes why that version is not supported and what other protocols are supported by that server.") do |_state|
    RequirementSteps.verify!("HTTP-ERROR-RESPONSE-EXPLANATION")
    nil
  end
  sensor("Except when responding to a HEAD request, the server should include an entity containing an explanation of the error situation, and whether it is a temporary or permanent condition.") do |_state|
    RequirementSteps.verify!("HTTP-ERROR-RESPONSE-EXPLANATION")
    nil
  end
  sensor("The response representations SHOULD include details explaining the condition, and MAY include a Retry-After header indicating how long to wait before making a new request.") do |_state|
    RequirementSteps.verify!("HTTP-ERROR-RESPONSE-EXPLANATION")
    nil
  end
  sensor("An example of the field is Content-Type: text\\/html; charset=ISO-8859-4 A sender that generates a message containing content SHOULD generate a Content-Type header field in that message unless the intended media type of the enclosed representation is unknown to the sender.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-CONTENT-TYPE")
    nil
  end
  sensor("Any HTTP\\/1.0 message containing an entity body should include a Content-Type header field defining the media type of that body.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-CONTENT-TYPE")
    nil
  end
  sensor("All other responses must include an entity body or a Content-Length header field defined with a value of zero \\(0\\).") do |_state|
    RequirementSteps.verify!("HTTP-1.0-RESPONSE-EMPTY-CONTENT-LENGTH")
    nil
  end
  sensor("In any production that uses the list construct, a sender MUST NOT generate empty list elements.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-LIST-NO-EMPTY-ELEMENT")
    nil
  end
  sensor("Therefore, where at least one element is required, at least one non-null element must be present.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-LIST-NO-EMPTY-ELEMENT")
    nil
  end
  sensor("For protocol elements where optional whitespace is preferred to improve readability, a sender SHOULD generate the optional whitespace as a single SP; otherwise, a sender SHOULD NOT generate optional whitespace except as needed to overwrite invalid or unwanted protocol elements during in-place message filtering.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-COMMON-FORM")
    nil
  end
  sensor("A sender SHOULD generate RWS as a single SP.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-COMMON-FORM")
    nil
  end
  sensor("A sender SHOULD NOT generate a quoted-pair in a comment except where necessary to quote parentheses [\"\\(\" and \"\\)\"] and backslash octets occurring within that comment.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-COMMON-FORM")
    nil
  end
  sensor("However, applications should attempt to follow \"common form\" when generating HTTP constructs, since there exist some implementations that fail to accept anything beyond the common forms.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-COMMON-FORM")
    nil
  end
  sensor("Servers SHOULD NOT send Set-Cookie headers that fail to conform to the following grammar: set-cookie-header = \"Set-Cookie:\" SP set-cookie-string set-cookie-string = cookie-pair *\\( \";\" SP cookie-av \\) cookie-pair = cookie-name \"=\" cookie-value cookie-name = token cookie-value = *cookie-octet \\/ \\( DQUOTE *cookie-octet DQUOTE \\) cookie-octet = %x21 \\/ %x23-2B \\/ %x2D-3A \\/ %x3C-5B \\/ %x5D-7E ; US-ASCII characters excluding CTLs, ; whitespace DQUOTE, comma, semicolon, ; and backslash token = <token, defined in [RFC2616], Section 2.2> cookie-av = expires-av \\/ max-age-av \\/ domain-av \\/ path-av \\/ secure-av \\/ httponly-av \\/ extension-av expires-av = \"Expires=\" sane-cookie-date sane-cookie-date = <rfc1123-date, defined in [RFC2616], Section 3.3.1> max-age-av = \"Max-Age=\" non-zero-digit *DIGIT ; In practice, both expires-av and max-age-av ; are limited to dates representable by the ; user agent.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-COMMON-FORM")
    nil
  end
  sensor("When a field aside from Connection is used to supply control information for or about the current connection, the sender MUST list the corresponding field name within the Connection header field.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-HOP-FIELD-LISTED")
    nil
  end
  sensor("The following is an example response to the above hypothetical request: HTTP\\/1.1 101 Switching Protocols Connection: upgrade Upgrade: websocket [.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-HOP-FIELD-LISTED")
    nil
  end
  sensor("This includes but is not limited to: * Proxy-Connection \\(Appendix C.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-CONNECTION-OPTION-HOP-ONLY")
    nil
  end
  sensor("An origin server MUST generate an Allow header field in a 405 \\(Method Not Allowed\\) response and MAY do so in any other response.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-405-ALLOW")
    nil
  end
  sensor("The origin server MUST generate an Allow header field in a 405 response containing a list of the target resource's currently supported methods.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-405-ALLOW")
    nil
  end
  sensor("WWW-Authenticate = #challenge A server generating a 401 \\(Unauthorized\\) response MUST send a WWW-Authenticate header field containing at least one challenge.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-401-CHALLENGE")
    nil
  end
  sensor("The server generating a 401 response MUST send a WWW-Authenticate header field \\(Section 11.6.1\\) containing at least one challenge applicable to the target resource.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-401-CHALLENGE")
    nil
  end
  sensor("The response must include a WWW-Authenticate header field \\(Section 10.16\\) containing a challenge applicable to the requested resource.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-401-CHALLENGE")
    nil
  end
  sensor("The WWW-Authenticate response-header field must be included in 401 \\(unauthorized\\) response messages.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-401-CHALLENGE")
    nil
  end
  sensor("This response must include a WWW-Authenticate header field containing at least one challenge applicable to the requested resource.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-401-CHALLENGE")
    nil
  end
  sensor("A server that sends a 426 \\(Upgrade Required\\) response MUST send an Upgrade header field to indicate the acceptable protocols, in order of descending preference.") do |_state|
    RequirementSteps.verify!("HTTP-UPGRADE-426")
    RequirementSteps.verify!("RACK-RESPONSE-DELIVERED")
    nil
  end
  sensor("The server MUST send an Upgrade header field in a 426 response to indicate the required protocol\\(s\\) \\(Section 7.8\\).") do |_state|
    RequirementSteps.verify!("HTTP-UPGRADE-426")
    RequirementSteps.verify!("RACK-RESPONSE-DELIVERED")
    nil
  end
  sensor("The 511 status SHOULD NOT be generated by origin servers; it is intended for use by intercepting proxies that are interposed as a means of controlling access to the network.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-511-NOT-GENERATED")
    nil
  end
  sensor("In the latter case, the response representation SHOULD specify which header field was too large.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-431-FIELD-NAMED")
    nil
  end
  sensor("Within a given message, a sender MUST NOT generate protocol elements or syntax alternatives that are only allowed to be generated by participants in other roles \\(i.e., a role that the sender does not have for that message\\).") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-ROLE-ELEMENTS")
    nil
  end
  sensor("An origin server MAY generate a Server header field in its responses.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-ROLE-ELEMENTS")
    nil
  end
  sensor("A server that sends a 101 \\(Switching Protocols\\) response MUST send an Upgrade header field to indicate the new protocol\\(s\\) to which the connection is being switched; if multiple protocol layers are being switched, the sender MUST list the protocols in layer-ascending order.") do |_state|
    RequirementSteps.verify!("HTTP-UPGRADE-101-HEADER")
    nil
  end
  sensor("The server MUST generate an Upgrade header field in the response that indicates which protocol\\(s\\) will be in effect after this response.") do |_state|
    RequirementSteps.verify!("HTTP-UPGRADE-101-HEADER")
    nil
  end
  sensor("A server MUST NOT switch to a protocol that was not indicated by the client in the corresponding request's Upgrade header field.") do |_state|
    RequirementSteps.verify!("HTTP-UPGRADE-ONLY-OFFERED")
    nil
  end
  sensor("If a server receives both an Upgrade and an Expect header field with the \"100-continue\" expectation \\(Section 10.1.1\\), the server MUST send a 100 \\(Continue\\) response before sending a 101 \\(Switching Protocols\\) response.") do |_state|
    RequirementSteps.verify!("HTTP-UPGRADE-EXPECT-CONTINUE")
    nil
  end
  sensor("A server MUST NOT respond with any extension not requested by the client.") do |_state|
    RequirementSteps.verify!("HTTP-WEBSOCKET-EXTENSIONS-REQUESTED")
    nil
  end
  sensor("Extensions not listed by the client MUST NOT be listed.") do |_state|
    RequirementSteps.verify!("HTTP-WEBSOCKET-EXTENSIONS-REQUESTED")
    nil
  end
  sensor("A sender MUST NOT generate a trailer field unless the sender knows the corresponding header field name's definition permits the field to be sent in trailers.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-TRAILER-FIELDS")
    nil
  end
  sensor("A sender that intends to generate one or more trailer fields in a message SHOULD generate a Trailer header field in the header section of that message to indicate which fields might be present in the trailers.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-TRAILER-DECLARED")
    nil
  end
  sensor("Header fields contained in the response should only include information which is relevant to cache managers or which may have changed independently of the entity's Last-Modified date.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-304-NO-ADDED-METADATA")
    nil
  end
  sensor("A server MAY send a Content-Length header field in a 304 \\(Not Modified\\) response to a conditional GET request \\(Section 15.4.5\\); a server MUST NOT send Content-Length in such a response unless its field value equals the decimal number of octets that would have been sent in the content of a 200 \\(OK\\) response to the same request.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-CONTENT-LENGTH-304")
    nil
  end
  sensor("The server generating a 304 response MUST generate any of the following header fields that would have been sent in a 200 \\(OK\\) response to the same request: * Content-Location, Date, ETag, and Vary * Cache-Control and Expires \\(see [CACHING]\\) Since the goal of a 304 response is to minimize information transfer when the recipient already has one or more cached representations, a sender SHOULD NOT generate representation metadata other than the above listed fields unless said metadata exists for the purpose of guiding cache updates \\(e.g., Last-Modified might be useful if the response does not have an ETag field\\).") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-304-FIELDS")
    nil
  end
  sensor("The server SHOULD send the same header fields in response to a HEAD request as it would have sent if the request method had been GET.") do |_state|
    RequirementSteps.verify!("HTTP-HEAD-SAME-FIELDS")
    nil
  end
  sensor("However, a server MAY omit header fields for which a value is determined only while generating the content.") do |_state|
    RequirementSteps.verify!("HTTP-HEAD-SAME-FIELDS")
    nil
  end
  sensor("Transfer-Encoding MAY be sent in a response to a HEAD request or in a 304 \\(Not Modified\\) response \\(Section 15.4.5 of [HTTP]\\) to a GET request, neither of which includes a message body, to indicate that the origin server would have applied a transfer coding to the message body if the request had been an unconditional GET.") do |_state|
    RequirementSteps.verify!("HTTP-HEAD-SAME-FIELDS")
    nil
  end
  sensor("The metainformation contained in the HTTP headers in response to a HEAD request should be identical to the information sent in response to a GET request.") do |_state|
    RequirementSteps.verify!("HTTP-HEAD-SAME-FIELDS")
    nil
  end
  sensor("HTTP implementations SHOULD support persistent connections.") do |_state|
    RequirementSteps.verify!("HTTP-PERSISTENT-CONNECTIONS")
    nil
  end
  sensor("A server SHOULD sustain persistent connections, when possible, and allow the underlying transport's flow-control mechanisms to resolve temporary overloads rather than terminate connections with the expectation that clients will retry.") do |_state|
    RequirementSteps.verify!("HTTP-PERSISTENT-CONNECTIONS")
    nil
  end
  sensor("* A server that responds with a final status code before reading the entire request content SHOULD indicate whether it intends to close the connection \\(e.g., see Section 9.6 of [HTTP\\/1.1]\\) or continue reading the request content.") do |_state|
    RequirementSteps.verify!("HTTP-CLOSE-ANNOUNCED")
    nil
  end
  sensor("A sender SHOULD send a Connection header field \\(Section 7.6.1 of [HTTP]\\) containing the \"close\" connection option when it intends to close a connection.") do |_state|
    RequirementSteps.verify!("HTTP-CLOSE-ANNOUNCED")
    RequirementSteps.verify!("HTTP-RESPONSE-408-CLOSE")
    nil
  end
  sensor("A server that sends a \"close\" connection option MUST initiate closure of the connection \\(see below\\) after it sends the response containing the \"close\" connection option.") do |_state|
    RequirementSteps.verify!("HTTP-CLOSE-AFTER-CLOSE-SENT")
    nil
  end
  sensor("Implementations SHOULD constantly monitor open connections for a received closure signal and respond to it as appropriate, since prompt closure of both sides of a connection enables allocated system resources to be reclaimed.") do |_state|
    RequirementSteps.verify!("HTTP-CLIENT-CLOSE-HONORED")
    nil
  end
  sensor("Note: If the client is sending data, server implementations on TCP should be careful to ensure that the client acknowledges receipt of the packet\\(s\\) containing the response prior to closing the input connection.") do |_state|
    RequirementSteps.verify!("HTTP-LINGERING-CLOSE")
    nil
  end
  sensor("* A server MAY omit sending a 100 \\(Continue\\) response if it has already received some or all of the content for the corresponding request, or if the framing indicates that there is no content.") do |_state|
    RequirementSteps.verify!("HTTP-EXPECT-CONTINUE")
    nil
  end
  sensor("* A server that sends a 100 \\(Continue\\) response MUST ultimately send a final status code, once it receives and processes the request content, unless the connection is closed prematurely.") do |_state|
    RequirementSteps.verify!("HTTP-EXPECT-CONTINUE")
    RequirementSteps.verify!("RACK-RESPONSE-DELIVERED")
    nil
  end
  sensor("Upon receiving an HTTP\\/1.1 \\(or later\\) request that has a method, target URI, and complete header section that contains a 100-continue expectation and an indication that request content will follow, an origin server MUST send either: * an immediate response with a final status code, if that status can be determined by examining just the method, target URI, and header fields, or * an immediate 100 \\(Continue\\) response to encourage the client to send the request content.") do |_state|
    RequirementSteps.verify!("HTTP-EXPECT-CONTINUE")
    nil
  end
  sensor("The origin server MUST NOT wait for the content before sending the 100 \\(Continue\\) response.") do |_state|
    RequirementSteps.verify!("HTTP-EXPECT-CONTINUE")
    nil
  end
  sensor("If there is no Host header field or if its field value is empty or invalid, the target URI's authority component is empty.") do |_state|
    RequirementSteps.verify!("HTTP-EMPTY-AUTHORITY")
    nil
  end
  sensor("If the target URI's authority component is empty and its URI scheme requires a non-empty authority \\(as is the case for \"http\" and \"https\"\\), the server can reject the request or determine whether a configured default applies that is consistent with the incoming connection's context.") do |_state|
    RequirementSteps.verify!("HTTP-EMPTY-AUTHORITY")
    nil
  end
  sensor("For example, the following three URIs are equivalent: http:\\/\\/example.com:80\\/~smith\\/home.html http:\\/\\/EXAMPLE.com\\/%7Esmith\\/home.html http:\\/\\/EXAMPLE.com:\\/%7esmith\\/home.html Two HTTP URIs that are equivalent after normalization \\(using any method\\) can be assumed to identify the same resource, and any HTTP component MAY perform normalization.") do |_state|
    RequirementSteps.verify!("HTTP-URI-NORMALIZATION")
    nil
  end
  sensor("Implementations may use logic based on the definitions provided by this specification to reduce the probability of false negatives.") do |_state|
    RequirementSteps.verify!("HTTP-URI-NORMALIZATION")
    nil
  end
  sensor("For all URIs, the hexadecimal digits within a percent-encoding triplet \\(e.g., \"%3a\" versus \"%3A\"\\) are case-insensitive and therefore should be normalized to use uppercase letters for the digits A-F.") do |_state|
    RequirementSteps.verify!("HTTP-URI-NORMALIZATION")
    nil
  end
  sensor("These URIs should be normalized by decoding any percent-encoded octet that corresponds to an unreserved character, as described in Section 2.3.") do |_state|
    RequirementSteps.verify!("HTTP-URI-NORMALIZATION")
    nil
  end
  sensor("URI normalizers should remove dot-segments by applying the remove_dot_segments algorithm to the path, as described in Section 5.2.4.") do |_state|
    RequirementSteps.verify!("HTTP-URI-NORMALIZATION")
    nil
  end
  sensor("Likewise, an explicit \":port\", for which the port is empty or the default for the scheme, is equivalent to one where the port and its \":\" delimiter are elided and thus should be removed by scheme-based normalization.") do |_state|
    RequirementSteps.verify!("HTTP-URI-NORMALIZATION")
    nil
  end
  sensor("Although host is case-insensitive, producers and normalizers should use lowercase for registered names and hexadecimal addresses for the sake of uniformity, while only using uppercase letters for percent-encodings.") do |_state|
    RequirementSteps.verify!("HTTP-URI-NORMALIZATION")
    nil
  end
  sensor("URI producers and normalizers should omit the port component and its \":\" delimiter if port is empty or if its value would be the same as that of the scheme's default.") do |_state|
    RequirementSteps.verify!("HTTP-URI-NORMALIZATION")
    nil
  end
  sensor("Origin servers SHOULD NOT fold multiple Set-Cookie header fields into a single header field.") do |_state|
    RequirementSteps.verify!("HTTP-SET-COOKIE-NOT-FOLDED")
    nil
  end
  sensor("The absence of such a field is equivalent to the null value \\(meaning that if the server does not wish to agree to one of the suggested subprotocols, it MUST NOT send back a |Sec-WebSocket-Protocol| header field in its response\\).") do |_state|
    RequirementSteps.verify!("HTTP-WEBSOCKET-SUBPROTOCOL-NOT-ADDED")
    nil
  end
  sensor("When an origin server receives a request that selects a representation and that request includes an If-Match header field, the origin server MUST evaluate the If-Match condition per Section 13.2 prior to performing the method.") do |_state|
    RequirementSteps.verify!("HTTP-PRECONDITION-FIELDS-DELIVERED")
    nil
  end
  sensor("When an origin server receives a request that selects a representation and that request includes an If-None-Match header field, the origin server MUST evaluate the If-None-Match condition per Section 13.2 prior to performing the method.") do |_state|
    RequirementSteps.verify!("HTTP-PRECONDITION-FIELDS-DELIVERED")
    nil
  end
  sensor("When an origin server receives a request that selects a representation and that request includes an If-Unmodified-Since header field without an If-Match header field, the origin server MUST evaluate the If-Unmodified-Since condition per Section 13.2 prior to performing the method.") do |_state|
    RequirementSteps.verify!("HTTP-PRECONDITION-FIELDS-DELIVERED")
    nil
  end
  sensor("A server that receives an If-Range header field on a Range request MUST evaluate the condition per Section 13.2 prior to performing the method.") do |_state|
    RequirementSteps.verify!("HTTP-PRECONDITION-FIELDS-DELIVERED")
    nil
  end
  sensor("The HTTP request method, such as \"GET\" or \"POST\".") do |_state|
    RequirementSteps.verify!("RACK-ENV-REQUEST-METHOD")
    RequirementSteps.verify!("RACK-METHOD-FAITHFUL")
    nil
  end
  sensor("The request method is case-sensitive.") do |_state|
    RequirementSteps.verify!("RACK-ENV-REQUEST-METHOD")
    RequirementSteps.verify!("RACK-METHOD-FAITHFUL")
    nil
  end
  sensor("The environment is required to include these variables, adopted from The Common Gateway Interface \\(CGI\\), except when they'd be empty, but see below.") do |_state|
    RequirementSteps.verify!("RACK-ENV-REQUEST-METHOD")
    RequirementSteps.verify!("RACK-ENV-SCRIPT-NAME")
    RequirementSteps.verify!("RACK-SERVER-NAME")
    RequirementSteps.verify!("RACK-SERVER-PORT")
    RequirementSteps.verify!("RACK-ENV-CONTENT-LENGTH-PRESENCE")
    nil
  end
  sensor("A recipient MUST interpret a received protocol element according to the semantics defined for it by this specification, including extensions to this specification, unless the recipient has determined \\(through experience or configuration\\) that the sender incorrectly implements what is implied by those semantics.") do |_state|
    RequirementSteps.verify!("RACK-ENV-REQUEST-METHOD")
    RequirementSteps.verify!("RACK-ENV-PATH-INFO")
    RequirementSteps.verify!("RACK-ENV-QUERY-STRING")
    RequirementSteps.verify!("RACK-ENV-SERVER-PROTOCOL")
    RequirementSteps.verify!("RACK-ENV-HTTP-FIELDS")
    RequirementSteps.verify!("RACK-ENV-CONTENT-FIELDS")
    RequirementSteps.verify!("RACK-INPUT-BODY")
    nil
  end
  sensor("However, an origin server MUST NOT use such context information to alter the request semantics.") do |_state|
    RequirementSteps.verify!("RACK-ENV-REQUEST-METHOD")
    RequirementSteps.verify!("RACK-ENV-PATH-INFO")
    RequirementSteps.verify!("RACK-ENV-QUERY-STRING")
    nil
  end
  sensor("The server MUST perform translations and protocol conversions on the client request data required by this specification.") do |_state|
    RequirementSteps.verify!("RACK-ENV-REQUEST-METHOD")
    RequirementSteps.verify!("RACK-ENV-PATH-INFO")
    RequirementSteps.verify!("RACK-ENV-QUERY-STRING")
    RequirementSteps.verify!("RACK-ENV-SERVER-PROTOCOL")
    RequirementSteps.verify!("RACK-ENV-HTTP-FIELDS")
    RequirementSteps.verify!("RACK-ENV-CONTENT-FIELDS")
    RequirementSteps.verify!("RACK-ENV-NO-HTTP-CONTENT")
    RequirementSteps.verify!("RACK-INPUT-BODY")
    nil
  end
  sensor("Meta-variable values MUST be considered case-sensitive except as noted otherwise.") do |_state|
    RequirementSteps.verify!("RACK-ENV-REQUEST-METHOD")
    RequirementSteps.verify!("RACK-ENV-PATH-INFO")
    RequirementSteps.verify!("RACK-ENV-QUERY-STRING")
    RequirementSteps.verify!("RACK-ENV-SERVER-PROTOCOL")
    RequirementSteps.verify!("RACK-ENV-HTTP-FIELDS")
    RequirementSteps.verify!("RACK-ENV-CONTENT-FIELDS")
    nil
  end
  sensor("The representation of the characters in the meta-variables is system-defined; the server MUST convert values to that representation.") do |_state|
    RequirementSteps.verify!("RACK-ENV-REQUEST-METHOD")
    RequirementSteps.verify!("RACK-ENV-PATH-INFO")
    RequirementSteps.verify!("RACK-ENV-QUERY-STRING")
    RequirementSteps.verify!("RACK-ENV-SERVER-PROTOCOL")
    RequirementSteps.verify!("RACK-ENV-HTTP-FIELDS")
    RequirementSteps.verify!("RACK-ENV-CONTENT-FIELDS")
    nil
  end
  sensor("The REQUEST_METHOD meta-variable MUST be set to the method which should be used by the script to process the request, as described in section 4.3.") do |_state|
    RequirementSteps.verify!("RACK-ENV-REQUEST-METHOD")
    RequirementSteps.verify!("RACK-METHOD-FAITHFUL")
    nil
  end
  sensor("The initial portion of the request URL's path that corresponds to the application object, so that the application knows its virtual location.") do |_state|
    RequirementSteps.verify!("RACK-ENV-SCRIPT-NAME")
    nil
  end
  sensor("In addition, SCRIPT_NAME MUST not be \\/, but instead be empty, and one of SCRIPT_NAME or PATH_INFO must be set, e.g. PATH_INFO can be \\/ if SCRIPT_NAME is empty.") do |_state|
    RequirementSteps.verify!("RACK-ENV-SCRIPT-NAME")
    nil
  end
  sensor("MAY preserve the URI in the particular client request; or 2.") do |_state|
    RequirementSteps.verify!("RACK-ENV-SCRIPT-NAME")
    RequirementSteps.verify!("RACK-ENV-PATH-INFO")
    nil
  end
  sensor("This MUST have the property that if the client had accessed this URI instead, then the script would have been executed with the same values for the SCRIPT_NAME, PATH_INFO and QUERY_STRING meta-variables.") do |_state|
    RequirementSteps.verify!("RACK-ENV-SCRIPT-NAME")
    RequirementSteps.verify!("RACK-ENV-PATH-INFO")
    RequirementSteps.verify!("RACK-ENV-QUERY-STRING")
    nil
  end
  sensor("The SCRIPT_NAME variable MUST be set to a URI path \\(not URL-encoded\\) which could identify the CGI script \\(rather than the script's output\\).") do |_state|
    RequirementSteps.verify!("RACK-ENV-SCRIPT-NAME")
    nil
  end
  sensor("If non-empty, the string must start with \\/, but should not end with \\/.") do |_state|
    RequirementSteps.verify!("RACK-ENV-SCRIPT-NAME")
    nil
  end
  sensor("The remainder of the request URL's \"path\", designating the virtual \"location\" of the request's target within the application.") do |_state|
    RequirementSteps.verify!("RACK-ENV-PATH-INFO")
    nil
  end
  sensor("Otherwise, PATH_INFO must start with a \\/ and must not include a fragment part starting with # \\(origin-form\\).") do |_state|
    RequirementSteps.verify!("RACK-ENV-PATH-INFO")
    RequirementSteps.verify!("RACK-PATH-INFO-FORM")
    nil
  end
  sensor("The Request-URI is transmitted as an encoded string, where some characters may be escaped using the \"% HEX HEX\" encoding defined by RFC 1738 [4].") do |_state|
    RequirementSteps.verify!("RACK-ENV-PATH-INFO")
    RequirementSteps.verify!("RACK-APP-INVOKED-ONCE")
    nil
  end
  sensor("In any particular context, a sub-set of these characters will be reserved; the other characters from this set MUST NOT be encoded when a string is URL-encoded in that context.") do |_state|
    RequirementSteps.verify!("RACK-ENV-PATH-INFO")
    RequirementSteps.verify!("RACK-ENV-QUERY-STRING")
    nil
  end
  sensor("PATH_INFO = \"\" | \\( \"\\/\" path \\) path = lsegment *\\( \"\\/\" lsegment \\) lsegment = *lchar lchar = <any TEXT or CTL except \"\\/\"> The value is considered case-sensitive and the server MUST preserve the case of the path as presented in the request URI.") do |_state|
    RequirementSteps.verify!("RACK-ENV-PATH-INFO")
    nil
  end
  sensor("If a reserved character is found in a URI component and no delimiting role is known for that character, then it must be interpreted as representing the data octet corresponding to that character's encoding in US-ASCII.") do |_state|
    RequirementSteps.verify!("RACK-ENV-PATH-INFO")
    RequirementSteps.verify!("RACK-ENV-QUERY-STRING")
    RequirementSteps.verify!("RACK-APP-INVOKED-ONCE")
    nil
  end
  sensor("When a URI is dereferenced, the components and subcomponents significant to the scheme-specific dereferencing process \\(if any\\) must be parsed and separated before the percent-encoded octets within those components can be safely decoded, as otherwise the data may be mistaken for component delimiters.") do |_state|
    RequirementSteps.verify!("RACK-ENV-PATH-INFO")
    RequirementSteps.verify!("RACK-ENV-QUERY-STRING")
    nil
  end
  sensor("Implementations must not percent-encode or decode the same string more than once, as decoding an already decoded string might lead to misinterpreting a percent data octet as the beginning of a percent-encoding, or vice versa in the case of percent-encoding an already percent-encoded string.") do |_state|
    RequirementSteps.verify!("RACK-ENV-PATH-INFO")
    RequirementSteps.verify!("RACK-ENV-QUERY-STRING")
    nil
  end
  sensor("Applications must split the URI into its components and subcomponents prior to decoding the octets, as otherwise the decoded octets might be mistaken for delimiters.") do |_state|
    RequirementSteps.verify!("RACK-ENV-PATH-INFO")
    RequirementSteps.verify!("RACK-ENV-QUERY-STRING")
    nil
  end
  sensor("CONNECT and OPTIONS requests must not have PATH_INFO set to a URI \\(absolute-form\\).") do |_state|
    RequirementSteps.verify!("RACK-ENV-PATH-INFO")
    nil
  end
  sensor("The portion of the request URL that follows the ?") do |_state|
    RequirementSteps.verify!("RACK-ENV-QUERY-STRING")
    nil
  end
  sensor("The query component is indicated by the first question mark \\(\"?\"\\) character and terminated by a number sign \\(\"#\"\\) character or by the end of the URI.") do |_state|
    RequirementSteps.verify!("RACK-ENV-QUERY-STRING")
    RequirementSteps.verify!("RACK-PATH-INFO-FORM")
    nil
  end
  sensor("The server MUST set this variable; if the Script-URI does not include a query component, the QUERY_STRING MUST be defined as an empty string \\(\"\"\\).") do |_state|
    RequirementSteps.verify!("RACK-ENV-QUERY-STRING")
    nil
  end
  sensor("The HTTP version used for the request.") do |_state|
    RequirementSteps.verify!("RACK-ENV-SERVER-PROTOCOL")
    nil
  end
  sensor("The SERVER_PROTOCOL variable MUST be set to the name and version of the application protocol used for this CGI request.") do |_state|
    RequirementSteps.verify!("RACK-ENV-SERVER-PROTOCOL")
    nil
  end
  sensor("A well-known value for SERVER_PROTOCOL which the server MAY use is \"INCLUDED\", which signals that the current document is being included as part of a composite document, rather than being the direct target of the client request.") do |_state|
    RequirementSteps.verify!("RACK-ENV-SERVER-PROTOCOL")
    nil
  end
  sensor("Unless specified above, the environment can contain any number of additional headers, each starting with HTTP_.") do |_state|
    RequirementSteps.verify!("RACK-ENV-HTTP-FIELDS")
    nil
  end
  sensor("If multiple header fields with the same field-name are received then the server MUST rewrite them as a single value having the same semantics.") do |_state|
    RequirementSteps.verify!("RACK-ENV-HTTP-FIELDS")
    RequirementSteps.verify!("RACK-FIELD-REPEATED-SINGLETON")
    nil
  end
  sensor("The field line value does not include that leading or trailing whitespace: OWS occurring before the first non-whitespace octet of the field line value, or after the last non-whitespace octet of the field line value, is excluded by parsers when extracting the field line value from a field line.") do |_state|
    RequirementSteps.verify!("RACK-ENV-HTTP-FIELDS")
    nil
  end
  sensor("A recipient MAY combine multiple field lines within a field section that have the same field name into one field line, without changing the semantics of the message, by appending each subsequent field line value to the initial field line value in order, separated by a comma \\(\",\"\\) and optional whitespace \\(OWS, defined in Section 5.6.3\\).") do |_state|
    RequirementSteps.verify!("RACK-ENV-HTTP-FIELDS")
    RequirementSteps.verify!("RACK-RESPONSE-ARRAY-HEADERS")
    nil
  end
  sensor("A recipient SHOULD treat other allowed octets in field content \\(i.e., obs-text\\) as opaque data.") do |_state|
    RequirementSteps.verify!("RACK-ENV-HTTP-FIELDS")
    RequirementSteps.verify!("RACK-APP-INVOKED-ONCE")
    nil
  end
  sensor("A recipient MAY ignore a Max-Forwards header field received with any other request methods.") do |_state|
    RequirementSteps.verify!("RACK-ENV-HTTP-FIELDS")
    RequirementSteps.verify!("RACK-APP-INVOKED-ONCE")
    nil
  end
  sensor("A server MAY ignore a received Upgrade header field if it wishes to continue using the current protocol on that connection.") do |_state|
    RequirementSteps.verify!("RACK-ENV-HTTP-FIELDS")
    RequirementSteps.verify!("RACK-APP-INVOKED-ONCE")
    RequirementSteps.verify!("RACK-RESPONSE-DELIVERED")
    nil
  end
  sensor("Since there is no predefined limit to the length of content, recipients MUST anticipate potentially large decimal numerals and prevent parsing errors due to integer conversion overflows.") do |_state|
    RequirementSteps.verify!("RACK-ENV-HTTP-FIELDS")
    RequirementSteps.verify!("RACK-APP-INVOKED-ONCE")
    RequirementSteps.verify!("RACK-RESPONSE-DELIVERED")
    nil
  end
  sensor("Words of *TEXT may contain octets from character sets other than US-ASCII.") do |_state|
    RequirementSteps.verify!("RACK-ENV-HTTP-FIELDS")
    RequirementSteps.verify!("RACK-APP-INVOKED-ONCE")
    nil
  end
  sensor("It must be possible to combine the multiple header fields into one \"field-name: field-value\" pair, without changing the semantics of the message, by appending each subsequent field-value to the first, each separated by a comma.") do |_state|
    RequirementSteps.verify!("RACK-ENV-HTTP-FIELDS")
    nil
  end
  sensor("It is not possible to specify a pragma for a specific recipient; however, any pragma directive not relevant to a recipient should be ignored by that recipient.") do |_state|
    RequirementSteps.verify!("RACK-ENV-HTTP-FIELDS")
    RequirementSteps.verify!("RACK-APP-INVOKED-ONCE")
    nil
  end
  sensor("The server MAY also function in a 'non-transparent' manner, modifying the request or response in order to provide some additional service, such as media type transformation or protocol reduction.") do |_state|
    RequirementSteps.verify!("RACK-ENV-HTTP-FIELDS")
    RequirementSteps.verify!("RACK-RESPONSE-DELIVERED")
    RequirementSteps.verify!("RACK-INPUT-BODY")
    nil
  end
  sensor("The server SHOULD set meta-variables specific to the protocol and scheme for the request.") do |_state|
    RequirementSteps.verify!("RACK-ENV-HTTP-FIELDS")
    RequirementSteps.verify!("RACK-ENV-HTTP-CORRESPONDENCE")
    nil
  end
  sensor("Note that like other HTTP header fields, this header field MAY be split or combined across multiple lines.") do |_state|
    RequirementSteps.verify!("RACK-ENV-HTTP-FIELDS")
    RequirementSteps.verify!("RACK-APP-INVOKED-ONCE")
    nil
  end
  sensor("The |Sec-WebSocket-Extensions| header field MAY appear multiple times in an HTTP request \\(which is logically the same as a single |Sec-WebSocket-Extensions| header field that contains all values.") do |_state|
    RequirementSteps.verify!("RACK-ENV-HTTP-FIELDS")
    RequirementSteps.verify!("RACK-APP-INVOKED-ONCE")
    nil
  end
  sensor("The |Sec-WebSocket-Protocol| header field MAY appear multiple times in an HTTP request \\(which is logically the same as a single |Sec-WebSocket-Protocol| header field that contains all values\\).") do |_state|
    RequirementSteps.verify!("RACK-ENV-HTTP-FIELDS")
    RequirementSteps.verify!("RACK-APP-INVOKED-ONCE")
    nil
  end
  sensor("If there is an unprocessed cookie in the cookie-list, output the characters %x3B and %x20 \\(\"; \"\\).") do |_state|
    RequirementSteps.verify!("RACK-ENV-HTTP-FIELDS")
    nil
  end
  sensor("Instead, the keys CONTENT_TYPE and CONTENT_LENGTH must be used.") do |_state|
    RequirementSteps.verify!("RACK-ENV-CONTENT-FIELDS")
    nil
  end
  sensor("The length of the request body, if any.") do |_state|
    RequirementSteps.verify!("RACK-ENV-CONTENT-FIELDS")
    nil
  end
  sensor("The server MUST set this meta-variable if an HTTP Content-Type field is present in the client request header.") do |_state|
    RequirementSteps.verify!("RACK-ENV-CONTENT-FIELDS")
    nil
  end
  sensor("If the server receives a request with an attached entity but no Content-Type header field, it MAY attempt to determine the correct content type, otherwise it should omit this meta-variable.") do |_state|
    RequirementSteps.verify!("RACK-ENV-CONTENT-FIELDS")
    nil
  end
  sensor("Any recipient along the request\\/response chain MAY decode the received transfer coding\\(s\\) or apply additional transfer coding\\(s\\) to the message body, assuming that corresponding changes are made to the Transfer-Encoding field value.") do |_state|
    RequirementSteps.verify!("RACK-ENV-CONTENT-FIELDS")
    RequirementSteps.verify!("RACK-INPUT-BODY")
    nil
  end
  sensor("The type\\/subtype MAY be followed by semicolon-delimited parameters \\(Section 5.6.6\\) in the form of name\\/value pairs.") do |_state|
    RequirementSteps.verify!("RACK-ENV-CONTENT-FIELDS")
    RequirementSteps.verify!("RACK-APP-INVOKED-ONCE")
    nil
  end
  sensor("HTTP uses Internet Media Types [13] in the Content-Type header field \\(Section 10.5\\) in order to provide open and extensible data typing.") do |_state|
    RequirementSteps.verify!("RACK-ENV-CONTENT-FIELDS")
    RequirementSteps.verify!("RACK-APP-INVOKED-ONCE")
    nil
  end
  sensor("The server MUST make at least that many bytes available for the script to read.") do |_state|
    RequirementSteps.verify!("RACK-ENV-CONTENT-FIELDS")
    RequirementSteps.verify!("RACK-INPUT-BODY")
    nil
  end
  sensor("For compatibility with the CGI specifiction, the environment must not contain the keys HTTP_CONTENT_TYPE or HTTP_CONTENT_LENGTH.") do |_state|
    RequirementSteps.verify!("RACK-ENV-NO-HTTP-CONTENT")
    nil
  end
  sensor("The presence or absence of these variables should correspond with the presence or absence of the appropriate HTTP header in the request, and those headers have no specific interpretation or validation by the Rack specification.") do |_state|
    RequirementSteps.verify!("RACK-ENV-HTTP-CORRESPONDENCE")
    nil
  end
  sensor("Other recipients SHOULD ignore unrecognized header and trailer fields.") do |_state|
    RequirementSteps.verify!("RACK-ENV-HTTP-CORRESPONDENCE")
    RequirementSteps.verify!("RACK-APP-INVOKED-ONCE")
    RequirementSteps.verify!("RACK-INPUT-BODY")
    nil
  end
  sensor("Unrecognized header fields should be ignored by the recipient and forwarded by proxies.") do |_state|
    RequirementSteps.verify!("RACK-ENV-HTTP-CORRESPONDENCE")
    RequirementSteps.verify!("RACK-APP-INVOKED-ONCE")
    nil
  end
  sensor("A Rack application is a Ruby object that responds to call.") do |_state|
    RequirementSteps.verify!("RACK-APP-INVOKED-ONCE")
    nil
  end
  sensor("Requirements for servers: * A server that receives a 100-continue expectation in an HTTP\\/1.0 request MUST ignore that expectation.") do |_state|
    RequirementSteps.verify!("RACK-APP-INVOKED-ONCE")
    RequirementSteps.verify!("RACK-INPUT-BODY")
    nil
  end
  sensor("A recipient MUST be able to parse the chunked transfer coding \\(Section 7.1\\) because it plays a crucial role in framing messages when the content size is not known in advance.") do |_state|
    RequirementSteps.verify!("RACK-APP-INVOKED-ONCE")
    RequirementSteps.verify!("RACK-INPUT-BODY")
    nil
  end
  sensor("The chunked transfer coding wraps content in order to transfer it as a series of chunks, each with its own size indicator, followed by an OPTIONAL trailer section containing trailer fields.") do |_state|
    RequirementSteps.verify!("RACK-APP-INVOKED-ONCE")
    RequirementSteps.verify!("RACK-INPUT-BODY")
    nil
  end
  sensor("HTTP applications must accept CRLF, bare CR, and bare LF as being representative of a line break in text media received via HTTP.") do |_state|
    RequirementSteps.verify!("RACK-APP-INVOKED-ONCE")
    RequirementSteps.verify!("RACK-INPUT-BODY")
    nil
  end
  sensor("Closing the connection cannot be used to indicate the end of a request body, since it leaves no possibility for the server to send back a response.") do |_state|
    RequirementSteps.verify!("RACK-APP-INVOKED-ONCE")
    RequirementSteps.verify!("RACK-INPUT-BODY")
    nil
  end
  sensor("If an If-Modified-Since header field is included with a HEAD request, it should be ignored.") do |_state|
    RequirementSteps.verify!("RACK-APP-INVOKED-ONCE")
    RequirementSteps.verify!("RACK-RESPONSE-DELIVERED")
    nil
  end
  sensor("The Allow header field is not permitted in a request using the POST method, and thus should be ignored if it is received as part of a POST entity.") do |_state|
    RequirementSteps.verify!("RACK-APP-INVOKED-ONCE")
    RequirementSteps.verify!("RACK-INPUT-BODY")
    nil
  end
  sensor("Outgoing HTTP responses are generated from the response tuple generated by the application.") do |_state|
    RequirementSteps.verify!("RACK-RESPONSE-DELIVERED")
    nil
  end
  sensor("Content-Encoding = #content-coding An example of its use is Content-Encoding: gzip If one or more encodings have been applied to a representation, the sender that applied the encodings MUST generate a Content-Encoding header field that lists the content codings in the order in which they were applied.") do |_state|
    RequirementSteps.verify!("RACK-RESPONSE-DELIVERED")
    nil
  end
  sensor("The server MAY remove any such header fields returned by the client.") do |_state|
    RequirementSteps.verify!("RACK-RESPONSE-DELIVERED")
    nil
  end
  sensor("The server MAY ignore \\(and delete\\) any unrecognised header fields with names beginning \"X-CGI-\" that are received from the script.") do |_state|
    RequirementSteps.verify!("RACK-RESPONSE-DELIVERED")
    nil
  end
  sensor("The server MUST translate the header data from the CGI header syntax to the HTTP header syntax if these differ.") do |_state|
    RequirementSteps.verify!("RACK-RESPONSE-DELIVERED")
    nil
  end
  sensor("The server MUST read all the data provided by the script, until the script signals the end of the message-body by way of an end-of-file condition.") do |_state|
    RequirementSteps.verify!("RACK-RESPONSE-DELIVERED")
    nil
  end
  sensor("The server MAY decide that some methods are not appropriate or permitted for a script, and may handle the methods itself or return an error to the client.") do |_state|
    RequirementSteps.verify!("RACK-METHOD-FAITHFUL")
    nil
  end
  sensor("All other methods are OPTIONAL.") do |_state|
    RequirementSteps.verify!("RACK-METHOD-FAITHFUL")
    nil
  end
  sensor("An origin server MAY accept a CONNECT request, but most origin servers do not implement CONNECT.") do |_state|
    RequirementSteps.verify!("RACK-METHOD-FAITHFUL")
    nil
  end
  sensor("The \"asterisk-form\" of request-target is only used for a server-wide OPTIONS request \\(Section 9.3.7 of [HTTP]\\).") do |_state|
    RequirementSteps.verify!("RACK-OPTIONS-ASTERISK")
    nil
  end
  sensor("Only OPTIONS requests may have PATH_INFO set to * \\(asterisk-form\\).") do |_state|
    RequirementSteps.verify!("RACK-OPTIONS-ASTERISK")
    nil
  end
  sensor("a sender MUST NOT generate multiple field lines with the same name in a message \\(whether in the headers or trailers\\) or append a field line when a field line of the same name already exists in the message, unless that field's definition allows multiple field line values to be recombined as a comma-separated list") do |_state|
    RequirementSteps.verify!("RACK-FIELD-REPEATED-SINGLETON")
    nil
  end
  sensor("The |Sec-WebSocket-Key| header field MUST NOT appear more than once in an HTTP request.") do |_state|
    RequirementSteps.verify!("RACK-FIELD-REPEATED-SINGLETON")
    nil
  end
  sensor("However, the |Sec-WebSocket-Version| header field MUST NOT appear more than once in an HTTP request.") do |_state|
    RequirementSteps.verify!("RACK-FIELD-REPEATED-SINGLETON")
    nil
  end
  sensor("The input stream is an IO-like object which contains the raw HTTP request data.") do |_state|
    RequirementSteps.verify!("RACK-INPUT-BODY")
    nil
  end
  sensor("If a valid Content-Length header field is present without Transfer-Encoding, its decimal value defines the expected message body length in octets.") do |_state|
    RequirementSteps.verify!("RACK-INPUT-BODY")
    nil
  end
  sensor("As transfer-codings are not supported on the request-body, the server MUST remove any such codings from the message-body, and recalculate the CONTENT_LENGTH.") do |_state|
    RequirementSteps.verify!("RACK-INPUT-BODY")
    nil
  end
  sensor("The multipart types registered by IANA [15] do not have any special meaning for HTTP\\/1.0, though user agents may need to understand each type in order to correctly interpret the purpose of each body-part.") do |_state|
    RequirementSteps.verify!("RACK-INPUT-BODY")
    nil
  end
  sensor("The server MAY signal an end-of-file condition after CONTENT_LENGTH bytes have been read or it MAY supply extension data.") do |_state|
    RequirementSteps.verify!("RACK-INPUT-BODY")
    nil
  end
  sensor("For non-parsed header \\(NPH\\) scripts \\(section 5\\), the server SHOULD attempt to ensure that the data supplied to the script is precisely as supplied by the client and is unaltered by the server.") do |_state|
    RequirementSteps.verify!("RACK-INPUT-BODY")
    nil
  end
  sensor("It MAY also remove content-codings from the message-body.") do |_state|
    RequirementSteps.verify!("RACK-INPUT-BODY")
    nil
  end
  sensor("The environment must be an unfrozen Hash.") do |_state|
    RequirementSteps.verify!("RACK-ENV-HASH")
    nil
  end
  sensor("All environment keys must be strings.") do |_state|
    RequirementSteps.verify!("RACK-ENV-HASH")
    nil
  end
  sensor("The URL scheme, which must be one of http, https, ws or wss.") do |_state|
    RequirementSteps.verify!("RACK-URL-SCHEME")
    nil
  end
  sensor("An implementation should accept uppercase letters as equivalent to lowercase in scheme names \\(e.g., allow \"HTTP\" as well as \"http\"\\) for the sake of robustness but should only produce lowercase scheme names for consistency.") do |_state|
    RequirementSteps.verify!("RACK-URL-SCHEME")
    nil
  end
  sensor("The scheme should be set according to the last hop.") do |_state|
    RequirementSteps.verify!("RACK-URL-SCHEME-LAST-HOP")
    nil
  end
  sensor("For example, if a client makes a request to a reverse proxy over HTTPS, but the connection between the reverse proxy and the server is over plain HTTP, the reverse proxy should set rack.url_scheme to http.") do |_state|
    RequirementSteps.verify!("RACK-URL-SCHEME-LAST-HOP")
    nil
  end
  sensor("Must be a valid host, as defined by RFC3986.") do |_state|
    RequirementSteps.verify!("RACK-SERVER-NAME")
    nil
  end
  sensor("The SERVER_NAME variable MUST be set to the name of the server host to which the client request is directed.") do |_state|
    RequirementSteps.verify!("RACK-SERVER-NAME")
    nil
  end
  sensor("It must consist of digits only.") do |_state|
    RequirementSteps.verify!("RACK-SERVER-PORT")
    RequirementSteps.verify!("RACK-ENV-CONTENT-LENGTH-PRESENCE")
    nil
  end
  sensor("SERVER_PORT = server-port server-port = 1*digit Note that this variable MUST be set, even if the port is the default port for the scheme and could otherwise be omitted from a URI.") do |_state|
    RequirementSteps.verify!("RACK-SERVER-PORT")
    nil
  end
  sensor("If the values for CGI keys contain non-ASCII characters, they should use ASCII-8BIT encoding.") do |_state|
    RequirementSteps.verify!("RACK-CGI-BINARY")
    nil
  end
  sensor("When applicable, its external encoding must be ASCII-8BIT and it must be opened in binary mode.") do |_state|
    RequirementSteps.verify!("RACK-INPUT-INTERFACE")
    nil
  end
  sensor("The input stream must respond to gets, each, and read: gets must be called without arguments and return a String, or nil on EOF \\(end-of-file\\).") do |_state|
    RequirementSteps.verify!("RACK-INPUT-INTERFACE")
    nil
  end
  sensor("If buffer is given, then the read data will be placed into buffer instead of a newly created String.") do |_state|
    RequirementSteps.verify!("RACK-INPUT-INTERFACE")
    RequirementSteps.verify!("RACK-INPUT-READ")
    nil
  end
  sensor("gets must be called without arguments and return a String, or nil on EOF \\(end-of-file\\).") do |_state|
    RequirementSteps.verify!("RACK-INPUT-EOF")
    RequirementSteps.verify!("RACK-INPUT-GETS")
    nil
  end
  sensor("When EOF is reached, this method returns nil if length is given and not nil, or +\"\"+ if length is not given or is nil.") do |_state|
    RequirementSteps.verify!("RACK-INPUT-EOF")
    nil
  end
  sensor("read behaves like IO#read.") do |_state|
    RequirementSteps.verify!("RACK-INPUT-READ")
    nil
  end
  sensor("If length is given and not nil, then this method reads at most length bytes from the input stream.") do |_state|
    RequirementSteps.verify!("RACK-INPUT-READ")
    nil
  end
  sensor("each must be called without arguments and only yield String values.") do |_state|
    RequirementSteps.verify!("RACK-INPUT-EACH")
    nil
  end
  sensor("close can be called on the input stream to indicate that any remaining input is not needed.") do |_state|
    RequirementSteps.verify!("RACK-INPUT-CLOSE")
    nil
  end
  sensor("The error stream must respond to puts, write and flush:") do |_state|
    RequirementSteps.verify!("RACK-ERRORS-INTERFACE")
    nil
  end
  sensor("puts must be called with a single argument that responds to to_s.") do |_state|
    RequirementSteps.verify!("RACK-ERRORS-WRITABLE")
    nil
  end
  sensor("write must be called with a single argument that is a String.") do |_state|
    RequirementSteps.verify!("RACK-ERRORS-WRITABLE")
    nil
  end
  sensor("flush must be called without arguments and must be called in order to make the error appear for sure.") do |_state|
    RequirementSteps.verify!("RACK-ERRORS-WRITABLE")
    nil
  end
  sensor("An optional Array of String values, containing the protocols advertised by the client in the upgrade header \\(HTTP\\/1\\) or the :protocol pseudo-header \\(HTTP\\/2+\\).") do |_state|
    RequirementSteps.verify!("RACK-PROTOCOL")
    nil
  end
  sensor("If present, an object responding to call that is used to perform a full hijack.") do |_state|
    RequirementSteps.verify!("RACK-CALLABLES")
    nil
  end
  sensor("If present, an object responding to call that is used to send early hints.") do |_state|
    RequirementSteps.verify!("RACK-CALLABLES")
    RequirementSteps.verify!("RACK-EARLY-HINTS-PAYLOAD")
    nil
  end
  sensor("If present, an array of callables that will be run by the server after the response has been processed.") do |_state|
    RequirementSteps.verify!("RACK-CALLABLES")
    nil
  end
  sensor("If rack.early_hints is present, it must respond to call.") do |_state|
    RequirementSteps.verify!("RACK-CALLABLES")
    nil
  end
  sensor("The PATH_INFO, if provided, must be a valid request target or an empty string, as defined by RFC9110.") do |_state|
    RequirementSteps.verify!("RACK-PATH-INFO-FORM")
    nil
  end
  sensor("The server MAY impose restrictions and limitations on what values it permits for PATH_INFO, and MAY reject the request with an error if it encounters any values considered objectionable.") do |_state|
    RequirementSteps.verify!("RACK-PATH-INFO-RESTRICTED")
    nil
  end
  sensor("That MAY include any requests that would result in an encoded \"\\/\" being decoded into PATH_INFO, as this might represent a loss of information to the script.") do |_state|
    RequirementSteps.verify!("RACK-PATH-INFO-RESTRICTED")
    nil
  end
  sensor("Note, however, that the \"%00\" percent-encoding \\(NUL\\) may require special handling and should be rejected if the application is not expecting to receive raw data within a component.") do |_state|
    RequirementSteps.verify!("RACK-PATH-INFO-RESTRICTED")
    nil
  end
  sensor("CONTENT_LENGTH = \"\" | 1*digit The server MUST set this meta-variable if and only if the request is accompanied by a message-body entity.") do |_state|
    RequirementSteps.verify!("RACK-ENV-CONTENT-LENGTH-PRESENCE")
    nil
  end
  sensor("The server MUST, if necessary, change the representation of the data \\(for example, the character set\\) to be appropriate for a CGI meta-variable.") do |_state|
    RequirementSteps.verify!("RACK-ENV-CGI-STRING-VALUES")
    nil
  end
  sensor("The CGI keys \\(named without a period\\) must have String values and are reserved for the Rack specification.") do |_state|
    RequirementSteps.verify!("RACK-ENV-CGI-STRING-VALUES")
    nil
  end
  sensor("The keys must contain at least one dot, and should be prefixed uniquely.") do |_state|
    RequirementSteps.verify!("RACK-ENV-OWN-KEYS-DOTTED")
    nil
  end
  sensor("The logger must implement: info\\(message, &block\\), debug\\(message, &block\\), warn\\(message, &block\\), error\\(message, &block\\), fatal\\(message, &block\\).") do |_state|
    RequirementSteps.verify!("RACK-ENV-LOGGER")
    nil
  end
  sensor("Special headers starting rack.") do |_state|
    RequirementSteps.verify!("RACK-RESPONSE-RACK-HEADERS-HIDDEN")
    nil
  end
  sensor("If it fails to do so, the server SHOULD NOT attempt to determine the correct content type.") do |_state|
    RequirementSteps.verify!("RACK-RESPONSE-CONTENT-TYPE-NOT-ADDED")
    nil
  end
  sensor("The Body must either be consumed or returned.") do |_state|
    RequirementSteps.verify!("RACK-BODY-CLOSED")
    nil
  end
  sensor("Then, if the Body responds to close, it must be called to release any resources associated with the generation of the body.") do |_state|
    RequirementSteps.verify!("RACK-BODY-CLOSED")
    nil
  end
  sensor("In other words, close must always be called at least once; typically after the web server has sent the response to the client, but also in cases where the Rack application makes internal\\/virtual requests and discards the response.") do |_state|
    RequirementSteps.verify!("RACK-BODY-CLOSED")
    nil
  end
  sensor("The Enumerable Body must respond to each, which must only be called once, must not be called after being closed, and must only yield String values.") do |_state|
    RequirementSteps.verify!("RACK-BODY-EACH-ONCE")
    nil
  end
  sensor("A Body that responds to both each and call must be treated as an Enumerable Body, not a Streaming Body.") do |_state|
    RequirementSteps.verify!("RACK-BODY-EACH-PREFERRED")
    nil
  end
  sensor("If it responds to each, you must call each and not call.") do |_state|
    RequirementSteps.verify!("RACK-BODY-EACH-PREFERRED")
    nil
  end
  sensor("After calling close, the Body is considered closed and should not be consumed again.") do |_state|
    RequirementSteps.verify!("RACK-BODY-NOT-CONSUMED-AFTER-CLOSE")
    nil
  end
  sensor("The Streaming Body must respond to call, which must only be called once, must not be called after being closed, and accept a stream argument.") do |_state|
    RequirementSteps.verify!("RACK-STREAMING-BODY-CALL")
    nil
  end
  sensor("The stream argument must respond to: read, write, <<, flush, close, close_read, close_write, and +closed?") do |_state|
    RequirementSteps.verify!("RACK-STREAMING-BODY-STREAM")
    nil
  end
  sensor("Servers may simply pass on real IO objects to the Streaming Body.") do |_state|
    RequirementSteps.verify!("RACK-STREAMING-BODY-STREAM")
    nil
  end
  sensor("The semantics of these IO methods must be a best effort match to those of a normal Ruby IO or Socket object, using standard arguments and raising standard exceptions.") do |_state|
    RequirementSteps.verify!("RACK-STREAMING-BODY-WRITE")
    nil
  end
  sensor("If rack.hijack is present in env, it must respond to call and return an IO object which can be used to read and write to the underlying connection using HTTP\\/1 semantics and formatting.") do |_state|
    RequirementSteps.verify!("RACK-FULL-HIJACK")
    nil
  end
  sensor("Servers must ignore the body part of the response tuple when the rack.hijack response header is present.") do |_state|
    RequirementSteps.verify!("RACK-PARTIAL-HIJACK")
    nil
  end
  sensor("The callables are called with environment, status, headers, error arguments and should not raise any exceptions.") do |_state|
    RequirementSteps.verify!("RACK-RESPONSE-FINISHED")
    nil
  end
  sensor("The callables will be called in reverse order.") do |_state|
    RequirementSteps.verify!("RACK-RESPONSE-FINISHED-ORDER")
    nil
  end
  sensor("The callables would typically be called after sending the response to the client, but it could also be called if an error occurs while generating the response or sending the response \\(in that case, the error argument will be a kind of Exception\\).") do |_state|
    RequirementSteps.verify!("RACK-RESPONSE-FINISHED-ERROR")
    nil
  end
  sensor("The application or any middleware may call the rack.early_hints with an object which would be valid as the headers of a Rack response.") do |_state|
    RequirementSteps.verify!("RACK-EARLY-HINTS-PAYLOAD")
    nil
  end
  sensor("The 103 \\(Early Hints\\) informational status code indicates to the client that the server is likely to send a final response with the header fields included in the informational response.") do |_state|
    RequirementSteps.verify!("RACK-EARLY-HINTS-PAYLOAD")
    nil
  end
  sensor("If the Body responds to to_path, it must return either nil or a String.") do |_state|
    RequirementSteps.verify!("RACK-BODY-TO-PATH")
    nil
  end
  sensor("The to_path method does not consume the body.") do |_state|
    RequirementSteps.verify!("RACK-BODY-TO-PATH")
    nil
  end
  sensor("Header values must be either a String, or an Array of String values, such that each String must not contain NUL \\(\\\\0\\), CR \\(\\\\r\\), or LF \\(\\\\n\\).") do |_state|
    RequirementSteps.verify!("RACK-RESPONSE-ARRAY-HEADERS")
    nil
  end
  sensor("Setting this value informs the server that it should perform a connection upgrade.") do |_state|
    RequirementSteps.verify!("RACK-RESPONSE-PROTOCOL-UPGRADE")
    nil
  end
  sensor("A message whose first line is not a request line, even under the lenient whitespace parsing RFC 9112 permits, must not be delivered to the application.") do |_state|
    RequirementSteps.verify!("SEC-REQUEST-LINE-SYNTAX")
    nil
  end
  sensor("A request whose request-target contains a control octet \\(0x00-0x1F or 0x7F\\) must not be delivered to the application.") do |_state|
    RequirementSteps.verify!("SEC-TARGET-CONTROL-OCTET")
    nil
  end
  sensor("A request containing a line in the field section that has no colon, or whose field name is empty or not a token, must not be delivered to the application.") do |_state|
    RequirementSteps.verify!("SEC-FIELD-LINE-SYNTAX")
    nil
  end
  sensor("The application must not be invoked before the complete request head, including its terminating empty line, has been received.") do |_state|
    RequirementSteps.verify!("SEC-INCOMPLETE-HEAD")
    nil
  end
  sensor("A field whose name contains an underscore must not share an environment key with another field.") do |_state|
    RequirementSteps.verify!("SEC-FIELD-NAME-UNDERSCORE")
    nil
  end
  sensor("Requests within these limits are processed, not refused for their size: a request line of at most 8000 octets, field names of at most 256 octets, field lines of at most 8000 octets, at most 100 field lines totalling at most 16000 octets, and chunk extensions totalling at most 4096 octets per body.") do |_state|
    RequirementSteps.verify!("SEC-SIZE-LIMITS")
    nil
  end
  sensor("A request whose HTTP major version is not 1 must be refused and never delivered to the application.") do |_state|
    RequirementSteps.verify!("SEC-VERSION-MAJOR")
    nil
  end
  sensor("A request containing obsolete line folding \\(`obs-fold`\\) in its header or trailer section must be rejected rather than unfolded and delivered to the application.") do |_state|
    RequirementSteps.verify!("SEC-OBS-FOLD")
    nil
  end
  sensor("A request whose field value contains a NUL, bare CR, or other control octet \\(0x00-0x1F except HTAB, or 0x7F\\) must be rejected rather than sanitized or delivered to the application.") do |_state|
    RequirementSteps.verify!("SEC-FIELD-VALUE-CONTROL")
    nil
  end
  sensor("A request carrying both `Transfer-Encoding` and `Content-Length` must be rejected and the connection closed, never delivered to the application.") do |_state|
    RequirementSteps.verify!("SEC-TRANSFER-ENCODING-AND-CONTENT-LENGTH")
    nil
  end
  sensor("A request whose `Content-Length` value has a leading zero \\(more than one digit starting with 0, such as `00`, `05`, or `0200`\\) must be rejected rather than delivered to the application.") do |_state|
    RequirementSteps.verify!("SEC-CONTENT-LENGTH-LEADING-ZERO")
    nil
  end
  sensor("A request with an absolute-form request-target whose authority disagrees with its `Host` header field must be rejected rather than delivered to the application.") do |_state|
    RequirementSteps.verify!("SEC-ABSOLUTE-URI-HOST-MISMATCH")
    nil
  end
  sensor("A `GET`, `HEAD`, `OPTIONS`, or `TRACE` request carrying a non-zero `Content-Length` or a `Transfer-Encoding` header must be rejected rather than delivered to the application.") do |_state|
    RequirementSteps.verify!("SEC-METHOD-CONTENT")
    nil
  end
  sensor("A chunked request whose trailer section contains a forbidden framing, routing, authentication, or representation field \\(`Content-Length`, `Transfer-Encoding`, `Host`, `Authorization`, or `Content-Type`\\) must be rejected rather than delivered to the application.") do |_state|
    RequirementSteps.verify!("SEC-TRAILER-FORBIDDEN")
    nil
  end
  sensor("A request exceeding the security policy's size limits \\(request line over 8000 octets, method over 64 octets, field name over 256 octets, field line over 8000 octets, more than 100 field lines, field section over 16000 octets, or chunk extensions over 4096 octets\\) must be rejected rather than delivered to the application.") do |_state|
    RequirementSteps.verify!("SEC-OVERSIZED-REQUEST")
    nil
  end
  sensor("TE is also used within HTTP\\/1.1 to advise servers about which transfer codings the client is able to accept in a response.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-TE-NEGOTIATED")
    nil
  end
  sensor("As of publication, only HTTP\\/1.1 uses transfer codings \\(see Section 7 of [HTTP\\/1.1]\\).") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-TE-NEGOTIATED")
    nil
  end
  sensor("The TE field \\(Section 10.1.4 of [HTTP]\\) is used in HTTP\\/1.1 to indicate what transfer codings, besides chunked, the client is willing to accept in the response and whether the client is willing to preserve trailer fields in a chunked transfer coding.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-TE-NEGOTIATED")
    nil
  end
  sensor("If the TE field value is empty or if no TE field is present, the only acceptable transfer coding is chunked.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-TE-NEGOTIATED")
    nil
  end
  sensor("A message with no transfer coding is always acceptable.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-TE-NEGOTIATED")
    nil
  end
  sensor("When multiple transfer codings are acceptable, the client MAY rank the codings by preference using a case-insensitive \"q\" parameter \\(similar to the qvalues used in content negotiation fields; see Section 12.4.2 of [HTTP]\\).") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-TE-NEGOTIATED")
    nil
  end
  sensor("The rank value is a real number in the range 0 through 1, where 0.001 is the least preferred and 1 is the most preferred; a value of 0 means \"not acceptable\".") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-TE-NEGOTIATED")
    nil
  end
  sensor("If a single part is being transferred, the server generating the 206 response MUST generate a Content-Range header field, describing what range of the selected representation is enclosed, and a content consisting of the range.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-206-CONTENT-RANGE")
    nil
  end
  sensor("If multiple parts are being transferred, the server generating the 206 response MUST generate \"multipart\\/byteranges\" content, as defined in Section 14.6, and a Content-Type header field containing the \"multipart\\/byteranges\" media type and its required boundary parameter.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-206-CONTENT-RANGE")
    nil
  end
  sensor("To avoid confusion with single-part responses, a server MUST NOT generate a Content-Range header field in the HTTP header section of a multiple part response \\(this field will be sent in each part instead\\).") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-206-CONTENT-RANGE")
    nil
  end
  sensor("A server that generates a 416 response to a byte-range request SHOULD generate a Content-Range header field specifying the current length of the selected representation \\(Section 14.4\\).") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-416-CONTENT-RANGE")
    nil
  end
  sensor("A server generating a 416 \\(Range Not Satisfiable\\) response to a byte-range request SHOULD send a Content-Range header field with an unsatisfied-range value, as in the following example: Content-Range: bytes *\\/1234") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-416-CONTENT-RANGE")
    nil
  end
  sensor("The server SHOULD generate a Location header field in the response containing a preferred URI reference for the new permanent URI.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-301-LOCATION")
    nil
  end
  sensor("The final recipient of the request SHOULD reflect the message received, excluding some fields described below, back to the client as the content of a 200 \\(OK\\) response.") do |_state|
    RequirementSteps.verify!("HTTP-TRACE-LOOPBACK")
    nil
  end
  sensor("The \"message\\/http\" format \\(Section 10.1 of [HTTP\\/1.1]\\) is one way to do so.") do |_state|
    RequirementSteps.verify!("HTTP-TRACE-LOOPBACK")
    nil
  end
  sensor("The final recipient of the request SHOULD exclude any request fields that are likely to contain sensitive data when that recipient generates the response content.") do |_state|
    RequirementSteps.verify!("HTTP-TRACE-LOOPBACK")
    nil
  end
  sensor("The 408 \\(Request Timeout\\) status code indicates that the server did not receive a complete request message within the time that it was prepared to wait.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-408-CLOSE")
    nil
  end
  sensor("If the client has an outstanding request in transit, it MAY repeat that request.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-408-CLOSE")
    nil
  end
  sensor("If the current connection is not usable \\(e.g., as it would be in HTTP\\/1.1 because request delimitation is lost\\), a new connection will be used.") do |_state|
    RequirementSteps.verify!("HTTP-RESPONSE-408-CLOSE")
    nil
  end
end
