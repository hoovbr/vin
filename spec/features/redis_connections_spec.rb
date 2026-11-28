describe "Redis connections opened while generating IDs" do
  include RedisHelper

  let(:instance) { VIN.new(config: VIN::Config.new) }

  before do
    VIN::LuaScript.reset_cache
    delete_vin_keys
  end

  after { delete_vin_keys }

  it "reuses one connection instead of opening one per ID" do
    clients_before = count_redis_clients_on_vin_db

    clients_after = without_garbage_collection do
      50.times { instance.generate_id(20) }
      count_redis_clients_on_vin_db
    end

    expect(clients_after - clients_before).to be <= 1
  end

  it "opens at most one connection per thread when the instance is shared" do
    instance
    clients_before = count_redis_clients_on_vin_db

    clients_after = without_garbage_collection do
      Array.new(5) { Thread.new { 20.times { instance.generate_ids(20, 3) } } }.each(&:join)
      count_redis_clients_on_vin_db
    end

    expect(clients_after - clients_before).to be <= 5
  end

  context "when the caller passes its own client" do
    let(:client) { Redis.new(url: ENV.fetch("VIN_REDIS_URL", VIN::Mixins::Redis::DEFAULT_REDIS_URL)) }
    let(:instance) { VIN.new(config: VIN::Config.new, redis: client) }

    it "sends every thread's requests through that client" do
      instance
      clients_before = count_redis_clients_on_vin_db

      clients_after = without_garbage_collection do
        Array.new(3) { Thread.new { 10.times { instance.generate_id(20) } } }.each(&:join)
        count_redis_clients_on_vin_db
      end

      expect(clients_after - clients_before).to eq(1)
    end
  end
end
