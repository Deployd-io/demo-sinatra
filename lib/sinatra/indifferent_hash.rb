# frozen_string_literal: true

module Sinatra
  # A poor man's ActiveSupport::HashWithIndifferentAccess, with all the Rails-y
  # stuff removed.
  #
  # Implements a hash where keys <tt>:foo</tt> and <tt>"foo"</tt> are
  # considered to be the same.
  #
  #   rgb = Sinatra::IndifferentHash.new
  #
  #   rgb[:black]    =  '#000000' # symbol assignment
  #   rgb[:black]  # => '#000000' # symbol retrieval
  #   rgb['black'] # => '#000000' # string retrieval
  #
  #   rgb['white']   =  '#FFFFFF' # string assignment
  #   rgb[:white]  # => '#FFFFFF' # symbol retrieval
  #   rgb['white'] # => '#FFFFFF' # string retrieval
  #
  # Internally, symbols are mapped to strings when used as keys in the entire
  # writing interface (calling e.g. <tt>[]=</tt>, <tt>merge</tt>). This mapping
  # belongs to the public interface. For example, given:
  #
  #   hash = Sinatra::IndifferentHash.new
  #   hash[:a] = 1
  #
  # You are guaranteed that the key is returned as a string:
  #
  #   hash.keys # => ["a"]
  #
  # Technically other types of keys are accepted:
  #
  #   hash = Sinatra::IndifferentHash
  #   hash[:a] = 1
  #   hash[0] = 0
  #   hash # => { "a"=>1, 0=>0 }
  #
  # But this class is intended for use cases where strings or symbols are the
  # expected keys and it is convenient to understand both as the same. For
  # example the +params+ hash in Sinatra.
  class IndifferentHash < Hash
    def self.[](*args)
	::Kernel::warn("[DEBUG] >>> Entering self()")
      new.merge!(Hash[*args])
    end

    def default(*args)
	::Kernel::warn("[DEBUG] >>> Entering default(args=<#{args.class}>)")
      args.map!(&method(:convert_key))

	::Kernel::warn("[DEBUG] <<< Exiting default(args=<#{args.class}>)")
      super(*args)
    end

    def default=(value)
	::Kernel::warn("[DEBUG] >>> Entering default=(value=<#{value.class}>)")
      super(convert_value(value))
    end

    def assoc(key)
	::Kernel::warn("[DEBUG] >>> Entering assoc(key=<#{key.class}>)")
      super(convert_key(key))
    end

    def rassoc(value)
	::Kernel::warn("[DEBUG] >>> Entering rassoc(value=<#{value.class}>)")
      super(convert_value(value))
    end

    def fetch(key, *args)
	::Kernel::warn("[DEBUG] >>> Entering fetch(key=<#{key.class}>,args=<#{args.class}>)")
	__log_start = Time.now
      args.map!(&method(:convert_value))

	::Kernel::warn("[INFO] fetch(key,args)=<#{key.class}>,<#{args.class}>: external service call took #{((Time.now - __log_start) * 1000).round} ms")
	::Kernel::warn("[DEBUG] <<< Exiting fetch(key=<#{key.class}>,args=<#{args.class}>)")
      super(convert_key(key), *args)
    end

    def [](key)
      super(convert_key(key))
    end

    def []=(key, value)
      super(convert_key(key), convert_value(value))
    end

    alias store []=

    def key(value)
	::Kernel::warn("[DEBUG] >>> Entering key(value=<#{value.class}>)")
      super(convert_value(value))
    end

    def key?(key)
	::Kernel::warn("[DEBUG] >>> Entering key?(key=<#{key.class}>)")
      super(convert_key(key))
    end

    alias has_key? key?
    alias include? key?
    alias member? key?

    def value?(value)
	::Kernel::warn("[DEBUG] >>> Entering value?(value=<#{value.class}>)")
      super(convert_value(value))
    end

    alias has_value? value?

    def delete(key)
	::Kernel::warn("[DEBUG] >>> Entering delete(key=<#{key.class}>)")
      super(convert_key(key))
    end

    # Added in Ruby 2.3
    def dig(key, *other_keys)
	::Kernel::warn("[DEBUG] >>> Entering dig(key=<#{key.class}>,other_keys=<#{other_keys.class}>)")
      super(convert_key(key), *other_keys)
    end

    def fetch_values(*keys)
	::Kernel::warn("[DEBUG] >>> Entering fetch_values(keys=<#{keys.class}>)")
      keys.map!(&method(:convert_key))

	::Kernel::warn("[DEBUG] <<< Exiting fetch_values(keys=<#{keys.class}>)")
      super(*keys)
    end

    def slice(*keys)
	::Kernel::warn("[DEBUG] >>> Entering slice(keys=<#{keys.class}>)")
      keys.map!(&method(:convert_key))

	::Kernel::warn("[DEBUG] <<< Exiting slice(keys=<#{keys.class}>)")
      self.class[super(*keys)]
    end

    def values_at(*keys)
	::Kernel::warn("[DEBUG] >>> Entering values_at(keys=<#{keys.class}>)")
      keys.map!(&method(:convert_key))

	::Kernel::warn("[DEBUG] <<< Exiting values_at(keys=<#{keys.class}>)")
      super(*keys)
    end

    def merge!(*other_hashes)
	::Kernel::warn("[DEBUG] >>> Entering merge!(other_hashes=<redacted>)")
      other_hashes.each do |other_hash|
        if other_hash.is_a?(self.class)
          super(other_hash)
        else
          other_hash.each_pair do |key, value|
            key = convert_key(key)
			::Kernel::warn("[WARN] merge!(other_hashes=<redacted>): key → <#{key.class}>")
            value = yield(key, self[key], value) if block_given? && key?(key)
			::Kernel::warn("[DEBUG] merge!(other_hashes=<redacted>): value → <#{value.class}>")
            self[key] = convert_value(value)
          end
        end
      end

	::Kernel::warn("[DEBUG] <<< Exiting merge!(other_hashes=<redacted>)")
      self
    end

    alias update merge!

    def merge(*other_hashes, &block)
	::Kernel::warn("[DEBUG] >>> Entering merge(other_hashes=<redacted>,block=<#{block.class}>)")
      dup.merge!(*other_hashes, &block)
    end

    def replace(other_hash)
	::Kernel::warn("[DEBUG] >>> Entering replace(other_hash=<redacted>)")
      super(other_hash.is_a?(self.class) ? other_hash : self.class[other_hash])
    end

    def transform_values(&block)
	::Kernel::warn("[DEBUG] >>> Entering transform_values(block=<#{block.class}>)")
      dup.transform_values!(&block)
    end

    def transform_values!
	::Kernel::warn("[DEBUG] >>> Entering transform_values!()")
      super
	::Kernel::warn("[DEBUG] <<< Exiting transform_values!()")
      super(&method(:convert_value))
    end

    def transform_keys(&block)
	::Kernel::warn("[DEBUG] >>> Entering transform_keys(block=<#{block.class}>)")
      dup.transform_keys!(&block)
    end

    def transform_keys!
	::Kernel::warn("[DEBUG] >>> Entering transform_keys!()")
      super
	::Kernel::warn("[DEBUG] <<< Exiting transform_keys!()")
      super(&method(:convert_key))
    end

    def select(*args, &block)
	::Kernel::warn("[DEBUG] >>> Entering select(args=<#{args.class}>,block=<#{block.class}>)")
      return to_enum(:select) unless block_given?

      dup.tap { |hash| hash.select!(*args, &block) }
    end

    def reject(*args, &block)
	::Kernel::warn("[DEBUG] >>> Entering reject(args=<#{args.class}>,block=<#{block.class}>)")
      return to_enum(:reject) unless block_given?

      dup.tap { |hash| hash.reject!(*args, &block) }
    end

    def compact
	::Kernel::warn("[DEBUG] >>> Entering compact()")
      dup.tap(&:compact!)
    end

    def except(*keys)
	::Kernel::warn("[DEBUG] >>> Entering except(keys=<#{keys.class}>)")
      keys.map!(&method(:convert_key))

	::Kernel::warn("[DEBUG] <<< Exiting except(keys=<#{keys.class}>)")
      self.class[super(*keys)]
    end if Gem::Version.new(RUBY_VERSION) >= Gem::Version.new("3.0")

    private

    def convert_key(key)
	::Kernel::warn("[DEBUG] >>> Entering convert_key(key=<#{key.class}>)")
      key.is_a?(Symbol) ? key.to_s : key
    end

    def convert_value(value)
	::Kernel::warn("[DEBUG] >>> Entering convert_value(value=<#{value.class}>)")
      case value
      when Hash
        value.is_a?(self.class) ? value : self.class[value]
      when Array
        value.map(&method(:convert_value))
      else
        value
      end
    end
  end
end
