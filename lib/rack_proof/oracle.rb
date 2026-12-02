# frozen_string_literal: true

require "json"
require "open3"
require_relative "bytes"

module RackProof
  # Client for the Lean oracle executable.
  #
  # The oracle is the only source of conformance expectations. This class
  # speaks its JSON protocol and wraps the answers; it adds no judgment.
  class Oracle
    PROTOCOL = 1
    DEFAULT_PATH = File.expand_path("../../formal/.lake/build/bin/rackproof-oracle", __dir__)

    class Error < StandardError; end

    # A verbatim passage of a pinned source.
    Quote = Data.define(:document, :section, :text)

    # +quotes+ are the passages the requirement rests on, +text+ says in plain
    # words what the oracle enforces, and +policy+ is the section of the Rack
    # Proof Security Policy for project policy.
    Requirement = Data.define(:id, :category, :level, :source, :text, :quotes, :policy)
    Request = Data.define(:method, :target, :version, :fields)

    # What the environment must hold for one key. +permitted+ is a list of
    # patterns; a pattern is a list of segments that must appear in order,
    # separated by one or more spaces. An ordinary value is one segment.
    EnvExpectation = Data.define(:key, :permitted, :requirement, :presence, :presence_requirement) do
      def permits?(value)
        permitted.any? { |pattern| EnvExpectation.match?(pattern, value) }
      end

      # The permitted values with single spaces, for display.
      def values = permitted.map { |pattern| pattern.join(" ") }

      def self.match?(pattern, value)
        rest = value.b
        pattern.each_with_index do |segment, i|
          if i.positive?
            spaces = rest[/\A +/n] or return false
            rest = rest.byteslice(spaces.bytesize..)
          end
          return false unless rest.start_with?(segment)

          rest = rest.byteslice(segment.bytesize..)
        end
        rest.empty?
      end
    end

    # The oracle's outcome for one input. +kind+ is :accept, :reject,
    # :incomplete, :unsupported or :choice. A choice lists alternatives, each
    # a verdict; a server conforms if it satisfies any one of them.
    Verdict = Data.define(:kind, :raw) do
      def accept? = kind == :accept
      def reject? = kind == :reject
      def incomplete? = kind == :incomplete
      def unsupported? = kind == :unsupported
      def choice? = kind == :choice

      def consumed = raw.fetch("consumed")
      def reason = raw["reason"]
      def detail = raw["detail"]
      def requirement = raw["requirement"]
      def response = raw["response"]
      def http_keys = raw.fetch("http_keys")
      def http_keys_requirement = raw.fetch("http_keys_requirement")
      def invoke_requirement = raw.fetch("invoke_requirement")
      def response_requirement = raw.fetch("response_requirement")
      def body = Bytes.unhex(raw.fetch("body"))
      def body_requirement = raw.fetch("body_requirement")

      def alternatives
        raw.fetch("alternatives").map { |a| Verdict.new(kind: a.fetch("verdict").to_sym, raw: a) }
      end

      # This verdict and every verdict nested in it.
      def flatten
        choice? ? alternatives.flat_map(&:flatten) : [self]
      end

      def env
        raw.fetch("env").map do |e|
          EnvExpectation.new(key: e.fetch("key"),
                             permitted: e.fetch("permitted").map { |p| p.map { |h| Bytes.unhex(h) } },
                             requirement: e.fetch("requirement"),
                             presence: e.fetch("presence").to_sym,
                             presence_requirement: e["presence_requirement"])
        end
      end

      def absent
        raw.fetch("absent").map { |a| [a.fetch("key"), a.fetch("requirement")] }
      end

      def request
        r = raw.fetch("request")
        Request.new(method: Bytes.unhex(r.fetch("method")), target: Bytes.unhex(r.fetch("target")),
                    version: r.fetch("version"),
                    fields: r.fetch("fields").map { |n, v| [Bytes.unhex(n), Bytes.unhex(v)] })
      end
    end

    def self.path
      ENV.fetch("RACK_PROOF_ORACLE", DEFAULT_PATH)
    end

    def initialize(path: self.class.path)
      unless File.executable?(path)
        raise Error, "Lean oracle not found at #{path}. Build it with `rake oracle` " \
                     "(or `cd formal && lake build`), or set RACK_PROOF_ORACLE."
      end
      @stdin, @stdout, @wait = Open3.popen2(path)
      @stdin.sync = true
      @stdin.set_encoding(Encoding::UTF_8)
      @stdout.set_encoding(Encoding::UTF_8)
      @next_id = 0
      @lock = Mutex.new
    end

    # The oracle's verdict on a client byte stream.
    def judge(input)
      verdict(call("op" => "judge", "input" => Bytes.hex(input)))
    end

    # The oracle's verdict on a byte stream delivered in the given fragments.
    def judge_chunks(chunks)
      verdict(call("op" => "judge", "chunks" => chunks.map { |c| Bytes.hex(c) }))
    end

    # Every requirement the oracle can cite, keyed by identifier.
    def requirements
      @requirements ||= call("op" => "requirements").fetch("requirements").to_h do |r|
        [r.fetch("id"), Requirement.new(id: r.fetch("id"), category: r.fetch("category").to_sym,
                                        level: r.fetch("level").to_sym, source: r.fetch("source"),
                                        text: r.fetch("text"), policy: r["policy"],
                                        quotes: r.fetch("quotes").map do |q|
                                          Quote.new(document: q.fetch("document"), section: q.fetch("section"),
                                                    text: q.fetch("text"))
                                        end)]
      end
    end

    def close
      @stdin.close unless @stdin.closed?
      @wait.value
    end

    private

    def verdict(reply)
      Verdict.new(kind: reply.fetch("verdict").to_sym, raw: reply)
    end

    def call(request)
      id = nil
      line = @lock.synchronize do
        id = (@next_id += 1)
        @stdin.puts(JSON.generate(request.merge("protocol" => PROTOCOL, "id" => id)))
        @stdout.gets
      end
      raise Error, "the oracle exited unexpectedly" unless line

      reply = JSON.parse(line)
      raise Error, "oracle error: #{reply["error"]}" if reply.key?("error")
      raise Error, "oracle protocol #{reply["protocol"].inspect}, expected #{PROTOCOL}" unless reply["protocol"] == PROTOCOL
      raise Error, "oracle answered request #{reply["id"].inspect}, expected #{id}" unless reply["id"] == id

      reply
    end
  end
end
