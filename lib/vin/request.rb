class VIN
  class Request
    MAX_TRIES = 5

    attr_reader :data_type, :count, :config, :custom_timestamp, :redis

    def initialize(config, data_type, count = 1, custom_timestamp: nil, redis: VIN.redis)
      raise(ArgumentError, "data_type must be a number") unless data_type.is_a?(Numeric)
      unless config.data_type_allowed_range.include?(data_type)
        raise(ArgumentError, "data_type is outside the allowed range of #{config.data_type_allowed_range}")
      end
      raise(ArgumentError, "count must be a number") unless count.is_a?(Numeric)
      raise(ArgumentError, "count must be greater than zero") unless count.positive?

      @tries = 0
      @data_type = data_type
      @count = count
      @config = config
      @custom_timestamp = custom_timestamp
      @redis = redis
    end

    # Forces the Lua script to be loaded again on the next request, for example
    # after a Redis restart or in tests that change the config it embeds.
    def self.reset_lua_script_sha
      @@lua_script_sha = nil
    end

    def response
      Response.new(try_redis_response)
    end

    private

    def lua_script_sha
      @@lua_script_sha ||= redis.script(:load, LuaScript.generate_file(config: config))
    end

    def lua_keys
      @lua_keys ||= [data_type, count, custom_timestamp].compact
    end

    # NOTE: If too many requests come in inside of a millisecond the Lua script
    # will lock for 1ms and throw an error. This is meant to retry in those cases.
    def try_redis_response
      @tries += 1
      redis_response
    rescue Redis::CommandError => e
      raise(e) unless @tries < MAX_TRIES

      self.class.reset_lua_script_sha

      # Exponentially sleep more and more on each try
      sleep((@tries * @tries).to_f / 900)
      retry
    end

    def redis_response
      @redis_response ||= redis.evalsha(lua_script_sha, keys: lua_keys)
    end
  end
end
