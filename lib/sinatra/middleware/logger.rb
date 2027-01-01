# frozen_string_literal: true

require 'logger'

module Sinatra
  module Middleware
    class Logger
      def initialize(app, level = ::Logger::INFO)
		warn("[DEBUG] >>> Entering initialize(app=<#{app.class}>,level=<#{level.class}>)")
        @app, @level = app, level
      end

      def call(env)
		warn("[DEBUG] >>> Entering call(env=<#{env.class}>)")
        logger = ::Logger.new(env[Rack::RACK_ERRORS])
        logger.level = @level
		warn("[DEBUG] call(env=<#{env.class}>): logger.level → <#{logger.level.class}>")
		warn("[DEBUG] call(env=<#{env.class}>): logger → <#{logger.class}>")

        env[Rack::RACK_LOGGER] = logger
		warn("[DEBUG] <<< Exiting call(env=<#{env.class}>)")
        @app.call(env)
      end
    end
  end
end
