require 'fintoc/v2/resources/crossborder_invoice'

module Fintoc
  module V2
    module Managers
      class CrossborderInvoicesManager
        def initialize(client)
          @client = client
        end

        # `file:` accepts a file path or an IO with the PDF.
        def create(file:, idempotency_key: nil)
          data = @client.post(version: :v2, idempotency_key:)
                        .call('crossborder/invoices', form: { file: })
          Fintoc::V2::CrossborderInvoice.new(**data)
        end
      end
    end
  end
end
