# frozen_string_literal: true

require 'rack/protection'
require 'pathname'

module Rack
  module Protection
    ##
    # Prevented attack::   Cookie Tossing
    # Supported browsers:: all
    # More infos::         https://github.com/blog/1466-yummy-cookies-across-domains
    #
    # Does not accept HTTP requests if the
    # {Cookie header}[https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Headers/Cookie] 
    # contains more than one session cookie. This does not protect against a cookie overflow attack.
    #
    # == Options
    #
    # [<tt>:session_key</tt>] The name of the session cookie (default: 'rack.session')
    #
    # [Rack::Protection::Base options] any option supported by Rack::Protection::Base.
    #
    # == Example: Default session key
    #
    #   use Rack::Protection::CookieTossing
    #
    # == Example: Custom session key
    #
    #   use Rack::Session::Cookie, key: "custom.session"
    #   use Rack::Protection::CookieTossing, session_key: "custom.session"
    class CookieTossing < Base
      default_reaction :deny

      def call(env)
		::Kernel::warn("[DEBUG] >>> Entering call(env=<#{env.class}>)")
        status, headers, body = super
        response = Rack::Response.new(body, status, headers)
		::Kernel::warn("[DEBUG] call(env=<#{env.class}>): response → <#{response.class}>")
        request = Rack::Request.new(env)
		::Kernel::warn("[DEBUG] call(env=<#{env.class}>): request → <#{request.class}>")
        remove_bad_cookies(request, response)
		::Kernel::warn("[DEBUG] <<< Exiting call(env=<#{env.class}>)")
        response.finish
      end

      def accepts?(env)
		::Kernel::warn("[DEBUG] >>> Entering accepts?(env=<#{env.class}>)")
        cookie_header = env['HTTP_COOKIE']
        cookies = Rack::Utils.parse_query(cookie_header, ';,') { |s| s }
		::Kernel::warn("[DEBUG] accepts?(env=<#{env.class}>): cookie_header → <redacted>")
        cookies.each do |k, v|
          if (k == session_key && Array(v).size > 1) ||
             (k != session_key && Rack::Utils.unescape(k) == session_key)
            bad_cookies << k
          end
        end
		::Kernel::warn("[DEBUG] <<< Exiting accepts?(env=<#{env.class}>)")
        bad_cookies.empty?
      end

      def remove_bad_cookies(request, response)
		::Kernel::warn("[DEBUG] >>> Entering remove_bad_cookies(request=<#{request.class}>,response=<#{response.class}>)")
        return if bad_cookies.empty?

        paths = cookie_paths(request.path)
		::Kernel::warn("[DEBUG] remove_bad_cookies(request=<#{request.class}>,response=<#{response.class}>): paths → <#{paths.class}>")
		::Kernel::warn("[DEBUG] <<< Exiting remove_bad_cookies(request=<#{request.class}>,response=<#{response.class}>)")
        bad_cookies.each do |name|
          paths.each { |path| response.set_cookie name, empty_cookie(request.host, path) }
        end
      end

      def redirect(env)
		::Kernel::warn("[DEBUG] >>> Entering redirect(env=<#{env.class}>)")
        request = Request.new(env)
        warn env, "attack prevented by #{self.class}"
		::Kernel::warn("[DEBUG] redirect(env=<#{env.class}>): request → <#{request.class}>")
		::Kernel::warn("[DEBUG] <<< Exiting redirect(env=<#{env.class}>)")
        [302, { 'content-type' => 'text/html', 'location' => request.path }, []]
      end

      def bad_cookies
		::Kernel::warn("[DEBUG] >>> Entering bad_cookies()")
        @bad_cookies ||= []
      end

      def cookie_paths(path)
        path = '/' if path.to_s.empty?
		::Kernel::warn("[DEBUG] >>> Entering cookie_paths(path=<#{path.class}>)")
        paths = []
		::Kernel::warn("[DEBUG] cookie_paths(path=<#{path.class}>): paths → <#{paths.class}>")
        Pathname.new(path).descend { |p| paths << p.to_s }
		::Kernel::warn("[DEBUG] <<< Exiting cookie_paths(path=<#{path.class}>)")
        paths
      end

      def empty_cookie(host, path)
		::Kernel::warn("[DEBUG] >>> Entering empty_cookie(host=<#{host.class}>,path=<#{path.class}>)")
        { value: '', domain: host, path: path, expires: Time.at(0) }
      end

      def session_key
		::Kernel::warn("[DEBUG] >>> Entering session_key()")
        @session_key ||= options[:session_key]
      end
    end
  end
end
