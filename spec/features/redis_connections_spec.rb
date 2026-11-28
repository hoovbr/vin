describe "Redis connections opened while generating IDs" do
  include RedisHelper

  let(:instance) { VIN.new(config: VIN::Config.new) }

  before do
    VIN::LuaScript.reset_cache
    delete_vin_keys
  end

  after { delete_vin_keys }

  # Garbage collection closes abandoned sockets at random moments, so it stays
  # off while counting to keep the number of open connections deterministic.
  def without_garbage_collection
    GC.disable
    yield
  ensure
    GC.enable
  end

  it "reuses one connection instead of opening one per ID" do
    clients_before = count_redis_clients_on_vin_db

    clients_after = without_garbage_collection do
      50.times { instance.generate_id(20) }
      count_redis_clients_on_vin_db
    end

    expect(clients_after - clients_before).to be <= 1
  end
end
