describe Betterlog::Log::Event do
  describe '#as_json' do
    it 'dups hash before returning it' do
      event = described_class.new
      expect(event.as_json).not_to equal event.instance_variable_get(:@data)
    end

    it 'memoizes the result' do
      event = described_class.new(foo: 'bar')
      expect(event.as_json).to be(event.as_json)
    end

    it 'invalidates memoization on []=' do
      event = described_class.new(foo: 'bar')
      first = event.as_json
      event[:baz] = 'qux'
      expect(event.as_json).not_to be(first)
      expect(event.as_json[:baz]).to eq('qux')
    end

    it 'returns keys in sorted order' do
      event = described_class.new(zeta: 1, alpha: 2, mid: 3)
      expect(event.as_json.keys).to eq(event.as_json.keys.sort)
    end

    it 'deep-symbols nested string keys' do
      event = described_class.new(nested: { 'inner' => 'value' })
      expect(event.as_json[:nested]).to eq({ inner: 'value' })
    end
  end

  describe '#to_json' do
    it 'can deal with circular arrays' do
      circular_array = [].tap { |arr| arr << arr }
      event = described_class.new(array: circular_array)
      expect(event.to_json).to include('"array":["circular"]')
    end

    it 'can deal with circular hashes' do
      circular_hash = {}.tap { |hash| hash['foo'] = hash }
      event = described_class.new(hash: circular_hash)
      expect(event.to_json).to include('"hash":{"foo":"circular"}')
    end

    it 'does not replace repeated scalar objects with "circular"' do
      ary = [true, false, nil, 23, 3.14]
      event = described_class.new(ary: ary << ary.dup)
      expect(event.to_json).to include(<<~EOT.strip)
        "ary":[true,false,null,23,3.14,[true,false,null,23,3.14]]
      EOT
    end

    it 'can deal with circular arrays set via []=' do
      event = described_class.new
      circular = [].tap { |a| a << a }
      event[:circular] = circular
      expect(event.to_json).to include('"circular":["circular"]')
    end

    it 'can deal with circular hashes from GlobalMetadata' do
      circular = {}.tap { |h| h[:self] = h }
      Betterlog::GlobalMetadata.add(circ: circular)
      event = described_class.new
      expect(event.to_json).to include('"circ":{"self":"circular"}')
    ensure
      Betterlog::GlobalMetadata.remove([:circ])
    end
  end

  describe '.ify' do
    it 'symbolizes string keys in kwargs' do
      event = described_class.ify('hello', 'user_id' => 42)
      expect(event[:user_id]).to eq(42)
    end

    it 'symbolizes string keys in hash argument' do
      event = described_class.ify({ 'msg' => 'hi', 'id' => 1 })
      expect(event[:msg]).to eq('hi')
      expect(event[:id]).to eq(1)
    end
  end

  describe '#eql?' do
    it 'does not raise on circular refs' do
      a = described_class.new
      circ = [].tap { |x| x << x }
      a[:circ] = circ
      expect { a == a }.not_to raise_error
    end
  end

  describe '#hash' do
    it 'does not raise on circular refs' do
      a = described_class.new
      circ = [].tap { |x| x << x }
      a[:circ] = circ
      expect { a.hash }.not_to raise_error
    end
  end
end
