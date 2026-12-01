module Fintoc
  module V2
    class CrossborderBeneficiary
      attr_reader :id, :object, :mode, :account_scheme, :currency, :network, :holder_type,
                  :business_name, :first_name, :last_name, :bank_name, :routing_number,
                  :account_identifier, :account_last4, :address, :archived_at, :created_at,
                  :country, :bank_account_type, :payout_rail, :bic

      def initialize( # rubocop:disable Metrics/MethodLength
        id:,
        object:,
        mode: nil,
        account_scheme: nil,
        currency: nil,
        network: nil,
        holder_type: nil,
        business_name: nil,
        first_name: nil,
        last_name: nil,
        bank_name: nil,
        routing_number: nil,
        account_identifier: nil,
        account_last4: nil,
        address: nil,
        archived_at: nil,
        created_at: nil,
        country: nil,
        bank_account_type: nil,
        payout_rail: nil,
        bic: nil,
        **
      )
        @id = id
        @object = object
        @mode = mode
        @account_scheme = account_scheme
        @currency = currency
        @network = network
        @holder_type = holder_type
        @business_name = business_name
        @first_name = first_name
        @last_name = last_name
        @bank_name = bank_name
        @routing_number = routing_number
        @account_identifier = account_identifier
        @account_last4 = account_last4
        @address = address
        @archived_at = archived_at
        @created_at = created_at
        @country = country
        @bank_account_type = bank_account_type
        @payout_rail = payout_rail
        @bic = bic
      end

      def archived?
        !@archived_at.nil?
      end

      def to_s
        return "Crossborder beneficiary (#{@id}) - #{@network} #{@account_identifier}" if
          @account_scheme == 'evm_address'

        "Crossborder beneficiary (#{@id}) - #{@bank_name} ****#{@account_last4}"
      end
    end
  end
end
