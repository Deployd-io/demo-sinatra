# frozen_string_literal: true

require 'open-uri'
require 'net/http'
require 'timeout'

module Sinatra
  # NOTE: This feature is experimental, and missing tests!
  #
  # Helps you spinning up and shutting down your own sinatra app. This is especially helpful for running
  # real network tests against a sinatra backend.
  #
  # The backend server could look like the following (in test/server.rb).
  #
  #   require "sinatra"
  #
  #   get "/" do
  #     "Cheers from test server"
  #   end
  #
  #   get "/ping" do
  #     "1"
  #   end
  #
  # Note that you need to implement a ping action for internal use.
  #
  # Next, you need to write your runner.
  #
  #   require 'sinatra/runner'
  #
  #   class Runner < Sinatra::Runner
  #     def app_file
  #       File.expand_path("server.rb", __dir__)
  #     end
  #   end
  #
  # Override Runner#app_file, #command, #port, #protocol and #ping_path for customization.
  #
  # **Don't forget to override #app_file specific to your application!**
  #
  # Wherever you need this test backend, here's how you manage it. The following example assumes you
  # have a test in your app that needs to be run against your test backend.
  #
  #   runner = ServerRunner.new
  #   runner.run
  #
  #   # ..tests against localhost:4567 here..
  #
  #   runner.kill
  #
  # For an example, check https://github.com/apotonick/roar/blob/master/test/integration/runner.rb
  class Runner
    def app_file
	::Kernel::warn("[DEBUG] >>> Entering app_file()")
      File.expand_path('server.rb', __dir__)
    end

    def run
	::Kernel::warn("[DEBUG] >>> Entering run()")
      @pipe     = start
      @started  = Time.now
	::Kernel::warn("[DEBUG] <<< Exiting run()")
      warn "#{server} up and running on port #{port}" if ping
    end

    def kill
	::Kernel::warn("[DEBUG] >>> Entering kill()")
      return unless pipe

      Process.kill('KILL', pipe.pid)
    rescue NotImplementedError
	::Kernel::warn("[ERROR] Exception in kill()")
      system "kill -9 #{pipe.pid}"
    rescue Errno::ESRCH
    end

    def get(url)
	::Kernel::warn("[DEBUG] >>> Entering get(url=<#{url.class}>)")
      Timeout.timeout(1) { get_url("#{protocol}://127.0.0.1:#{port}#{url}") }
    end

    def get_stream(url = '/stream', &block)
	::Kernel::warn("[DEBUG] >>> Entering get_stream(url=<#{url.class}>,block=<#{block.class}>)")
	__log_start = Time.now
      Net::HTTP.start '127.0.0.1', port do |http|
        request = Net::HTTP::Get.new url
		::Kernel::warn("[DEBUG] get_stream(url=<#{url.class}>,block=<#{block.class}>): request → <#{request.class}>")
		::Kernel::warn("[INFO] get_stream(url,block)=<#{url.class}>,<#{block.class}>: external service call <#{url.class}> took #{((Time.now - __log_start) * 1000).round} ms")
		::Kernel::warn("[DEBUG] <<< Exiting get_stream(url=<#{url.class}>,block=<#{block.class}>)")
        http.request request do |response|
          response.read_body(&block)
        end
      end
    end

    def get_response(url)
	::Kernel::warn("[DEBUG] >>> Entering get_response(url=<#{url.class}>)")
	__log_start = Time.now
      Net::HTTP.start '127.0.0.1', port do |http|
        request = Net::HTTP::Get.new url
		::Kernel::warn("[DEBUG] get_response(url=<#{url.class}>): request → <#{request.class}>")
		::Kernel::warn("[INFO] get_response(url)=<#{url.class}>: external service call <#{url.class}> took #{((Time.now - __log_start) * 1000).round} ms")
		::Kernel::warn("[DEBUG] <<< Exiting get_response(url=<#{url.class}>)")
        http.request request do |response|
          response
        end
      end
    end

    def log
	::Kernel::warn("[DEBUG] >>> Entering log()")
      @log ||= +''
	::Kernel::warn("[DEBUG] <<< Exiting log()")
      loop { @log << pipe.read_nonblock(1) }
    rescue Exception
	::Kernel::warn("[ERROR] Exception in log()")
      @log
    end

    private

    attr_accessor :pipe

    def start
	::Kernel::warn("[DEBUG] >>> Entering start()")
      IO.popen(command)
    end

    # to be overwritten
    def command
	::Kernel::warn("[DEBUG] >>> Entering command()")
      "bundle exec ruby #{app_file} -p #{port} -e production"
    end

    def ping(timeout = 30)
	::Kernel::warn("[DEBUG] >>> Entering ping(timeout=#{timeout})")
      loop do
        return if alive?

        if Time.now - @started > timeout
          warn command, log
		::Kernel::warn("[ERROR] Throwing exception from ping(timeout=#{timeout})")
          raise "timeout starting server with command '#{command}'"
        else
          sleep 0.1
        end
      end
    end

    def alive?
	::Kernel::warn("[DEBUG] >>> Entering alive?()")
      3.times { get(ping_path) }
	::Kernel::warn("[DEBUG] <<< Exiting alive?()")
      true
    rescue EOFError, SystemCallError, OpenURI::HTTPError, Timeout::Error
	::Kernel::warn("[ERROR] Exception in alive?()")
      false
    end

    # to be overwritten
    def ping_path
	::Kernel::warn("[DEBUG] >>> Entering ping_path()")
      '/ping'
    end

    # to be overwritten
    def port
	::Kernel::warn("[DEBUG] >>> Entering port()")
      4567
    end

    def protocol
	::Kernel::warn("[DEBUG] >>> Entering protocol()")
      'http'
    end

    def get_url(url)
	::Kernel::warn("[DEBUG] >>> Entering get_url(url=<#{url.class}>)")
      uri = URI.parse(url)

	::Kernel::warn("[DEBUG] get_url(url=<#{url.class}>): uri → <#{uri.class}>")
	::Kernel::warn("[DEBUG] <<< Exiting get_url(url=<#{url.class}>)")
      return uri.read unless protocol == 'https'

      get_https_url(uri)
    end

    def get_https_url(uri)
	::Kernel::warn("[DEBUG] >>> Entering get_https_url(uri=<#{uri.class}>)")
	__log_start = Time.now
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl      = true
	::Kernel::warn("[DEBUG] get_https_url(uri=<#{uri.class}>): http → <#{http.class}>")
      http.verify_mode  = OpenSSL::SSL::VERIFY_NONE
      request = Net::HTTP::Get.new(uri.request_uri)
	      ::Kernel::warn("[DEBUG] get_https_url(uri=<#{uri.class}>): request → <#{request.class}>")
	      ::Kernel::warn("[INFO] get_https_url(uri)=<#{uri.class}>: external service call <#{uri.class}> took #{((Time.now - __log_start) * 1000).round} ms")
	      ::Kernel::warn("[DEBUG] <<< Exiting get_https_url(uri=<#{uri.class}>)")
      http.request(request).body
    end
  end
end
