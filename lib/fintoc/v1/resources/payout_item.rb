module Fintoc
  module V1
    class PayoutItem
      attr_reader :id, :object, :amount, :currency, :description, :fee, :net, :payout_id,
                  :resource_created_at, :resource_id, :resource_metadata, :resource_subtype,
                  :resource_succeeded_at, :resource_type

      def initialize(
        id:,
        object:,
        amount: nil,
        currency: nil,
        description: nil,
        fee: nil,
        net: nil,
        payout_id: nil,
        resource_created_at: nil,
        resource_id: nil,
        resource_metadata: nil,
        resource_subtype: nil,
        resource_succeeded_at: nil,
        resource_type: nil,
        **
      )
        @id = id
        @object = object
        @amount = amount
        @currency = currency
        @description = description
        @fee = fee
        @net = net
        @payout_id = payout_id
        @resource_created_at = resource_created_at
        @resource_id = resource_id
        @resource_metadata = resource_metadata
        @resource_subtype = resource_subtype
        @resource_succeeded_at = resource_succeeded_at
        @resource_type = resource_type
      end

      def to_s
        "Payout item (#{@id}) - #{@resource_type} #{@resource_id}"
      end
    end
  end
end
