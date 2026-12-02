# frozen_string_literal: true

require "socket"
require "tmpdir"
require "fileutils"
require "json"

module RackProof
  # Launches and stops one server under test. The harness always starts the
  # server itself, on a port it chose, running the probe application.
  class Server
    class StartError < StandardError; end

    HOST = "127.0.0.1"
    RACKUP = File.expand_path("probe.ru", __dir__)

    attr_reader :port, :adapter, :observation_log, :output_log

    def initialize(adapter, startup_timeout: 30)
      @adapter = adapter
      @startup_timeout = startup_timeout
    end

    def host = HOST

    def start
      @dir = Dir.mktmpdir("rack-proof")
      @observation_log = File.join(@dir, "observations.jsonl")
      @output_log = File.join(@dir, "server.log")
      File.write(@observation_log, "")
      @respond_file = File.join(@dir, "respond.json")
      @port = free_port
      env = { "RACK_PROOF_LOG" => @observation_log, "RACK_PROOF_RESPOND" => @respond_file }.merge(@adapter.env)
      @pid = Process.spawn(env, *@adapter.command(port: @port, rackup: RACKUP),
                           out: @output_log, err: @output_log, pgroup: true)
      wait_until_listening
      self
    end

    def stop
      return unless @pid

      signal("TERM")
      deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + 5
      until Process.wait(@pid, Process::WNOHANG)
        if Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline
          signal("KILL")
          Process.wait(@pid)
          break
        end
        sleep 0.02
      end
    rescue Errno::ECHILD
      nil
    ensure
      @pid = nil
      FileUtils.remove_entry(@dir) if @dir && File.directory?(@dir)
    end

    # Make the probe application answer every request with +response+ (a
    # Response), or with its default response when nil.
    def respond_with(response)
      return unless @respond_file

      # The application counts the requests it answers under a list.
      FileUtils.rm_f("#{@respond_file}.count")
      if response
        directive = response.is_a?(Array) ? response.map(&:to_h_for_app) : response.to_h_for_app
        File.write("#{@respond_file}.tmp", JSON.generate(directive))
        File.rename("#{@respond_file}.tmp", @respond_file)
      else
        FileUtils.rm_f(@respond_file)
      end
    end

    def output
      File.exist?(@output_log.to_s) ? File.read(@output_log) : ""
    end

    private

    def signal(name)
      Process.kill(name, -Process.getpgid(@pid))
    rescue Errno::ESRCH, Errno::EPERM
      nil
    end

    def free_port
      server = TCPServer.new(HOST, 0)
      server.addr[1]
    ensure
      server&.close
    end

    def wait_until_listening
      deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + @startup_timeout
      loop do
        if Process.wait(@pid, Process::WNOHANG)
          @pid = nil
          raise StartError, "#{@adapter.name} exited during startup:\n#{output}"
        end
        begin
          Socket.tcp(HOST, @port, connect_timeout: 0.5).close
          return
        rescue SystemCallError
          if Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline
            stop
            raise StartError, "#{@adapter.name} did not listen on port #{@port} within #{@startup_timeout}s"
          end
          sleep 0.05
        end
      end
    end
  end
end
