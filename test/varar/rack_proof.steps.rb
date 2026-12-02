# frozen_string_literal: true

require "rack_proof"

# Step definitions for the executable documentation in docs/.
#
# These bind sentences to the harness and the oracle. They contain no
# expectations of their own: what a document claims is compared with what the
# Lean oracle and a real server actually do.
module DocSteps
  SERVERS = {}
  LOCK = Mutex.new
  Minitest.after_run { SERVERS.each_value { |server, _| server.stop } }

  module_function

  def oracle = RackProofTest::ORACLE

  def head(text, terminated:)
    lines = text.chomp.split("\n", -1).map { |line| "#{line}\r\n" }.join
    terminated ? "#{lines}\r\n" : lines
  end

  def unescape(text)
    text.b.gsub(/\\(r|n|t|\\|x\h\h)/n) do
      case (escape = Regexp.last_match(1))
      when "r" then "\r"
      when "n" then "\n"
      when "t" then "\t"
      when "\\" then "\\"
      else [escape[1..]].pack("H2")
      end
    end
  end

  def requirement(state)
    oracle.requirements.fetch(state.fetch(:requirement))
  end

  def scenario(state)
    RackProof::Scenario.new(id: "documentation", input: state.fetch(:input), splits: state.fetch(:splits, []),
                            respond: state[:respond])
  end

  # Servers are started on first use and shared by all examples.
  def run(server_spec, state)
    LOCK.synchronize do
      _, harness = SERVERS[server_spec] ||= begin
        server = RackProof::Server.new(RackProof::Adapters.fetch(server_spec)).start
        [server, RackProof::Harness.new(oracle: oracle, server: server)]
      end
      harness.run_one(scenario(state))
    end
  end
end

