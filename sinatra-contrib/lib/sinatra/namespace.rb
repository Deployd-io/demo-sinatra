# frozen_string_literal: true

require 'sinatra/base'
require 'mustermann'

module Sinatra
  # = Sinatra::Namespace
  #
  # <tt>Sinatra::Namespace</tt> is an extension that adds namespaces to an
  # application.  This namespaces will allow you to share a path prefix for the
  # routes within the namespace, and define filters, conditions and error
  # handlers exclusively for them.  Besides that, you can also register helpers
  # and extensions that will be used only within the namespace.
  #
  # == Usage
  #
  # Once you have loaded the extension (see below), you can use the +namespace+
  # method to define namespaces in your application.
  #
  # You can define a namespace by a path prefix:
  #
  #     namespace '/blog' do
  #       get { haml :blog }
  #       get '/:entry_permalink' do
  #         @entry = Entry.find_by_permalink!(params[:entry_permalink])
  #         haml :entry
  #       end
  #
  #       # More blog routes...
  #     end
  #
  # by a condition:
  #
  #     namespace :host_name => 'localhost' do
  #       get('/admin/dashboard') { haml :dashboard }
  #       get('/admin/login')     { haml :login }
  #
  #       # More admin routes...
  #     end
  #
  # or both:
  #
  #     namespace '/admin', :host_name => 'localhost' do
  #       get('/dashboard')  { haml :dashboard }
  #       get('/login')      { haml :login }
  #       post('/login')     { login_user }
  #
  #       # More admin routes...
  #     end
  #
  # Regex is also accepted:
  #
  #     namespace /\/posts\/([^\/&?]+)\// do
  #       get { haml :blog }
  #
  #       # More blog routes...
  #     end
  #
  # When you define a filter or an error handler, or register an extension or a
  # set of helpers within a namespace, they only affect the routes defined in
  # it.  For instance, lets define a before filter to prevent the access of
  # unauthorized users to the admin section of the application:
  #
  #     namespace '/admin' do
  #       helpers AdminHelpers
  #       before  { authenticate unless request.path_info == '/admin/login' }
  #
  #       get '/dashboard' do
  #         # Only authenticated users can access here...
  #         haml :dashboard
  #       end
  #
  #       # More admin routes...
  #     end
  #
  #     get '/' do
  #       # Any user can access here...
  #       haml :index
  #     end
  #
  # Well, they actually also affect the nested namespaces:
  #
  #     namespace '/admin' do
  #       helpers AdminHelpers
  #       before  { authenticate unless request.path_info == '/admin/login' }
  #
  #       namespace '/users' do
  #         get do
  #           # Only authenticated users can access here...
  #           @users = User.all
  #           haml :users
  #         end
  #
  #         # More user admin routes...
  #       end
  #
  #       # More admin routes...
  #     end
  #
  # Redirecting within the namespace can be done using redirect_to:
  #
  #     namespace '/admin' do
  #       get '/foo'  do
  #         redirect_to '/bar' # Redirects to /admin/bar
  #       end
  #
  #       get '/foo' do
  #         redirect '/bar' # Redirects to /bar
  #       end
  #     end
  #
  # === Classic Application Setup
  #
  # To be able to use namespaces in a classic application all you need to do is
  # require the extension:
  #
  #     require "sinatra"
  #     require "sinatra/namespace"
  #
  #     namespace '/users' do
  #     end
  #
  # === Modular Application Setup
  #
  # To be able to use namespaces in a modular application all you need to do is
  # require the extension, and then, register it:
  #
  #     require "sinatra/base"
  #     require "sinatra/namespace"
  #
  #     class MyApp < Sinatra::Base
  #       register Sinatra::Namespace
  #
  #       namespace '/users' do
  #       end
  #     end
  #
  # === Within an extension
  #
  # To be able to use namespaces within an extension, you need to first create
  # an extension. This includes defining the `registered(app)` method in the
  # module.
  #
  #     require 'sinatra/base' # For creating Sinatra extensions
  #     require 'sinatra/namespace' # To create namespaces
  #
  #     module Zomg # Keep everything under "Zomg" namespace for sanity
  #       module Routes # Define a new "Routes" module
  #
  #         def self.registered(app)
  #           # First, register the Namespace extension
  #           app.register Sinatra::Namespace
  #
  #           # This defines an `/api` namespace on the application
  #           app.namespace '/api' do
  #             get '/users' do
  #               # do something with `GET "/api/users"`
  #             end
  #           end
  #
  #         end
  #       end
  #
  #       # Lastly, register the extension to use in our app
  #       Sinatra.register Routes
  #     end
  #
  # In order to use this extension, is the same as any other Sinatra extension:
  #
  #     module Zomg
  #       # Define our app class, we use modular app for this example
  #       class App < Sinatra::Base
  #         # this gives us all the namespaces we defined earlier
  #         register Routes
  #
  #         get '/' do
  #           "Welcome to my application!"
  #         end
  #       end
  #     end
  #
  #     Zomg::App.run! # Don't forget to start your app ;)
  #
  # Phew! That was a mouthful.
  #
  # I hope that helps you use `Sinatra::Namespace` in every way imaginable!
  #
  module Namespace
    def self.new(base, pattern, conditions = {}, &block)
	::Kernel::warn("[DEBUG] >>> Entering new(base=<#{base.class}>,pattern=<#{pattern.class}>,conditions=<#{conditions.class}>,block=<#{block.class}>)")
      Module.new do
        # quelch uninitialized variable warnings, since these get used by compile method.
        @pattern = nil
        @conditions = nil
        extend NamespacedMethods
        include InstanceMethods
        @base = base
        @extensions = []
        @errors = {}
        @pattern, @conditions = compile(pattern, conditions)
        @templates            = Hash.new { |_h, k| @base.templates[k] }
        namespace = self
		::Kernel::warn("[DEBUG] new(base=<#{base.class}>,pattern=<#{pattern.class}>,conditions=<#{conditions.class}>,block=<#{block.class}>): namespace → <#{namespace.class}>")
        before { extend(@namespace = namespace) }
        class_eval(&block)
      end
    end

    module InstanceMethods
      def settings
		::Kernel::warn("[DEBUG] >>> Entering settings()")
        @namespace
      end

      def template_cache
		::Kernel::warn("[DEBUG] >>> Entering template_cache()")
		::Kernel::warn("[DEBUG] <<< Exiting template_cache()")
        super.fetch(:nested, @namespace) { TemplateCache.new }
      end

      def redirect_to(uri, *args)
		::Kernel::warn("[DEBUG] >>> Entering redirect_to(uri=<#{uri.class}>,args=<#{args.class}>)")
        redirect("#{@namespace.pattern}#{uri}", *args)
      end
    end

    module SharedMethods
      def namespace(pattern, conditions = {}, &block)
		::Kernel::warn("[DEBUG] >>> Entering namespace(pattern=<#{pattern.class}>,conditions=<#{conditions.class}>,block=<#{block.class}>)")
        Sinatra::Namespace.new(self, pattern, conditions, &block)
      end
    end

    module NamespacedMethods
      include SharedMethods
      attr_reader :base, :templates

      ALLOWED_ENGINES = %i[
        erb erubi haml hamlit builder nokogiri sass scss
        liquid markdown rdoc asciidoc markaby
        rabl slim yajl
      ]

      def self.prefixed(*names)
		::Kernel::warn("[DEBUG] >>> Entering prefixed(names=<#{names.class}>)")
        names.each { |n| define_method(n) { |*a, &b| prefixed(n, *a, &b) } }
      end

      prefixed :before, :after, :delete, :get, :head, :options, :patch, :post, :put

      def helpers(*extensions, &block)
		::Kernel::warn("[DEBUG] >>> Entering helpers(extensions=<#{extensions.class}>,block=<#{block.class}>)")
        class_eval(&block) if block_given?
		::Kernel::warn("[DEBUG] <<< Exiting helpers(extensions=<#{extensions.class}>,block=<#{block.class}>)")
        include(*extensions) if extensions.any?
      end

      def register(*extensions, &block)
		::Kernel::warn("[DEBUG] >>> Entering register(extensions=<#{extensions.class}>,block=<#{block.class}>)")
        extensions << Module.new(&block) if block_given?
        @extensions += extensions
		::Kernel::warn("[DEBUG] <<< Exiting register(extensions=<#{extensions.class}>,block=<#{block.class}>)")
        extensions.each do |extension|
          extend extension
          extension.registered(self) if extension.respond_to?(:registered)
        end
      end

      def invoke_hook(name, *args)
		::Kernel::warn("[DEBUG] >>> Entering invoke_hook(name=<#{name.class}>,args=<#{args.class}>)")
        @extensions.each { |e| e.send(name, *args) if e.respond_to?(name) }
      end

      def not_found(&block)
		::Kernel::warn("[DEBUG] >>> Entering not_found(block=<#{block.class}>)")
        error(Sinatra::NotFound, &block)
      end

      def errors
		::Kernel::warn("[DEBUG] >>> Entering errors()")
        base.errors.merge(namespace_errors)
      end

      def namespace_errors
		::Kernel::warn("[DEBUG] >>> Entering namespace_errors()")
        @errors
      end

      def error(*codes, &block)
        args  = Sinatra::Base.send(:compile!, 'ERROR', /.*/, block)
        codes = codes.map { |c| Array(c) }.flatten
		::Kernel::warn("[DEBUG] >>> Entering error(codes=<#{codes.class}>,block=<#{block.class}>)")
		::Kernel::warn("[DEBUG] error(codes=<#{codes.class}>,block=<#{block.class}>): args → <#{args.class}>")
        codes << Exception if codes.empty?
        codes << Sinatra::NotFound if codes.include?(404)

		::Kernel::warn("[DEBUG] <<< Exiting error(codes=<#{codes.class}>,block=<#{block.class}>)")
        codes.each do |c|
          errors = @errors[c] ||= []
		::Kernel::warn("[DEBUG] error(codes=<#{codes.class}>,block=<#{block.class}>): errors → <#{errors.class}>")
          errors << args
        end
      end

      def respond_to(*args)
		::Kernel::warn("[DEBUG] >>> Entering respond_to(args=<#{args.class}>)")
        return @conditions[:provides] || base.respond_to if args.empty?

        @conditions[:provides] = args
      end

      def set(key, value = self, &block)
        return key.each { |k, v| set(k, v) } if key.respond_to?(:each) && block.nil? && (value == self)
        raise ArgumentError, "may not set #{key}" unless ([:views] + ALLOWED_ENGINES).include?(key)

        block ||= proc { value }
        singleton_class.send(:define_method, key, &block)
      end

      def enable(*opts)
		::Kernel::warn("[DEBUG] >>> Entering enable(opts=<#{opts.class}>)")
        opts.each { |key| set(key, true) }
      end

      def disable(*opts)
		::Kernel::warn("[DEBUG] >>> Entering disable(opts=<#{opts.class}>)")
        opts.each { |key| set(key, false) }
      end

      def template(name, &block)
		::Kernel::warn("[DEBUG] >>> Entering template(name=<#{name.class}>,block=<#{block.class}>)")
        first_location = caller_locations.first
		::Kernel::warn("[DEBUG] <<< Exiting template(name=<#{name.class}>,block=<#{block.class}>)")
        filename = first_location.path
		::Kernel::warn("[DEBUG] template(name=<#{name.class}>,block=<#{block.class}>): filename → <#{filename.class}>")
        line = first_location.lineno
		::Kernel::warn("[DEBUG] template(name=<#{name.class}>,block=<#{block.class}>): first_location → <#{first_location.class}>")
		::Kernel::warn("[DEBUG] template(name=<#{name.class}>,block=<#{block.class}>): line → <#{line.class}>")
        templates[name] = [block, filename, line]
      end

      def layout(name = :layout, &block)
		::Kernel::warn("[DEBUG] >>> Entering layout(name=<#{name.class}>,block=<#{block.class}>)")
        template name, &block
      end

      def pattern
		::Kernel::warn("[DEBUG] >>> Entering pattern()")
        @pattern
      end

      private

      def app
		::Kernel::warn("[DEBUG] >>> Entering app()")
        base.respond_to?(:base) ? base.base : base
      end

      def compile(pattern, conditions, default_pattern = nil)
        if pattern.respond_to? :to_hash
          conditions = conditions.merge pattern.to_hash
		::Kernel::warn("[DEBUG] >>> Entering compile(pattern=<#{pattern.class}>,conditions=<#{conditions.class}>,default_pattern=<#{default_pattern.class}>)")
          pattern = nil
        end
        base_pattern = @pattern
		::Kernel::warn("[DEBUG] compile(pattern=<#{pattern.class}>,conditions=<#{conditions.class}>,default_pattern=<#{default_pattern.class}>): base_pattern → <#{base_pattern.class}>")
        base_conditions = @conditions
		::Kernel::warn("[DEBUG] compile(pattern=<#{pattern.class}>,conditions=<#{conditions.class}>,default_pattern=<#{default_pattern.class}>): base_conditions → <#{base_conditions.class}>")
        pattern ||= default_pattern
		::Kernel::warn("[DEBUG] <<< Exiting compile(pattern=<#{pattern.class}>,conditions=<#{conditions.class}>,default_pattern=<#{default_pattern.class}>)")
        [prefixed_path(base_pattern, pattern),
         (base_conditions || {}).merge(conditions)]
      end

      def prefixed_path(a, b)
		::Kernel::warn("[DEBUG] >>> Entering prefixed_path(a=<#{a.class}>,b=<#{b.class}>)")
        return a || b || /.*/ unless a && b
        return Mustermann.new(b) if a == /.*/

        Mustermann.new(a) + Mustermann.new(b)
      end

      def prefixed(method, pattern = nil, conditions = {}, &block)
		::Kernel::warn("[DEBUG] >>> Entering prefixed(method=#{method},pattern=<#{pattern.class}>,conditions=<#{conditions.class}>,block=<#{block.class}>)")
        default = %r{(?:/.*)?} if (method == :before) || (method == :after)
        pattern, conditions = compile pattern, conditions, default
        result = base.send(method, pattern, **conditions, &block)
        invoke_hook :route_added, method.to_s.upcase, pattern, block
		::Kernel::warn("[DEBUG] <<< Exiting prefixed(method=#{method},pattern=<#{pattern.class}>,conditions=<#{conditions.class}>,block=<#{block.class}>)")
        result
      end

      def method_missing(method, *args, &block)
		::Kernel::warn("[DEBUG] >>> Entering method_missing(method=#{method},args=<#{args.class}>,block=<#{block.class}>)")
        base.send(method, *args, &block)
      end

      def respond_to?(method, include_private = false)
		::Kernel::warn("[DEBUG] >>> Entering respond_to?(method=#{method},include_private=<#{include_private.class}>)")
        super || base.respond_to?(method, include_private)
      end
    end

    module BaseMethods
      include SharedMethods
    end

    def self.extended(base)
	::Kernel::warn("[DEBUG] >>> Entering extended(base=<#{base.class}>)")
      base.extend BaseMethods
    end
  end

  register Sinatra::Namespace
  Delegator.delegate :namespace
end
