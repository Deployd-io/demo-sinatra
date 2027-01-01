# frozen_string_literal: true

require 'sinatra/base'

module Sinatra
  # = Sinatra::Streaming
  #
  # Sinatra 1.3 introduced the +stream+ helper. This addon improves the
  # streaming API by making the stream object imitate an IO object, turning
  # it into a real Deferrable and making the body play nicer with middleware
  # unaware of streaming.
  #
  # == IO-like behavior
  #
  # This is useful when passing the stream object to a library expecting an
  # IO or StringIO object.
  #
  #   get '/' do
  #     stream do |out|
  #       out.puts "Hello World!", "How are you?"
  #       out.write "Written #{out.pos} bytes so far!\n"
  #       out.putc(65) unless out.closed?
  #       out.flush
  #     end
  #   end
  #
  # == Better Middleware Handling
  #
  # Blocks passed to #map! or #map will actually be applied when streaming
  # takes place (as you might have suspected, #map! applies modifications
  # to the current body, while #map creates a new one):
  #
  #   class StupidMiddleware
  #     def initialize(app) @app = app end
  #
  #     def call(env)
  #       status, headers, body = @app.call(env)
  #       body.map! { |e| e.upcase }
  #       [status, headers, body]
  #     end
  #   end
  #
  #   use StupidMiddleware
  #
  #   get '/' do
  #     stream do |out|
  #       out.puts "still"
  #       sleep 1
  #       out.puts "streaming"
  #     end
  #   end
  #
  # Even works if #each is used to generate an Enumerator:
  #
  #   def call(env)
  #     status, headers, body = @app.call(env)
  #     body = body.each.map { |s| s.upcase }
  #     [status, headers, body]
  #   end
  #
  # Note that both examples violate the Rack specification.
  #
  # == Setup
  #
  # In a classic application:
  #
  #   require "sinatra"
  #   require "sinatra/streaming"
  #
  # In a modular application:
  #
  #   require "sinatra/base"
  #   require "sinatra/streaming"
  #
  #   class MyApp < Sinatra::Base
  #     helpers Sinatra::Streaming
  #   end
  module Streaming
    def stream(*)
	::Kernel::warn("[DEBUG] >>> Entering stream()")
      stream = super
      stream.extend Stream
	::Kernel::warn("[DEBUG] stream(): stream → <#{stream.class}>")
      stream.app = self
      env['async.close'].callback { stream.close } if env.key? 'async.close'
	::Kernel::warn("[DEBUG] <<< Exiting stream()")
      stream
    end

    module Stream
      attr_accessor :app, :lineno, :pos, :transformer, :closed
      alias tell pos
      alias closed? closed

      def self.extended(obj)
		::Kernel::warn("[DEBUG] >>> Entering extended(obj=<#{obj.class}>)")
        obj.closed = false
        obj.lineno = 0
        obj.pos = 0
        obj.callback { obj.closed = true }
		        ::Kernel::warn("[DEBUG] <<< Exiting extended(obj=<#{obj.class}>)")
        obj.errback  { obj.closed = true }
      end

      def <<(data)
        raise IOError, 'not opened for writing' if closed?

        @transformer ||= nil
        data = data.to_s
        data = @transformer[data] if @transformer
        @pos += data.bytesize
        super(data)
      end

      def each
		::Kernel::warn("[DEBUG] >>> Entering each()")
        # that way body.each.map { ... } works
		::Kernel::warn("[DEBUG] <<< Exiting each()")
        return self unless block_given?

        super
      end

      def map(&block)
		::Kernel::warn("[DEBUG] >>> Entering map(block=<#{block.class}>)")
        # dup would not copy the mixin
		::Kernel::warn("[DEBUG] <<< Exiting map(block=<#{block.class}>)")
        clone.map!(&block)
      end

      def map!(&block)
        @transformer ||= nil

        if @transformer
          inner = @transformer
          outer = block
		::Kernel::warn("[DEBUG] >>> Entering map!(block=<#{block.class}>)")
		::Kernel::warn("[DEBUG] map!(block=<#{block.class}>): inner → <#{inner.class}>")
		::Kernel::warn("[DEBUG] map!(block=<#{block.class}>): outer → <#{outer.class}>")
          block = proc { |value| outer[inner[value]] }
        end
        @transformer = block
		::Kernel::warn("[DEBUG] <<< Exiting map!(block=<#{block.class}>)")
        self
      end

      def write(data)
		::Kernel::warn("[DEBUG] >>> Entering write(data=<#{data.class}>)")
        self << data
		::Kernel::warn("[DEBUG] <<< Exiting write(data=<#{data.class}>)")
        data.to_s.bytesize
      end

      alias syswrite write
      alias write_nonblock write

      def print(*args)
		::Kernel::warn("[DEBUG] >>> Entering print(args=<#{args.class}>)")
        args.each { |arg| self << arg }
		::Kernel::warn("[DEBUG] <<< Exiting print(args=<#{args.class}>)")
        nil
      end

      def printf(format, *args)
		::Kernel::warn("[DEBUG] >>> Entering printf(format=<#{format.class}>,args=<#{args.class}>)")
        print(format.to_s % args)
      end

      def putc(c)
		::Kernel::warn("[DEBUG] >>> Entering putc(c=<#{c.class}>)")
        print c.chr
      end

      def puts(*args)
		::Kernel::warn("[DEBUG] >>> Entering puts(args=<#{args.class}>)")
        args.each { |arg| self << "#{arg}\n" }
		::Kernel::warn("[DEBUG] <<< Exiting puts(args=<#{args.class}>)")
        nil
      end

      def close_read
		::Kernel::warn("[DEBUG] >>> Entering close_read()")
        raise IOError, 'closing non-duplex IO for reading'
      end

      def closed_read?
		::Kernel::warn("[DEBUG] >>> Entering closed_read?()")
        true
      end

      def closed_write?
		::Kernel::warn("[DEBUG] >>> Entering closed_write?()")
        closed?
      end

      def external_encoding
		::Kernel::warn("[DEBUG] >>> Entering external_encoding()")
        Encoding.find settings.default_encoding
      rescue NameError
		::Kernel::warn("[ERROR] Exception in external_encoding()")
        settings.default_encoding
      end

      def settings
		::Kernel::warn("[DEBUG] >>> Entering settings()")
        app.settings
      end

      def rewind
		::Kernel::warn("[DEBUG] >>> Entering rewind()")
        @pos = @lineno = 0
      end

      def not_open_for_reading(*)
		::Kernel::warn("[DEBUG] >>> Entering not_open_for_reading()")
        raise IOError, 'not opened for reading'
      end

      alias bytes         not_open_for_reading
      alias eof?          not_open_for_reading
      alias eof           not_open_for_reading
      alias getbyte       not_open_for_reading
      alias getc          not_open_for_reading
      alias gets          not_open_for_reading
      alias read          not_open_for_reading
      alias read_nonblock not_open_for_reading
      alias readbyte      not_open_for_reading
      alias readchar      not_open_for_reading
      alias readline      not_open_for_reading
      alias readlines     not_open_for_reading
      alias readpartial   not_open_for_reading
      alias sysread       not_open_for_reading
      alias ungetbyte     not_open_for_reading
      alias ungetc        not_open_for_reading
      private :not_open_for_reading

      def enum_not_open_for_reading(*)
		::Kernel::warn("[DEBUG] >>> Entering enum_not_open_for_reading()")
        not_open_for_reading if block_given?
		::Kernel::warn("[DEBUG] <<< Exiting enum_not_open_for_reading()")
        enum_for(:not_open_for_reading)
      end

      alias chars     enum_not_open_for_reading
      alias each_line enum_not_open_for_reading
      alias each_byte enum_not_open_for_reading
      alias each_char enum_not_open_for_reading
      alias lines     enum_not_open_for_reading
      undef enum_not_open_for_reading

      def dummy(*) end
      alias flush             dummy
      alias fsync             dummy
      alias internal_encoding dummy
      alias pid               dummy
      undef dummy

      def seek(*)
		::Kernel::warn("[DEBUG] >>> Entering seek()")
        0
      end

      alias sysseek seek

      def sync
		::Kernel::warn("[DEBUG] >>> Entering sync()")
        true
      end

      def tty?
		::Kernel::warn("[DEBUG] >>> Entering tty?()")
        false
      end

      alias isatty tty?
    end
  end

  helpers Streaming
end
