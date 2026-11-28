module RedisHelper
  def delete_vin_keys
    keys = VIN.redis.scan_each(match: "vin-generator-*").to_a
    VIN.redis.del(*keys) unless keys.empty?
  end

  def count_redis_clients_on_vin_db
    db_marker = " db=#{VIN.redis.connection[:db]} "
    VIN.redis.call("CLIENT", "LIST").lines.count { |line| line.include?(db_marker) }
  end

  # The Lua script embeds the config's shard range and is loaded once per
  # process, so specs with their own config must force a reload.
  def reload_lua_script
    VIN::LuaScript.reset_cache
    VIN::Request.reset_lua_script_sha
  end

  # Garbage collection closes abandoned sockets at random moments, so it stays
  # off while counting to keep the number of open connections deterministic.
  def without_garbage_collection
    GC.disable
    yield
  ensure
    GC.enable
  end
end
