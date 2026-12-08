module Fintoc
  module V2
    class CrossborderQuote
      attr_reader :id, :object, :mode, :status, :direction, :source_amount, :source_currency,
                  :target_amount, :target_currency, :exchange_rate, :fees, :kind, :network,
                  :transfer_id, :expires_at, :created_at, :destination_country, :payout_rail

      def initialize( # rubocop:disable Metrics/MethodLength
        id:,
        object:,
        mode: nil,
        status: nil,
        direction: nil,
        source_amount: nil,
        source_currency: nil,
        target_amount: nil,
        target_currency: nil,
        exchange_rate: nil,
        fees: nil,
        kind: nil,
        network: nil,
        transfer_id: nil,
        expires_at: nil,
        created_at: nil,
        destination_country: nil,
        payout_rail: nil,
        **
      )
        @id = id
        @object = object
        @mode = mode
        @status = status
        @direction = direction
        @source_amount = source_amount
        @source_currency = source_currency
        @target_amount = target_amount
        @target_currency = target_currency
        @exchange_rate = exchange_rate
        @fees = fees
        @kind = kind
        @network = network
        @transfer_id = transfer_id
        @expires_at = expires_at
        @created_at = created_at
        @destination_country = destination_country
        @payout_rail = payout_rail
      end

      def to_s
        "Crossborder quote (#{@id}) - #{@direction} #{@status}"
      end
    end
  end
end
