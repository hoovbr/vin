module RedisHelper
  def delete_vin_keys
    keys = VIN.redis.scan_each(match: "vin-generator-*").to_a
    VIN.redis.del(*keys) unless keys.empty?
  end

  def count_redis_clients_on_vin_db
    db_marker = " db=#{VIN.redis.connection[:db]} "
    VIN.redis.call("CLIENT", "LIST").lines.count { |line| line.include?(db_marker) }
  end
end
