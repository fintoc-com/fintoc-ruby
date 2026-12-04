require 'fintoc/v1/resources/payout_item'

RSpec.describe Fintoc::V1::PayoutItem do
  describe '#to_s' do
    let(:resource) do
      described_class.new(id: 'poi_123', object: 'payout_item', resource_type: 'refund',
                          resource_id: 'ref_123')
    end

    it 'includes the item ID and its resource' do
      expect(resource.to_s).to eq('Payout item (poi_123) - refund ref_123')
    end
  end
end
