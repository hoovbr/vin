require "redis"
require "vin/mixins/redis"

class VIN
  extend VIN::Mixins::Redis

  # Instances are safe to share across threads. By default every instance in the
  # process shares the single client returned by `VIN.redis`; pass `redis:` to
  # use your own (redis-rb clients are thread-safe).
  def initialize(config: nil, redis: nil)
    @config = config || VIN::Config.new
    @redis = redis
  end

  def generate_id(data_type)
    generator.generate_id(data_type)
  end

  def generate_ids(data_type, count)
    ids = []
    # The Lua script can't always return as many IDs as you may want. So we loop
    # until we have the exact amount.
    while ids.length < count
      initial_id_count = ids.length
      ids += generator.generate_ids(data_type, count - ids.length)
      # Ensure the ids array keeps growing as infinite loop insurance
      return ids unless ids.length > initial_id_count
    end
    ids
  end

  def generate_ids_from_timestamps(data_type, timestamps:)
    generator.generate_ids_from_timestamps(data_type, timestamps: timestamps)
  end

  private

  def generator
    @generator ||= Generator.new(config: @config, redis: @redis || VIN.redis)
  end
end

require "vin/generator"
require "vin/id"
require "vin/lua_script"
require "vin/request"
require "vin/response"
require "vin/timestamp"
require "vin/config"
