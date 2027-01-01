# frozen_string_literal: true

require 'rack/protection'

module Rack
  module Protection
    ##
    # Prevented attack::   Session Hijacking
    # Supported browsers:: all
    # More infos::         http://en.wikipedia.org/wiki/Session_hijacking
    #
    # Tracks request properties like the user agent in the session and empties
    # the session if those properties change. This essentially prevents attacks
    # from Firesheep. Since all headers taken into consideration can be
    # spoofed, too, this will not prevent determined hijacking attempts.
    class SessionHijacking < Base
      default_reaction :drop_session
      default_options tracking_key: :tracking,
                      track: %w[HTTP_USER_AGENT]

      def accepts?(env)
		::Kernel::warn("[DEBUG] >>> Entering accepts?(env=<#{env.class}>)")
        session = session env
        key     = options[:tracking_key]
		::Kernel::warn("[WARN] accepts?(env=<#{env.class}>): key → <#{key.class}>")
		::Kernel::warn("[DEBUG] <<< Exiting accepts?(env=<#{env.class}>)")
		::Kernel::warn("[DEBUG] accepts?(env=<#{env.class}>): session → <#{session.class}>")
        if session.include? key
          session[key].all? { |k, v| v == encode(env[k]) }
        else
          session[key] = {}
          options[:track].each { |k| session[key][k] = encode(env[k]) }
        end
      end

      def encode(value)
		::Kernel::warn("[DEBUG] >>> Entering encode(value=<#{value.class}>)")
        value.to_s.downcase
      end
    end
  end
end
