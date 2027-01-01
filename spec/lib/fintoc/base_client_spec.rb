require 'webmock/rspec'
require 'fintoc/base_client'

RSpec.describe Fintoc::BaseClient do
  let(:api_key) { 'sk_test_SeCreT-aPi_KeY' }
  let(:client) { described_class.new(api_key) }

  describe '#initialize' do
    it 'creates an instance with api_key' do
      expect(client).to be_an_instance_of(described_class)
      expect(client.instance_variable_get(:@api_key)).to eq(api_key)
    end

    context 'with jws_private_key' do
      let(:jws_private_key) { OpenSSL::PKey::RSA.new(2048) }
      let(:client_with_jws) { described_class.new(api_key, jws_private_key: jws_private_key) }

      it 'creates an instance with jws support' do
        expect(client_with_jws.instance_variable_get(:@jws)).not_to be_nil
      end
    end
  end

  describe '#get' do
    it 'returns a proc for GET requests' do
      get_request = client.get(version: :v1)
      expect(get_request).to be_a(Proc)
    end
  end

  describe '#delete' do
    it 'returns a proc for DELETE requests' do
      delete_request = client.delete(version: :v1)
      expect(delete_request).to be_a(Proc)
    end
  end

  describe '#put' do
    it 'returns a proc for PUT requests' do
      put_request = client.put(version: :v1)
      expect(put_request).to be_a(Proc)
    end
  end

  describe '#post' do
    it 'returns a proc for POST requests' do
      post_request = client.post(version: :v1)
      expect(post_request).to be_a(Proc)
    end

    context 'when use_jws parameter is provided' do
      before do
        allow(client)
          .to receive(:request).with('post', version: :v1, use_jws: true, idempotency_key: nil)
      end

      it 'passes use_jws parameter to request' do
        client.post(version: :v1, use_jws: true)
        expect(client)
          .to have_received(:request)
          .with('post', version: :v1, use_jws: true, idempotency_key: nil)
      end
    end

    context 'when idempotency_key parameter is provided' do
      let(:idempotency_key) { SecureRandom.uuid }

      before do
        allow(client)
          .to receive(:request).with('post', version: :v1, use_jws: false, idempotency_key:)
      end

      it 'passes idempotency_key parameter to request' do
        client.post(version: :v1, idempotency_key:)
        expect(client)
          .to have_received(:request).with('post', version: :v1, use_jws: false, idempotency_key:)
      end
    end

    context 'when both use_jws and idempotency_key parameters are provided' do
      let(:idempotency_key) { SecureRandom.uuid }

      before do
        allow(client)
          .to receive(:request).with('post', version: :v1, use_jws: true, idempotency_key:)
      end

      it 'passes both use_jws and idempotency_key parameters to request' do
        client.post(version: :v1, use_jws: true, idempotency_key:)
        expect(client)
          .to have_received(:request).with('post', version: :v1, use_jws: true, idempotency_key:)
      end
    end
  end

  describe '#patch' do
    it 'returns a proc for PATCH requests' do
      patch_request = client.patch(version: :v1)
      expect(patch_request).to be_a(Proc)
    end

    context 'when use_jws parameter is provided' do
      before do
        allow(client)
          .to receive(:request).with('patch', version: :v1, use_jws: true, idempotency_key: nil)
      end

      it 'passes use_jws parameter to request' do
        client.patch(version: :v1, use_jws: true)
        expect(client)
          .to have_received(:request)
          .with('patch', version: :v1, use_jws: true, idempotency_key: nil)
      end
    end

    context 'when idempotency_key parameter is provided' do
      let(:idempotency_key) { SecureRandom.uuid }

      before do
        allow(client)
          .to receive(:request).with('patch', version: :v1, use_jws: false, idempotency_key:)
      end

      it 'passes idempotency_key parameter to request' do
        client.patch(version: :v1, idempotency_key:)
        expect(client)
          .to have_received(:request)
          .with('patch', version: :v1, use_jws: false, idempotency_key:)
      end
    end

    context 'when both use_jws and idempotency_key parameters are provided' do
      let(:idempotency_key) { SecureRandom.uuid }

      before do
        allow(client)
          .to receive(:request).with('patch', version: :v1, use_jws: true, idempotency_key:)
      end

      it 'passes both use_jws and idempotency_key parameters to request' do
        client.patch(version: :v1, use_jws: true, idempotency_key:)
        expect(client)
          .to have_received(:request)
          .with('patch', version: :v1, use_jws: true, idempotency_key:)
      end
    end
  end

  describe '#request' do
    let(:mock_response) { instance_double(HTTP::Response) }
    let(:mock_status) { instance_double(HTTP::Response::Status, no_content?: false) }
    let(:mock_headers) { instance_double(HTTP::Headers) }

    context 'when HTTP request is successful' do
      let(:success_response_body) { { data: 'test_data' }.to_json }

      before do
        allow(mock_response).to receive_messages(
          body: success_response_body,
          status: mock_status,
          headers: mock_headers
        )
        allow(mock_status).to receive_messages(
          client_error?: false,
          server_error?: false
        )
        allow(mock_headers).to receive(:get).with('link').and_return(nil)
        allow(client).to receive(:make_request).and_return(mock_response)
      end

      it 'returns parsed JSON content' do
        request_proc = client.request('get')
        result = request_proc.call('test/resource')

        expect(result).to eq({ data: 'test_data' })
      end
    end

    context 'when a form is given' do
      before do
        allow(mock_response).to receive_messages(
          body: '{}', status: mock_status, headers: mock_headers
        )
        allow(mock_status).to receive_messages(client_error?: false, server_error?: false)
        allow(mock_headers).to receive(:get).with('link').and_return(nil)
        allow(client).to receive(:make_request).and_return(mock_response)
      end

      it 'builds a form body instead of params' do
        pdf = 'spec/support/fixtures/sample_document.pdf'
        client.request('put').call('test/resource', form: { file: pdf })

        expect(client).to have_received(:make_request)
          .with('put', 'test/resource', hash_including(:form), any_args)
      end
    end

    context 'when HTTP request returns an error' do
      let(:error_response_body) do
        {
          error: {
            code: 'authentication_error',
            message: 'Invalid API key',
            doc_url: 'https://docs.fintoc.com/errors'
          }
        }.to_json
      end

      before do
        allow(mock_response).to receive_messages(
          body: error_response_body,
          status: mock_status,
          headers: mock_headers
        )
        allow(mock_status).to receive_messages(
          client_error?: true,
          server_error?: false,
          code: 401
        )
        allow(mock_headers).to receive_messages(get: nil, to_h: {})
        allow(client).to receive(:make_request).and_return(mock_response)
      end

      it 'raises custom error from response' do
        request_proc = client.request('get')
        expect { request_proc.call('test/resource') }
          .to raise_error(Fintoc::Errors::AuthenticationError, /Invalid API key/)
      end
    end

    context 'when the API responds with an error status' do
      def stub_error_response(status:, code:)
        allow(mock_response).to receive_messages(
          body: {
            error: { code:, message: 'Request failed', doc_url: 'https://docs.fintoc.com/errors' }
          }.to_json,
          status: mock_status,
          headers: instance_double(HTTP::Headers, to_h: {})
        )
        allow(mock_status).to receive_messages(
          client_error?: status < 500, server_error?: status >= 500, code: status
        )
        allow(client).to receive(:make_request).and_return(mock_response)
      end

      def expect_error(klass, status:, code:)
        expect { client.request('post').call('test/resource') }
          .to raise_error(an_instance_of(klass).and(have_attributes(status:, code:)))
      end

      it 'exposes status and code on errors with a known code' do
        stub_error_response(status: 400, code: 'invalid_institution_id')

        expect_error(
          Fintoc::Errors::InvalidInstitutionIdError, status: 400, code: 'invalid_institution_id'
        )
      end

      it 'exposes status and code when falling back to FintocError for an unknown code' do
        stub_error_response(status: 400, code: 'brand_new_code')

        expect_error(Fintoc::Errors::FintocError, status: 400, code: 'brand_new_code')
      end

      it 'exposes status and code on server errors' do
        stub_error_response(status: 503, code: 'internal_server_error')

        expect_error(
          Fintoc::Errors::InternalServerError, status: 503, code: 'internal_server_error'
        )
      end
    end

    context 'when an error response comes from the API or from a proxy in front of it' do
      let(:url) { 'https://api.fintoc.com/v2/transfers' }
      let(:response_headers) { { 'Content-Type' => 'text/html', 'Via' => '1.1 proxy' } }

      def stub_error(status, body)
        stub_request(:post, url).to_return(status:, body:, headers: response_headers)
      end

      def raise_error_with(klass, **attributes)
        raise_error(an_instance_of(klass).and(have_attributes(**attributes)))
      end

      {
        'an HTML page from a proxy' => [503, '<html>Service Unavailable</html>'],
        'an empty body on a client error' => [403, ''],
        'JSON without an error object' => [503, { message: 'Idempotency lock' }.to_json],
        'JSON whose error is not an object' => [502, { error: 'Bad gateway' }.to_json],
        'a JSON array' => [500, [].to_json]
      }.each do |description, (status, body)|
        it "raises UnexpectedResponseError with the full response for #{description}" do
          stub_error(status, body)

          expect { client.request('post', version: :v2).call('transfers') }.to raise_error_with(
            Fintoc::Errors::UnexpectedResponseError,
            status:, code: nil, body:, headers: hash_including(response_headers),
            message: /Unexpected HTTP #{status} response/
          )
        end
      end

      it 'keeps the API error class and message and adds the full response' do
        body = { error: { code: 'insufficient_balance', message: 'Not enough funds' } }.to_json
        stub_error(409, body)

        expect { client.request('post', version: :v2).call('transfers') }.to raise_error_with(
          Fintoc::Errors::InsufficientBalanceError,
          status: 409, code: 'insufficient_balance', body:, message: /Not enough funds/,
          headers: hash_including(response_headers)
        )
      end
    end

    context 'when idempotency_key is provided' do
      let(:success_response_body) { { data: 'test_data' }.to_json }
      let(:idempotency_key) { '123e4567-e89b-12d3-a456-426614174000' }
      let(:mock_http_client) { instance_double(HTTP::Client) }

      before do
        allow(mock_response).to receive_messages(
          body: success_response_body,
          status: mock_status,
          headers: mock_headers
        )
        allow(mock_status).to receive_messages(
          client_error?: false,
          server_error?: false
        )
        allow(mock_headers).to receive(:get).with('link').and_return(nil)

        allow(client).to receive(:make_request).and_call_original
        allow(client).to receive(:client).and_return(mock_http_client)
        allow(mock_http_client).to receive_messages(headers: mock_http_client, send: mock_response)
      end

      it 'passes idempotency_key on POST request headers' do
        client.request('post', idempotency_key:).call('test/resource', data: 'test')

        expect(mock_http_client)
          .to have_received(:headers).with('Idempotency-Key' => idempotency_key)
      end

      it 'passes idempotency_key on PATCH request headers' do
        client.request('patch', idempotency_key:).call('test/resource', data: 'test')

        expect(mock_http_client)
          .to have_received(:headers).with('Idempotency-Key' => idempotency_key)
      end

      it 'does not pass idempotency_key on GET request headers' do
        client.request('get').call('test/resource', param: 'value')

        expect(mock_http_client)
          .not_to have_received(:headers).with('Idempotency-Key' => idempotency_key)
      end

      it 'does not pass idempotency_key on DELETE request headers' do
        client.request('delete').call('test/resource', param: 'value')

        expect(mock_http_client)
          .not_to have_received(:headers).with('Idempotency-Key' => idempotency_key)
      end
    end
  end

  describe '#make_request' do
    let(:mock_http_client) { instance_double(HTTP::Client) }
    let(:mock_response) { instance_double(HTTP::Response) }

    before do
      allow(client).to receive(:client).and_return(mock_http_client)
      allow(mock_http_client).to receive_messages(
        headers: mock_http_client,
        send: mock_response
      )
    end

    context 'when idempotency_key is provided for supported methods' do
      let(:idempotency_key) { '123e4567-e89b-12d3-a456-426614174000' }

      it 'adds Idempotency-Key header for POST requests' do
        client.send(:make_request, 'post', '/test', {}, idempotency_key: idempotency_key)

        expect(mock_http_client)
          .to have_received(:headers).with('Idempotency-Key' => idempotency_key)
      end

      it 'adds Idempotency-Key header for PATCH requests' do
        client.send(:make_request, 'patch', '/test', {}, idempotency_key: idempotency_key)

        expect(mock_http_client)
          .to have_received(:headers).with('Idempotency-Key' => idempotency_key)
      end

      it 'adds Idempotency-Key header for PUT requests' do
        client.send(:make_request, 'put', '/test', {}, idempotency_key: idempotency_key)

        expect(mock_http_client)
          .to have_received(:headers).with('Idempotency-Key' => idempotency_key)
      end
    end

    context 'when idempotency_key is provided for unsupported methods' do
      let(:idempotency_key) { '123e4567-e89b-12d3-a456-426614174000' }

      it 'does not add Idempotency-Key header' do
        client.send(:make_request, 'get', '/test', {}, idempotency_key: idempotency_key)

        expect(mock_http_client)
          .not_to have_received(:headers).with('Idempotency-Key' => idempotency_key)
      end

      it 'does not add Idempotency-Key header for DELETE requests' do
        client.send(:make_request, 'delete', '/test', {}, idempotency_key: idempotency_key)

        expect(mock_http_client)
          .not_to have_received(:headers).with('Idempotency-Key' => idempotency_key)
      end
    end

    context 'when no idempotency_key is provided' do
      it 'does not add Idempotency-Key header' do
        client.send(:make_request, 'post', '/test', {})

        expect(mock_http_client)
          .not_to have_received(:headers).with(hash_including('Idempotency-Key'))
      end
    end
  end

  describe '#params' do
    it 'builds a JSON body for non-GET requests' do
      expect(client.send(:params, 'post', amount: 100)).to eq(json: { amount: 100 })
    end

    it 'builds query params for GET requests' do
      expect(client.send(:params, 'get', page: 2)).to eq(params: { page: 2 })
    end
  end

  describe '#build_form' do
    it 'wraps file values and leaves other fields untouched' do
      result = client.send(:build_form, file: 'spec/support/fixtures/sample_document.pdf',
                                        text: 'x')

      expect(result[:file]).to be_a(HTTP::FormData::File)
      expect(result[:text]).to eq('x')
    end

    it 'keeps prebuilt form parts as they are' do
      part = HTTP::FormData::Part.new('spec/support/fixtures/sample_document.pdf')

      expect(client.send(:build_form, text: part)[:text]).to be(part)
    end
  end

  describe '#error_class' do
    it 'resolves the error class for a known code' do
      expect(client.send(:error_class, 'payment_non_expirable'))
        .to eq(Fintoc::Errors::PaymentNonExpirableError)
    end

    it 'resolves the mandate limit exceeded error' do
      expect(client.send(:error_class, 'mandate_limit_exceeded'))
        .to eq(Fintoc::Errors::MandateLimitExceededError)
    end

    {
      'split_flat_not_allowed_in_indexed_subscription' =>
        'SplitFlatNotAllowedInIndexedSubscriptionError',
      'split_not_available' => 'SplitNotAvailableError',
      'account_blocked_for_direct_debit' => 'AccountBlockedForDirectDebitError',
      'organization_already_exists' => 'OrganizationAlreadyExistsError',
      'invalid_products' => 'InvalidProductsError',
      'invalid_tax_id' => 'InvalidTaxIdError',
      'limit_exceeded' => 'LimitExceededError',
      'account_certificate_unavailable' => 'AccountCertificateUnavailableError',
      'beneficiary_already_exists' => 'BeneficiaryAlreadyExistsError',
      'quote_expired' => 'QuoteExpiredError',
      'quote_already_accepted' => 'QuoteAlreadyAcceptedError',
      'settlement_not_configured' => 'SettlementNotConfiguredError',
      'provider_rejected' => 'ProviderRejectedError',
      'provider_unavailable' => 'ProviderUnavailableError',
      'provider_outcome_unknown' => 'ProviderOutcomeUnknownError',
      'card_declined' => 'CardDeclinedError',
      'card_confirmation_expired' => 'CardConfirmationExpiredError',
      'charge_in_progress' => 'ChargeInProgressError',
      'checkout_session_not_in_progress' => 'CheckoutSessionNotInProgressError',
      'no_card_submitted' => 'NoCardSubmittedError',
      'credit_simulation_unavailable' => 'CreditSimulationUnavailableError',
      'credit_already_simulated' => 'CreditAlreadySimulatedError',
      'transfer_not_cancellable' => 'TransferNotCancellableError',
      'usdt_collection_already_open' => 'UsdtCollectionAlreadyOpenError',
      'payment_method_canceled' => 'PaymentMethodCanceledError',
      'charge_processing_fee_not_allowed' => 'ChargeProcessingFeeNotAllowedError',
      'invalid_phone_number' => 'InvalidPhoneNumberError',
      'forbidden' => 'ForbiddenError',
      'installments_temporarily_unavailable' => 'InstallmentsTemporarilyUnavailableError',
      'mandate_expired' => 'MandateExpiredError',
      'invalid_organization_name' => 'InvalidOrganizationNameError',
      'retry_window_expired' => 'RetryWindowExpiredError',
      'invalid_curp' => 'InvalidCurpError',
      'invoice_invalid' => 'InvoiceInvalidError',
      'invoice_already_used' => 'InvoiceAlreadyUsedError',
      'destination_not_enabled' => 'DestinationNotEnabledError',
      'refund_not_allowed' => 'RefundNotAllowedError',
      'cvc_required' => 'CvcRequiredError',
      'cvc_not_required' => 'CvcNotRequiredError',
      'account_not_refreshable' => 'AccountNotRefreshableError',
      'request_timeout' => 'RequestTimeoutError'
    }.each do |code, klass|
      it "resolves the #{code} error" do
        expect(client.send(:error_class, code)).to eq(Fintoc::Errors.const_get(klass))
      end
    end

    it 'keeps codes already ending in error' do
      expect(client.send(:error_class, 'internal_server_error'))
        .to eq(Fintoc::Errors::InternalServerError)
    end

    it 'resolves the maximum amount limit error' do
      expect(client.send(:error_class, 'maximum_amount_limit_error'))
        .to eq(Fintoc::Errors::MaximumAmountLimitError)
    end

    it 'falls back to FintocError for unknown or missing codes' do
      expect([client.send(:error_class, 'brand_new_code'), client.send(:error_class, nil)])
        .to all(eq(Fintoc::Errors::FintocError))
    end
  end

  describe '#to_s' do
    it 'returns masked API key representation' do
      result = client.to_s
      expect(result).to include('sk_test_')
      expect(result).to include('****')
      expect(result).not_to include(api_key)
      expect(result).not_to include('SeCreT-aPi_KeY')
    end
  end
end
