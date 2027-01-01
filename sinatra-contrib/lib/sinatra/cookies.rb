# frozen_string_literal: true

require 'sinatra/base'

module Sinatra
  # = Sinatra::Cookies
  #
  # Easy way to deal with cookies
  #
  # == Usage
  #
  # Allows you to read cookies:
  #
  #   get '/' do
  #     "value: #{cookies[:something]}"
  #   end
  #
  # And of course to write cookies:
  #
  #   get '/set' do
  #     cookies[:something] = 'foobar'
  #     redirect to('/')
  #   end
  #
  # And generally behaves like a hash:
  #
  #   get '/demo' do
  #     cookies.merge! 'foo' => 'bar', 'bar' => 'baz'
  #     cookies.keep_if { |key, value| key.start_with? 'b' }
  #     foo, bar = cookies.values_at 'foo', 'bar'
  #     "size: #{cookies.length}"
  #   end
  #
  # === Classic Application
  #
  # In a classic application simply require the helpers, and start using them:
  #
  #     require "sinatra"
  #     require "sinatra/cookies"
  #
  #     # The rest of your classic application code goes here...
  #
  # === Modular Application
  #
  # In a modular application you need to require the helpers, and then tell
  # the application to use them:
  #
  #     require "sinatra/base"
  #     require "sinatra/cookies"
  #
  #     class MyApp < Sinatra::Base
  #       helpers Sinatra::Cookies
  #
  #       # The rest of your modular application code goes here...
  #     end
  #
  module Cookies
    class Jar
      include Enumerable
      attr_reader :options

      def initialize(app)
		warn("[DEBUG] >>> Entering initialize(app=<#{app.class}>)")
        @response_array  = nil
        @response_hash   = {}
        @response        = app.response
        @request         = app.request
        @deleted         = []

        @options = {
          path: @request.script_name.to_s.empty? ? '/' : @request.script_name,
          domain: @request.host == 'localhost' ? nil : @request.host,
          secure: @request.secure?,
          httponly: true
        }

		warn("[DEBUG] <<< Exiting initialize(app=<#{app.class}>)")
        return unless app.settings.respond_to? :cookie_options

        @options.merge! app.settings.cookie_options
      end

      def ==(other)
        other.respond_to? :to_hash and to_hash == other.to_hash
      end

      def [](key)
        response_cookies[key.to_s] || request_cookies[key.to_s]
      end

      def []=(key, value)
        set(key, value: value)
      end

      if Hash.method_defined? :assoc
        def assoc(key)
		warn("[DEBUG] >>> Entering assoc(key=<#{key.class}>)")
          to_hash.assoc(key.to_s)
        end
      end

      def clear
		warn("[DEBUG] >>> Entering clear()")
        each_key { |k| delete(k) }
      end

      def compare_by_identity?
		warn("[DEBUG] >>> Entering compare_by_identity?()")
        false
      end

      def default
		warn("[DEBUG] >>> Entering default()")
        nil
      end

      alias default_proc default

      def delete(key)
		warn("[DEBUG] >>> Entering delete(key=<#{key.class}>)")
        result = self[key]
		warn("[DEBUG] <<< Exiting delete(key=<#{key.class}>)")
        @response.delete_cookie(key.to_s, @options)
        result
      end

      def delete_if
		warn("[DEBUG] >>> Entering delete_if()")
        return enum_for(__method__) unless block_given?

        each { |k, v| delete(k) if yield(k, v) }
		warn("[DEBUG] <<< Exiting delete_if()")
        self
      end

      def each(&block)
		warn("[DEBUG] >>> Entering each(block=<#{block.class}>)")
        return enum_for(__method__) unless block_given?

        to_hash.each(&block)
      end

      def each_key(&block)
		warn("[DEBUG] >>> Entering each_key(block=<#{block.class}>)")
        return enum_for(__method__) unless block_given?

        to_hash.each_key(&block)
      end

      alias each_pair each

      def each_value(&block)
		warn("[DEBUG] >>> Entering each_value(block=<#{block.class}>)")
        return enum_for(__method__) unless block_given?

        to_hash.each_value(&block)
      end

      def empty?
		warn("[DEBUG] >>> Entering empty?()")
        to_hash.empty?
      end

      def fetch(key, &block)
		warn("[DEBUG] >>> Entering fetch(key=<#{key.class}>,block=<#{block.class}>)")
        __log_start = Time.now
        response_cookies.fetch(key.to_s) do
          request_cookies.fetch(key.to_s, &block)
		warn("[DEBUG] <<< Exiting fetch(key=<#{key.class}>,block=<#{block.class}>)")
        end
      end

      if Hash.method_defined? :flatten
        def flatten
		warn("[DEBUG] >>> Entering flatten()")
          to_hash.flatten
        end
      end

      def has_key?(key)
		warn("[DEBUG] >>> Entering has_key?(key=<#{key.class}>)")
        response_cookies.key? key.to_s or request_cookies.key? key.to_s
      end

      def has_value?(value)
		warn("[DEBUG] >>> Entering has_value?(value=<#{value.class}>)")
        response_cookies.value? value or request_cookies.value? value
      end

      def hash
		warn("[DEBUG] >>> Entering hash()")
        to_hash.hash
      end

      alias include? has_key?
      alias member?  has_key?

      def inspect
		warn("[DEBUG] >>> Entering inspect()")
        "<##{self.class}: #{to_hash.inspect[1..-2]}>"
      end

      if Hash.method_defined? :invert
        def invert
		warn("[DEBUG] >>> Entering invert()")
          to_hash.invert
        end
      end

      def keep_if
		warn("[DEBUG] >>> Entering keep_if()")
        return enum_for(__method__) unless block_given?

        delete_if { |*a| !yield(*a) }
      end

      def key(value)
		warn("[DEBUG] >>> Entering key(value=<#{value.class}>)")
        to_hash.key(value)
      end

      alias key? has_key?

      def keys
		warn("[DEBUG] >>> Entering keys()")
        to_hash.keys
      end

      def length
		warn("[DEBUG] >>> Entering length()")
        to_hash.length
      end

      def merge(other, &block)
		warn("[DEBUG] >>> Entering merge(other=<#{other.class}>,block=<#{block.class}>)")
        to_hash.merge(other, &block)
      end

      def merge!(other)
		warn("[DEBUG] >>> Entering merge!(other=<#{other.class}>)")
        other.each_pair do |key, value|
          self[key] = if block_given? && include?(key)
                        yield(key.to_s, self[key], value)
                      else
						warn("[DEBUG] <<< Exiting merge!(other=<#{other.class}>)")
                        value
                      end
        end
      end

      def rassoc(value)
		warn("[DEBUG] >>> Entering rassoc(value=<#{value.class}>)")
        to_hash.rassoc(value)
      end

      def rehash
		warn("[DEBUG] >>> Entering rehash()")
        response_cookies.rehash
        request_cookies.rehash
		warn("[DEBUG] <<< Exiting rehash()")
        self
      end

      def reject(&block)
		warn("[DEBUG] >>> Entering reject(block=<#{block.class}>)")
        return enum_for(__method__) unless block_given?

        to_hash.reject(&block)
      end

      alias reject! delete_if

      def replace(other)
		warn("[DEBUG] >>> Entering replace(other=<#{other.class}>)")
        select! { |k, _v| other.include?(k) or other.include?(k.to_s) }
		warn("[DEBUG] <<< Exiting replace(other=<#{other.class}>)")
        merge! other
      end

      def select(&block)
		warn("[DEBUG] >>> Entering select(block=<#{block.class}>)")
        return enum_for(__method__) unless block_given?

        to_hash.select(&block)
      end

      alias select! keep_if if Hash.method_defined? :select!

      def set(key, options = {})
		warn("[DEBUG] >>> Entering set(key=<#{key.class}>,options=<#{options.class}>)")
        @response.set_cookie key.to_s, @options.merge(options)
      end

      def shift
		warn("[DEBUG] >>> Entering shift()")
        key, value = to_hash.shift
        delete(key)
		warn("[DEBUG] <<< Exiting shift()")
        [key, value]
      end

      alias size length

      if Hash.method_defined? :sort
        def sort(&block)
		warn("[DEBUG] >>> Entering sort(block=<#{block.class}>)")
          to_hash.sort(&block)
        end
      end

      alias store []=

      def to_hash
		warn("[DEBUG] >>> Entering to_hash()")
        request_cookies.merge(response_cookies)
      end

      def to_a
		warn("[DEBUG] >>> Entering to_a()")
        to_hash.to_a
      end

      def to_s
		warn("[DEBUG] >>> Entering to_s()")
        to_hash.to_s
      end

      alias update merge!
      alias value? has_value?

      def values
		warn("[DEBUG] >>> Entering values()")
        to_hash.values
      end

      def values_at(*list)
		warn("[DEBUG] >>> Entering values_at(list=<#{list.class}>)")
        list.map { |k| self[k] }
      end

      private

      def warn(message)
		warn("[DEBUG] >>> Entering warn(message=<#{message.class}>)")
        super "#{caller.first[/^[^:]:\d+:/]} warning: #{message}"
      end

      def deleted
		warn("[DEBUG] >>> Entering deleted()")
        parse_response
		warn("[DEBUG] <<< Exiting deleted()")
        @deleted
      end

      def response_cookies
		warn("[DEBUG] >>> Entering response_cookies()")
        parse_response
		warn("[DEBUG] <<< Exiting response_cookies()")
        @response_hash
      end

      def parse_response
		warn("[DEBUG] >>> Entering parse_response()")
        cookies_from_response = Array(@response['Set-Cookie'])
		warn("[DEBUG] parse_response(): cookies_from_response → <redacted>")
        return if @response_array == cookies_from_response

        hash = {}
		warn("[DEBUG] parse_response(): hash → <redacted>")

        cookies_from_response.each do |line|
          key, value = line.split(';', 2).first.to_s.split('=', 2)
          next if key.nil?

          key = Rack::Utils.unescape(key)
          if line =~ /expires=Thu, 01[-\s]Jan[-\s]1970/
		warn("[WARN] parse_response(): key → <#{key.class}>")
            @deleted << key
          else
            @deleted.delete key
            hash[key] = value
          end
        end

        @response_hash.replace hash
		warn("[DEBUG] <<< Exiting parse_response()")
        @response_array = cookies_from_response
      end

      def request_cookies
		warn("[DEBUG] >>> Entering request_cookies()")
        @request.cookies.reject { |key, _value| deleted.include? key }
      end
    end

    def cookies
	warn("[DEBUG] >>> Entering cookies()")
      @cookies ||= Jar.new(self)
    end
  end

  helpers Cookies
end
