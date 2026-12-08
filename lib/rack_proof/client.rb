# frozen_string_literal: true

require "socket"

module RackProof
  # A deliberately dumb HTTP/1 client: writes exactly the octets it is given,
  # in exactly the fragments it is given, and records every octet that comes
  # back. Responses are parsed afterwards (see ResponseParser), because how a
  # response is framed depends on the request it answers.
  module Client
    # What the client saw: every octet received, whether the server closed the
    # connection, whether the client stopped waiting, and whether a write
    # failed.
    # +from+ and +to+ are the seconds since 1970 at which the exchange began
    # and ended.
    # +waits+ lists, for each step after which the client waited for an
    # answer, how many octets it had sent and the exact octets received before
    # it went on. +half_closed+ says the client shut down its sending side after
    # its last step; +reset+ that the server reset the connection; +aborted+
    # that the client itself reset it, without waiting for the exchange to end.
    Exchange = Data.define(:raw, :closed, :timed_out, :write_error, :from, :to, :waits, :half_closed, :reset,
                           :aborted) do
      def initialize(raw:, closed:, timed_out:, write_error:, from: Time.now.to_i, to: Time.now.to_i, waits: [],
                     half_closed: false, reset: false, aborted: false) = super
    end

    # What the client should wait for. +responses+ is the most responses any
    # permitted outcome produces, +head+ says for each whether it answers a
    # HEAD request, +close+ says the server may be required to close.
    Expectation = Data.define(:responses, :head, :close)

    module_function

    # Perform +plan+ (a list of Steps) on a new connection to host:port and
    # read until the expected responses have arrived, the server closes, or
    # +timeout+ passes. +quiet+ is how long to wait when no response is
    # expected; +close_wait+ how long to wait for the server to close.
    # +on_read+, when given, is called after every read with all the octets
    # received so far.
    # With +abort_after+, the client instead resets the connection once it
    # has received that many octets (or +timeout+ has passed).
    def exchange(host, port, plan, expect:, timeout:, quiet:, close_wait: 0.5, half_close: false, on_read: nil,
                 abort_after: nil, input_gate: nil)
      from = Time.now.to_i
      socket = Socket.tcp(host, port, connect_timeout: 5)
      socket.setsockopt(Socket::IPPROTO_TCP, Socket::TCP_NODELAY, 1)
      reader = Reader.new(socket, on_read: on_read)
      write_error = nil
      waits = []
      sent = 0
      plan.each_with_index do |step, i|
        step.parts.each do |octets, pause|
          socket.write(octets)
          sent += octets.bytesize
          sleep(pause) if pause.positive?
        rescue SystemCallError => e
          write_error = e.class.name
          break
        end
        break if write_error

        if step.wait_for_input_gate && input_gate && i < plan.length - 1
          wait_input_gate(input_gate)
          next
        end

        next unless step.wait_for_response && i < plan.length - 1

        want = ResponseParser.count(reader.raw, expect.head) + 1
        before = reader.raw.bytesize
        # A final response, or a complete interim response (such as 100 Continue), ends the wait.
        reader.read_until(deadline(timeout)) do
          ResponseParser.count(reader.raw, expect.head) >= want || ResponseParser.interim_after?(reader.raw, before)
        end
        received = reader.raw.byteslice(before..) || "".b
        waits << [sent, received]
        break if reader.closed
        if step.stop_unless_101
          parsed, = ResponseParser.parse(received, 0, head: false, closed: reader.closed)
          break unless parsed&.status == 101
        end
        break if step.stop_on_final && ResponseParser.count(reader.raw, expect.head) >= want
      end
      if half_close && !write_error
        begin
          socket.close_write
        rescue SystemCallError
          nil
        end
      end
      if abort_after
        reader.read_until(deadline(timeout)) { reader.raw.bytesize >= abort_after } unless write_error
        abort(socket)
        return Exchange.new(raw: reader.raw, closed: true, timed_out: reader.timed_out, write_error: write_error,
                            from: from, to: Time.now.to_i, waits: waits, reset: reader.reset, aborted: true)
      end
      if expect.responses.zero?
        reader.read_until(deadline(quiet)) { false }
      else
        reader.read_until(deadline(timeout)) { ResponseParser.count(reader.raw, expect.head) >= expect.responses }
        # Wait for a close the verdict requires, the client asked for by
        # closing its side, or the last response announced.
        if !reader.closed && (expect.close || half_close || ResponseParser.announces_close?(reader.raw))
          reader.read_until(deadline(close_wait)) { false }
        end
      end
      Exchange.new(raw: reader.raw, closed: reader.closed, timed_out: reader.timed_out, write_error: write_error,
                   from: from, to: Time.now.to_i, waits: waits, half_closed: half_close, reset: reader.reset)
    rescue SystemCallError => e
      Exchange.new(raw: reader&.raw || "".b, closed: true, timed_out: false, write_error: e.class.name,
                   from: from || Time.now.to_i, to: Time.now.to_i)
    ensure
      socket&.close unless socket.nil? || socket.closed?
    end

    # Reset the connection: with no linger time, closing sends RST, not FIN.
    def abort(socket)
      socket.setsockopt(Socket::SOL_SOCKET, Socket::SO_LINGER, [1, 0].pack("ii"))
      socket.close
    rescue SystemCallError, IOError
      nil
    end

    def deadline(seconds)
      Process.clock_gettime(Process::CLOCK_MONOTONIC) + seconds
    end

    # Wait for the application to signal that it read the first part of
    # rack.input before the client sends the rest of the body. If the wait
    # runs out (a server that buffers the entire request body before invoking
    # the application), mark the gate timed out so the application reports it.
    def wait_input_gate(gate, timeout = 0.5)
      limit = deadline(timeout)
      until File.exist?("#{gate}.input")
        if Process.clock_gettime(Process::CLOCK_MONOTONIC) > limit
          File.write("#{gate}.input.ack", "timeout")
          return
        end
        sleep 0.005
      end
    end

    # Accumulates what the server sends.
    class Reader
      attr_reader :raw, :closed, :timed_out, :reset

      def initialize(socket, on_read: nil)
        @on_read = on_read
        @socket = socket
        @raw = String.new(encoding: Encoding::BINARY)
        @closed = false
        @timed_out = false
        @reset = false
      end

      # Read until the block says done, the server closes, or the deadline.
      def read_until(deadline)
        until @closed || yield
          remaining = deadline - Process.clock_gettime(Process::CLOCK_MONOTONIC)
          if remaining <= 0
            @timed_out = true
            return
          end
          next unless @socket.wait_readable(remaining)

          begin
            @raw << @socket.read_nonblock(65_536)
            @on_read&.call(@raw)
          rescue IO::WaitReadable
            next
          rescue Errno::ECONNRESET
            @closed = true
            @reset = true
          rescue EOFError, SystemCallError
            @closed = true
          end
        end
      end
    end
  end

  # Parses HTTP/1 responses from the octets a server sent, framing each as RFC
  # 9112 §6.3 says a client must.
  module ResponseParser
    TOKEN_RE = /\A[!#$%&'*+\-.^_`|~0-9A-Za-z]+\z/n
    CHUNK_SIZE_LINE_RE = /\A(\h+)(?:[ \t]*;[^\r\n]*)?\z/n
    CONTENT_LENGTH_RE = /\A[0-9]+\z/n
    BARE_LF_RE = /(?:\A|[^\r])\n/n
    BARE_CR_RE = /\r[^\n]/n

    # A final response and the interim (1xx) responses before it. +complete+
    # is false when the stream ended before the response did; +malformed+
    # names what made it unparseable.
    Response = Data.define(:version, :status, :headers, :body, :interim, :complete, :malformed) do
      def header(name) = headers.select { |n, _| n.casecmp?(name) }.map(&:last)
      def header?(name) = headers.any? { |n, _| n.casecmp?(name) }

      def connection_options
        header("connection").flat_map { |v| v.split(",") }.map { |o| ResponseParser.trim_ows(o).downcase }
      end
    end

    module_function

    # Strip leading and trailing HTTP OWS (SP and HTAB only, RFC 9110 §5.6.3).
    def trim_ows(value)
      value.gsub(/\A[ \t]+|[ \t]+\z/n, "")
    end

    # Whether +bytes+ contains a bare LF (not preceded by CR) or bare CR (not
    # followed by LF; a trailing CR at the end of an incomplete buffer is not
    # yet known to be bare).
    def bare_line_break?(bytes)
      bytes.match?(BARE_LF_RE) || bytes.match?(BARE_CR_RE)
    end

    # Whether a complete 1xx response head has arrived after offset +from+.
    def interim_after?(raw, from)
      raw.byteslice(from..).to_s.match?(%r{\AHTTP/\d\.\d 1\d\d[^\r\n]*\r\n(?:[^\r\n]+\r\n)*\r\n}n)
    end

    # Whether the last response head in +raw+ carries the close connection
    # option.
    def announces_close?(raw)
      # The last head, wherever it starts: content without a line break at
      # its end runs straight into the next response's status line.
      head = raw.b.scan(%r{HTTP/\d\.\d \d{3}[^\r\n]*\r\n(?:[^\r\n]+\r\n)*\r\n}n).last || ""
      head.lines.any? { |l| l.match?(/\Aconnection:/i) && l.split(":", 2).last.split(",").any? { |o| o.strip.casecmp?("close") } }
    end

    # How many complete final responses +raw+ holds, framing the i-th as a
    # response to a HEAD request when head[i] is true, and to a CONNECT
    # request when it is :connect.
    def count(raw, head)
      pos = 0
      n = 0
      loop do
        response, pos = parse(raw, pos, head: head.fetch(n, false), closed: false)
        return n unless response&.complete

        n += 1
      end
    end

    # Parse the final response starting at +pos+, with any interim responses
    # before it. Returns [response, position after it], or [nil, pos] when
    # nothing follows.
    def parse(raw, pos, head:, closed:)
      raw = raw.b unless raw.encoding == Encoding::BINARY
      return [nil, pos] if pos >= raw.bytesize

      interim = []
      loop do
        head_end = raw.index("\r\n\r\n", pos)
        unless head_end
          rest = raw.byteslice(pos..) || "".b
          return [malformed("bare CR or LF in response head", interim), raw.bytesize] if bare_line_break?(rest)
          return [incomplete(interim), raw.bytesize] if closed || raw.bytesize - pos > 65_536

          return [incomplete(interim), pos]
        end

        lines = raw.byteslice(pos, head_end - pos).split("\r\n", -1)
        if lines.any? { |l| l.include?("\r") || l.include?("\n") }
          return [malformed("bare CR or LF in response head", interim), raw.bytesize]
        end

        status_line = lines.shift
        match = status_line.match(%r{\AHTTP/(\d)\.(\d) (\d{3})(?: [^\r\n]*)?\z}n)
        return [malformed("status line #{status_line.inspect}", interim), raw.bytesize] unless match

        headers = lines.map do |line|
          name, value = line.split(":", 2)
          if value.nil? || !name.match?(TOKEN_RE)
            return [malformed("field line #{line.inspect}", interim), raw.bytesize]
          end

          [name, trim_ows(value)]
        end
        status = match[3].to_i
        version = "HTTP/#{match[1]}.#{match[2]}"
        body_start = head_end + 4
        if status >= 100 && status < 200 && status != 101
          interim << Response.new(version: version, status: status, headers: headers, body: "".b, interim: [],
                                  complete: true, malformed: nil)
          pos = body_start
          next
        end
        return framed(raw, body_start, version, status, headers, interim, head: head, closed: closed)
      end
    end

    def framed(raw, start, version, status, headers, interim, head:, closed:)
      response = ->(body, complete, at) {
        [Response.new(version: version, status: status, headers: headers, body: body, interim: interim,
                      complete: complete, malformed: nil), at]
      }
      te_values = headers.select { |n, _| n.casecmp?("transfer-encoding") }.map(&:last)
      lengths = headers.select { |n, _| n.casecmp?("content-length") }.map(&:last)
      if (head == :connect && status.between?(200, 299)) || status == 101
        # The connection is now a tunnel or upgraded protocol: what follows is not a response.
        [Response.new(version: version, status: status, headers: headers, body: "".b, interim: interim,
                      complete: true, malformed: nil), raw.bytesize]
      elsif head == true || status == 204 || status == 304
        response.call("".b, true, start)
      elsif !te_values.empty?
        te_members = te_values.flat_map { |v| v.split(",") }.map { |m| trim_ows(m).downcase }.reject(&:empty?)
        if te_members.count("chunked") > 1
          return [malformed("Transfer-Encoding #{te_values.inspect}", interim), raw.bytesize]
        end

        if te_members.last == "chunked"
          body, after, error = dechunk(raw, start)
          return [malformed("chunked body: #{error}", interim), raw.bytesize] if error

          after ? response.call(body, true, after) : response.call(body, false, raw.bytesize)
        else
          response.call(raw.byteslice(start..) || "".b, closed, raw.bytesize)
        end
      elsif !lengths.empty?
        unless lengths.uniq.length == 1 && lengths.first.match?(CONTENT_LENGTH_RE)
          return [malformed("Content-Length #{lengths.inspect}", interim), raw.bytesize]
        end

        n = lengths.first.to_i
        available = raw.bytesize - start
        available >= n ? response.call(raw.byteslice(start, n), true, start + n) : response.call(raw.byteslice(start..), false, raw.bytesize)
      else
        response.call(raw.byteslice(start..) || "".b, closed, raw.bytesize)
      end
    end

    # Decode a chunked body; returns [content, position after it, error].
    # Returns [content so far, nil, nil] if incomplete, or
    # [content so far, nil, reason] if malformed.
    def dechunk(raw, pos)
      raw = raw.b unless raw.encoding == Encoding::BINARY
      out = String.new(encoding: Encoding::BINARY)
      loop do
        line_end = raw.index("\r\n", pos)
        unless line_end
          rest = raw.byteslice(pos..) || "".b
          return [out, nil, "bare CR or LF in chunk-size line"] if bare_line_break?(rest)

          return [out, nil, nil]
        end

        size_line = raw.byteslice(pos, line_end - pos)
        match = size_line.match(CHUNK_SIZE_LINE_RE)
        return [out, nil, "invalid chunk-size line #{size_line.inspect}"] unless match

        size = match[1].to_i(16)
        pos = line_end + 2
        if size.zero?
          trailer_end = raw.index("\r\n\r\n", pos - 2)
          unless trailer_end
            rest = raw.byteslice(pos..) || "".b
            return [out, nil, "bare CR or LF in trailer section"] if bare_line_break?(rest)

            return [out, nil, nil]
          end

          if trailer_end > pos
            trailer_lines = raw.byteslice(pos, trailer_end - pos).split("\r\n", -1)
            if trailer_lines.any? { |l| l.include?("\r") || l.include?("\n") }
              return [out, nil, "bare CR or LF in trailer section"]
            end
          end
          return [out, trailer_end + 4, nil]
        end

        return [out, nil, nil] if raw.bytesize <= pos + size

        if raw.bytesize == pos + size + 1
          return [out, nil, nil] if raw.getbyte(pos + size) == 13

          return [out, nil, "chunk data not followed by CRLF"]
        elsif raw.byteslice(pos + size, 2) != "\r\n"
          return [out, nil, "chunk data not followed by CRLF"]
        end

        out << raw.byteslice(pos, size)
        pos += size + 2
      end
    end

    def incomplete(interim)
      Response.new(version: nil, status: nil, headers: [], body: "".b, interim: interim, complete: false, malformed: nil)
    end

    def malformed(what, interim)
      Response.new(version: nil, status: nil, headers: [], body: "".b, interim: interim, complete: false,
                   malformed: what)
    end
  end
end
