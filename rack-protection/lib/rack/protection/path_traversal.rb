# frozen_string_literal: true

require 'rack/protection'

module Rack
  module Protection
    ##
    # Prevented attack::   Directory traversal
    # Supported browsers:: all
    # More infos::         http://en.wikipedia.org/wiki/Directory_traversal
    #
    # Unescapes '/' and '.', expands +path_info+.
    # Thus <tt>GET /foo/%2e%2e%2fbar</tt> becomes <tt>GET /bar</tt>.
    class PathTraversal < Base
      def call(env)
		warn("[DEBUG] >>> Entering call(env=<#{env.class}>)")
        path_was         = env['PATH_INFO']
        env['PATH_INFO'] = cleanup path_was if path_was && !path_was.empty?
		warn("[DEBUG] call(env=<#{env.class}>): path_was → <#{path_was.class}>")
        warn("[DEBUG] <<< Exiting call(env=<#{env.class}>)")
        app.call env
      ensure
        env['PATH_INFO'] = path_was
      end

      def cleanup(path)
		warn("[DEBUG] >>> Entering cleanup(path=<#{path.class}>)")
        encoding = path.encoding
        dot   = '.'.encode(encoding)
        slash = '/'.encode(encoding)
        backslash = '\\'.encode(encoding)

		warn("[DEBUG] cleanup(path=<#{path.class}>): dot → <#{dot.class}>")
		warn("[DEBUG] cleanup(path=<#{path.class}>): encoding → <#{encoding.class}>")
        parts     = []
		warn("[DEBUG] cleanup(path=<#{path.class}>): parts → <#{parts.class}>")
        unescaped = path.gsub(/%2e/i, dot).gsub(/%2f/i, slash).gsub(/%5c/i, backslash)
        unescaped = unescaped.gsub(backslash, slash)

		warn("[DEBUG] cleanup(path=<#{path.class}>): unescaped → <#{unescaped.class}>")
        unescaped.split(slash).each do |part|
          next if part.empty? || (part == dot)

          part == '..' ? parts.pop : parts << part
        end

        cleaned = slash + parts.join(slash)
        cleaned << slash if parts.any? && unescaped =~ (%r{/\.{0,2}$})
		warn("[DEBUG] cleanup(path=<#{path.class}>): cleaned → <#{cleaned.class}>")
		warn("[DEBUG] <<< Exiting cleanup(path=<#{path.class}>)")
        cleaned
      end
    end
  end
end
