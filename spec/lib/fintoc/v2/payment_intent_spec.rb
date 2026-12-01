require 'fintoc/v2/resources/payment_intent'

RSpec.describe Fintoc::V2::PaymentIntent do
  describe '#initialize' do
    it 'defaults split fields to nil when absent' do
      resource = described_class.new(id: 'pi_123', object: 'payment_intent')

      expect(resource).to have_attributes(split: nil, split_applied: nil)
    end

    it 'exposes the fee, defaulting to nil when absent' do
      expect(described_class.new(id: 'pi_123', object: 'payment_intent', fee: 0).fee).to eq(0)
      expect(described_class.new(id: 'pi_123', object: 'payment_intent').fee).to be_nil
    end
  end

  describe '#to_s' do
    let(:resource) do
      described_class.new(id: 'resource_123', object: 'payment_intent', status: 'succeeded')
    end

    it 'includes the resource ID and status' do
      expect(resource.to_s).to eq('Payment intent (resource_123) - succeeded')
    end
  end
end
