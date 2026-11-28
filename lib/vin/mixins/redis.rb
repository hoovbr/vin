class VIN
  module Mixins
    module Redis
      DEFAULT_REDIS_URL = "redis://127.0.0.1:6379".freeze
      CLIENT_KEY = :vin_redis_client

      # One client per thread instead of one per process: a redis-rb client runs
      # one command at a time, and threads queued behind each other while a
      # sequence rolls over can use up the lock retries in `VIN::Request`.
      def redis
        # TODO: Redis config for multiple servers
        thread = Thread.current
        thread.thread_variable_get(CLIENT_KEY) || thread.thread_variable_set(
          CLIENT_KEY,
          ::Redis.new(url: ENV["VIN_REDIS_URL"] || ENV["REDIS_URL"] || DEFAULT_REDIS_URL),
        )
      end
    end
  end
end
