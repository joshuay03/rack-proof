# frozen_string_literal: true

require "socket"

module RackProof
  # A deliberately dumb HTTP/1 client: writes exactly the octets it is given,
  # in exactly the fragments it is given, and records what comes back.
  module Client
    # What the client saw. +status+ is nil when no response arrived.
    # +closed+ says the server closed the connection; +timed_out+ says the
    # client stopped waiting.
    Exchange = Data.define(:raw, :status, :headers, :body, :closed, :timed_out, :write_error) do
      def response? = !status.nil?
    end

    module_function

    # Send +chunks+ to host:port, pausing +gap+ seconds between them, then
    # read one response. +head_only+ says the response has no body (HEAD).
    def exchange(host, port, chunks, timeout:, gap: 0.002, head_only: false)
      socket = Socket.tcp(host, port, connect_timeout: 5)
      socket.setsockopt(Socket::IPPROTO_TCP, Socket::TCP_NODELAY, 1)
      write_error = nil
      chunks.each_with_index do |chunk, i|
        socket.write(chunk)
        sleep(gap) if gap.positive? && i < chunks.length - 1
      rescue SystemCallError => e
        write_error = e.class.name
        break
      end
      read_response(socket, Process.clock_gettime(Process::CLOCK_MONOTONIC) + timeout, head_only, write_error)
    ensure
      socket&.close
    end

    def read_response(socket, deadline, head_only, write_error)
      raw = String.new(encoding: Encoding::BINARY)
      closed = false
      timed_out = false
      until complete?(raw, head_only)
        remaining = deadline - Process.clock_gettime(Process::CLOCK_MONOTONIC)
        if remaining <= 0
          timed_out = true
          break
        end
        next unless socket.wait_readable(remaining)

        begin
          raw << socket.read_nonblock(65_536)
        rescue IO::WaitReadable
          next
        rescue EOFError, SystemCallError
          closed = true
          break
        end
      end
      status, headers, body = parse(raw, head_only)
      Exchange.new(raw: raw, status: status, headers: headers, body: body, closed: closed,
                   timed_out: timed_out, write_error: write_error)
    end

    def split_head(raw)
      index = raw.index("\r\n\r\n")
      index && [raw.byteslice(0, index), raw.byteslice(index + 4..)]
    end

    def headers_of(head)
      head.split("\r\n").drop(1).each_with_object({}) do |line, out|
        name, value = line.split(":", 2)
        out[name.downcase] = value.to_s.strip if name
      end
    end

    # 1xx responses are interim; the final response follows them.
    def skip_interim(raw)
      while (parts = split_head(raw)) && parts[0].match?(%r{\AHTTP/1\.[01] 1\d\d})
        raw = parts[1]
      end
      raw
    end

    def complete?(raw, head_only)
      head, rest = split_head(skip_interim(raw))
      return false unless head
      return true if head_only

      headers = headers_of(head)
      if headers["transfer-encoding"].to_s.downcase.include?("chunked")
        rest.end_with?("0\r\n\r\n")
      elsif headers.key?("content-length")
        rest.bytesize >= headers["content-length"].to_i
      else
        false # delimited by close
      end
    end

    def parse(raw, head_only)
      head, rest = split_head(skip_interim(raw))
      return [nil, {}, nil] unless head

      status = head[%r{\AHTTP/1\.[01] (\d{3})}, 1]&.to_i
      headers = headers_of(head)
      body =
        if head_only then "".b
        elsif headers["transfer-encoding"].to_s.downcase.include?("chunked") then dechunk(rest)
        elsif headers.key?("content-length") then rest.byteslice(0, headers["content-length"].to_i)
        else rest
        end
      [status, headers, body]
    end

    def dechunk(data)
      out = String.new(encoding: Encoding::BINARY)
      while (line_end = data.index("\r\n"))
        size = data.byteslice(0, line_end).to_i(16)
        break if size.zero?

        out << data.byteslice(line_end + 2, size)
        data = data.byteslice(line_end + 2 + size + 2..) || "".b
      end
      out
    end
  end
end
