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
    # answer, how many octets it had sent and whether any arrived before it
    # went on. +half_closed+ says the client shut down its sending side after
    # its last step; +reset+ that the server reset the connection.
    Exchange = Data.define(:raw, :closed, :timed_out, :write_error, :from, :to, :waits, :half_closed, :reset) do
      def initialize(raw:, closed:, timed_out:, write_error:, from: Time.now.to_i, to: Time.now.to_i, waits: [],
                     half_closed: false, reset: false) = super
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
    def exchange(host, port, plan, expect:, timeout:, quiet:, close_wait: 0.5, half_close: false)
      from = Time.now.to_i
      socket = Socket.tcp(host, port, connect_timeout: 5)
      socket.setsockopt(Socket::IPPROTO_TCP, Socket::TCP_NODELAY, 1)
      reader = Reader.new(socket)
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

        next unless step.wait_for_response && i < plan.length - 1

        want = ResponseParser.count(reader.raw, expect.head) + 1
        before = reader.raw.bytesize
        # A final response, or an interim one (such as 100 Continue), ends the wait.
        reader.read_until(deadline(timeout)) do
          ResponseParser.count(reader.raw, expect.head) >= want || ResponseParser.interim_after?(reader.raw, before)
        end
        waits << [sent, reader.raw.bytesize > before]
        break if reader.closed
      end
      if half_close && !write_error
        begin
          socket.close_write
        rescue SystemCallError
          nil
        end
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
      socket&.close
    end

    def deadline(seconds)
      Process.clock_gettime(Process::CLOCK_MONOTONIC) + seconds
    end

    # Accumulates what the server sends.
    class Reader
      attr_reader :raw, :closed, :timed_out, :reset

      def initialize(socket)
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
    # A final response and the interim (1xx) responses before it. +complete+
    # is false when the stream ended before the response did; +malformed+
    # names what made it unparseable.
    Response = Data.define(:version, :status, :headers, :body, :interim, :complete, :malformed) do
      def header(name) = headers.select { |n, _| n.casecmp?(name) }.map(&:last)
      def header?(name) = headers.any? { |n, _| n.casecmp?(name) }

      def connection_options
        header("connection").flat_map { |v| v.split(",") }.map { |o| o.strip.downcase }
      end
    end

    module_function

    # Whether a 1xx response has arrived after offset +from+.
    def interim_after?(raw, from)
      raw.byteslice(from..).to_s.match?(%r{\AHTTP/\d\.\d 1\d\d}n)
    end

    # Whether the last response head in +raw+ carries the close connection
    # option.
    def announces_close?(raw)
      head = raw.split("\r\n\r\n").reverse.find { |h| h.match?(%r{\AHTTP/}n) } || ""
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
      return [nil, pos] if pos >= raw.bytesize

      interim = []
      loop do
        head_end = raw.index("\r\n\r\n", pos)
        unless head_end
          return [incomplete(interim), raw.bytesize] if closed || raw.bytesize - pos > 65_536

          return [incomplete(interim), pos]
        end

        lines = raw.byteslice(pos, head_end - pos).split("\r\n", -1)
        status_line = lines.shift
        match = status_line.match(%r{\AHTTP/(\d)\.(\d) (\d{3})(?: [^\r\n]*)?\z}n)
        return [malformed("status line #{status_line.inspect}", interim), raw.bytesize] unless match

        headers = lines.map do |line|
          name, value = line.split(":", 2)
          return [malformed("field line #{line.inspect}", interim), raw.bytesize] if value.nil? || name.empty?

          [name, value.strip]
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
      te = headers.select { |n, _| n.casecmp?("transfer-encoding") }.map(&:last).join(",")
      lengths = headers.select { |n, _| n.casecmp?("content-length") }.map(&:last)
      if head == :connect && status.between?(200, 299)
        # The connection is now a tunnel: what follows is not a response.
        [Response.new(version: version, status: status, headers: headers, body: "".b, interim: interim,
                      complete: true, malformed: nil), raw.bytesize]
      elsif head == true || status == 204 || status == 304 || status == 101
        response.call("".b, true, start)
      elsif !te.empty?
        if te.split(",").last.to_s.strip.casecmp?("chunked")
          body, after = dechunk(raw, start)
          after ? response.call(body, true, after) : response.call(body, closed, raw.bytesize)
        else
          response.call(raw.byteslice(start..) || "".b, closed, raw.bytesize)
        end
      elsif !lengths.empty?
        n = lengths.first.to_i
        return [malformed("Content-Length #{lengths.inspect}", interim), raw.bytesize] unless lengths.uniq.length == 1 && lengths.first.match?(/\A\d+\z/)

        available = raw.bytesize - start
        available >= n ? response.call(raw.byteslice(start, n), true, start + n) : response.call(raw.byteslice(start..), false, raw.bytesize)
      else
        response.call(raw.byteslice(start..) || "".b, closed, raw.bytesize)
      end
    end

    # Decode a chunked body; returns [content, position after it] or
    # [content so far, nil] if incomplete.
    def dechunk(raw, pos)
      out = String.new(encoding: Encoding::BINARY)
      loop do
        line_end = raw.index("\r\n", pos) or return [out, nil]
        size = raw.byteslice(pos, line_end - pos)[/\A\h+/]&.to_i(16)
        return [out, nil] unless size

        pos = line_end + 2
        if size.zero?
          trailer_end = raw.index("\r\n\r\n", pos - 2) or return [out, nil]
          return [out, trailer_end + 4]
        end
        return [out, nil] if raw.bytesize < pos + size + 2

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