steps(-> { {} }) do
  stimulus("A client sends this request head:") do |state, text|
    state.merge(input: DocSteps.head(text, terminated: true))
  end

  stimulus("A client sends these lines, but not the empty line that ends the head:") do |state, text|
    state.merge(input: DocSteps.head(text, terminated: false))
  end

  # Octets written with the escapes \r, \n, \t, \xNN and \\, for inputs a
  # fenced block cannot show.
  stimulus("A client sends these octets:") do |state, text|
    state.merge(input: DocSteps.unescape(text.chomp))
  end

  stimulus("The application answers with status {int} and no content.") do |state, status|
    state.merge(respond: RackProof::Response.new(status: status, headers: [], body: ""))
  end

  stimulus("The application answers with status {int} and then with status {int}.") do |state, first, second|
    state.merge(respond: [RackProof::Response.new(status: first, headers: [%w[content-type text/plain]], body: "hello"),
                          RackProof::Response.new(status: second, headers: [], body: "")])
  end

  stimulus("The application returns a {string} body.") do |state, kind|
    state.merge(respond: RackProof::Response.new(status: 200, headers: [%w[content-type text/plain]], body: "hello",
                                                 body_kind: kind))
  end

  stimulus("The application asks to switch to {string}.") do |state, protocol|
    state.merge(respond: RackProof::Response.new(status: 200, headers: [%w[content-type text/plain]], body: "",
                                                 protocol: protocol))
  end

  stimulus("The application appends a callable to rack.response_finished.") do |state|
    state.merge(respond: RackProof::Response.new(status: 200, headers: [%w[content-type text/plain]], body: "ok",
                                                 response_finished: true))
  end

  stimulus("The application does not read the request body.") do |state|
    state.merge(respond: RackProof::Response.new(status: 200, headers: [%w[content-length 2]], body: "ok",
                                                 reads_body: false))
  end

  # The steps below tie a requirement of the Lean registry to its sources.
  stimulus("Requirement {string}.") do |state, id|
    raise "the Lean registry has no requirement #{id}" unless DocSteps.oracle.requirements.key?(id)

    state.merge(requirement: id)
  end

  sensor("It is a {string} requirement at the {string} level.") do |state, _category, _level|
    requirement = DocSteps.requirement(state)
    [requirement.category.to_s, requirement.level.to_s]
  end

  # The passage must be one the Lean registry quotes for this requirement,
  # and must occur word for word in that section of the pinned source.
  sensor("{string} section {string} says:") do |state, document, section, text|
    passage = RackProof::Sources.squeeze(text)
    quote = DocSteps.requirement(state).quotes.find do |q|
      q.document == document && q.section == section && RackProof::Sources.squeeze(q.text) == passage
    end
    raise "the Lean registry does not quote this passage of #{document} section #{section} for #{state[:requirement]}" unless quote
    unless RackProof::Sources.quoted?(document, section, quote.text)
      raise "not found word for word in #{document} section #{section} " \
            "(found in #{RackProof::Sources.locate(document, quote.text).inspect})"
    end

    [document, section, text]
  end

  sensor("It is project policy: section {string} of the Rack Proof Security Policy.") do |state, _section|
    DocSteps.requirement(state).policy.to_s
  end

  sensor("Rack Proof enforces:") do |state, _text|
    "#{DocSteps.requirement(state).text}\n"
  end

  sensor("It is formalized by the Lean {word} {string}.") do |_state, _kind, name|
    [RackProofTest::Formal.kind(name) || "missing declaration", name]
  end

  sensor("The Lean theorem {string} is machine-checked.") do |_state, name|
    RackProofTest::Formal.machine_checked?(name) ? name : "#{name} (not a theorem proved from the standard axioms)"
  end

  # The oracle's verdict on the input, or on any alternative within it, must
  # name the requirement.
  sensor("The oracle cites it.") do |state|
    id = state.fetch(:requirement)
    verdict = DocSteps.oracle.judge(state.fetch(:input), respond: state[:respond])
    raise "the oracle's #{verdict.kind} verdict does not cite #{id}" unless JSON.generate(verdict.raw).include?("\"#{id}\"")

    nil
  end

  stimulus("The head is followed by this body:") do |state, text|
    state.merge(input: state.fetch(:input) + text.chomp)
  end

  stimulus("The head is followed by these lines of a chunked body:") do |state, text|
    state.merge(input: state.fetch(:input) + DocSteps.head(text, terminated: false))
  end

  stimulus("The client writes it one octet at a time.") do |state|
    state.merge(splits: (1...state.fetch(:input).bytesize).to_a)
  end

  sensor("The oracle's verdict is {string}.") do |state, _verdict|
    DocSteps.oracle.judge(state.fetch(:input)).kind.to_s
  end

  sensor("The oracle requires the server to reject it, citing {string}.") do |state, _requirement|
    verdict = DocSteps.oracle.judge(state.fetch(:input))
    # A choice among rejections (one recommended, others discouraged) still
    # requires the server to reject.
    raise "the oracle's verdict is #{verdict.kind}, not reject" unless verdict.leaves.all?(&:reject?)

    verdict.requirement
  end

  sensor("The oracle permits a choice, citing {string}.") do |state, _requirement|
    verdict = DocSteps.oracle.judge(state.fetch(:input))
    raise "the oracle's verdict is #{verdict.kind}, not choice" unless verdict.choice?

    verdict.requirement
  end

  sensor("The permitted alternatives are:") do |state, _table|
    DocSteps.oracle.judge(state.fetch(:input)).alternatives.map do |alternative|
      [alternative.reject? ? "reject (#{alternative.response})" : alternative.kind.to_s]
    end
  end

  sensor("The application must read the body {string}.") do |state, _body|
    DocSteps.oracle.judge(state.fetch(:input)).leaves.find(&:accept?)&.body
  end

  sensor("The head occupies exactly {int} octets.") do |state, _count|
    DocSteps.oracle.judge(state.fetch(:input)).raw.fetch("head_length")
  end

  sensor("The application must observe:") do |state, table|
    verdict = DocSteps.oracle.judge(state.fetch(:input))
    raise "the oracle's verdict is #{verdict.kind}, not accept" unless verdict.accept?

    permitted = verdict.env.to_h { |e| [e.key, e.values] }
    table.drop(1).map do |key, value|
      values = permitted.fetch(key) { raise "the oracle has no expectation for #{key}" }
      [key, values.include?(value) ? value : values.join(" or ")]
    end
  end

  sensor("The server {string} passes.") do |state, server|
    result = DocSteps.run(server, state)
    raise "#{server} does not pass: #{result.status} #{result.failures.map(&:message).join("; ")}" unless result.pass?

    server
  end

  sensor("The server {string} fails, violating {string}.") do |state, server, requirement|
    result = DocSteps.run(server, state)
    violated = result.failures.map(&:requirement).uniq
    [server, violated.include?(requirement) ? requirement : "#{violated.join(", ")} (#{result.status})"]
  end
end
