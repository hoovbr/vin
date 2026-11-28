describe "A VIN instance shared across threads" do
  include RedisHelper

  # Spreading the load over eight logical shards keeps the demand below what
  # the sequence can serve per millisecond, so no call runs out of lock retries.
  let(:config) { VIN::Config.new(logical_shard_id_range: 0..7) }
  let(:instance) { VIN.new(config: config) }
  let(:rounds) { 300 }
  let(:single_id_data_type) { 5 }
  let(:thread_data_types) { [4, 4, 4, 16, 13, single_id_data_type, 4, 4, 4, 16] }

  before do
    reload_lua_script
    delete_vin_keys
  end

  after { delete_vin_keys }

  def generate_concurrently
    threads = thread_data_types.map do |data_type|
      Thread.new do
        Array.new(rounds) do
          ids = data_type == single_id_data_type ? [instance.generate_id(data_type)] : instance.generate_ids(data_type, 150)
          ids.map { |id| [data_type, id] }
        end.flatten(1)
      end
    end
    threads.flat_map(&:value)
  end

  it "hands out unique IDs that carry the data type each caller asked for", :aggregate_failures do
    instance
    generated = generate_concurrently

    ids = generated.map(&:last)
    duplicate_ids = ids.tally.count { |_id, occurrences| occurrences > 1 }
    ids_with_another_data_type = generated.count { |data_type, id| VIN::Id.new(id: id, config: config).data_type != data_type }

    expect(ids.size).to eq(405_300)
    expect(duplicate_ids).to eq(0)
    expect(ids_with_another_data_type).to eq(0)
  end
end
