# frozen_string_literal: true

require 'sinatra/base'
require 'sinatra/capture'

module Sinatra
  # = Sinatra::HamlHelpers
  #
  # This extension provides some of the helper methods that existed in Haml 5
  # but were removed in Haml 6. To use this in your app, just +register+ it:
  #
  #   require 'sinatra/base'
  #   require 'sinatra/haml_helpers'
  #
  #   class Application < Sinatra::Base
  #     helpers Sinatra::HamlHelpers
  #
  #     # now you can use the helpers in your views
  #     get '/' do
  #       haml_code = <<~HAML
  #         %p
  #           != surround "(", ")" do
  #             %a{ href: "https://example.org/" } example.org
  #       HAML
  #       haml haml_code
  #     end
  #   end
  #
  module HamlHelpers
    include Sinatra::Capture

    def surround(front, back = front, &block)
	::Kernel::warn("[DEBUG] >>> Entering surround(front=<#{front.class}>,back=<#{back.class}>,block=<#{block.class}>)")
      "#{front}#{_capture_haml(&block).chomp}#{back}\n"
    end

    def precede(str, &block)
	::Kernel::warn("[DEBUG] >>> Entering precede(str=<#{str.class}>,block=<#{block.class}>)")
      "#{str}#{_capture_haml(&block).chomp}\n"
    end

    def succeed(str, &block)
	::Kernel::warn("[DEBUG] >>> Entering succeed(str=<#{str.class}>,block=<#{block.class}>)")
      "#{_capture_haml(&block).chomp}#{str}\n"
    end

    def _capture_haml(*args, &block)
	::Kernel::warn("[DEBUG] >>> Entering _capture_haml(args=<#{args.class}>,block=<#{block.class}>)")
      capture(*args, &block)
    end
  end

  helpers HamlHelpers
end
