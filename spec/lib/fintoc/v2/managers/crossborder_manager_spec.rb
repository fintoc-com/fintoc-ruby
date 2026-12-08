require 'json'
require 'webmock/rspec'
require 'fintoc/v2/client/client'

RSpec.describe Fintoc::V2::Managers::CrossborderManager do
  let(:client) { Fintoc::V2::Client.new('sk_test_crossborder') }
  let(:base_url) { 'https://api.fintoc.com/v2/crossborder' }
  let(:headers) { { 'Content-Type' => 'application/json' } }

  let(:evm_wallet) { '0x52908400098527886e0f7030069857d2e4169ee7' }
  let(:evm_payload) do
    fixture('crossborder_beneficiary').merge(
      account_scheme: 'evm_address', currency: 'USDT', network: 'polygon',
      account_identifier: evm_wallet, account_last4: nil, bank_name: nil,
      routing_number: nil, address: nil, country: nil, bank_account_type: nil,
      payout_rail: nil
    )
  end

  def fixture(name)
    JSON.parse(File.read("spec/fixtures/v2/#{name}.json"), symbolize_names: true)
  end

  it 'is memoized on the v2 client' do
    expect(client.crossborder).to equal(client.crossborder)
  end

  describe 'resources #to_s' do
    {
      'beneficiary' => 'JPMorgan Chase Bank, N.A. ****6789',
      'quote' => 'mx_to_usd open',
      'transfer' => 'mx_to_usd pending_funds'
    }.each do |name, summary|
      it "describes the crossborder #{name}" do
        payload = fixture("crossborder_#{name}")
        resource = Fintoc::V2.const_get("Crossborder#{name.capitalize}").new(**payload)
        expect(resource.to_s).to eq("Crossborder #{name} (#{payload[:id]}) - #{summary}")
      end
    end

    it 'describes an evm_address beneficiary by its wallet' do
      beneficiary = Fintoc::V2::CrossborderBeneficiary.new(**evm_payload)
      expect(beneficiary.to_s)
        .to eq("Crossborder beneficiary (#{evm_payload[:id]}) - polygon #{evm_wallet}")
    end

    it 'exposes cn_hk_bank beneficiary details' do
      payload = fixture('crossborder_beneficiary').merge(
        account_scheme: 'cn_hk_bank', country: 'HK', bank_account_type: 'savings',
        payout_rail: 'swift', bic: 'HSBCHKHHHKH', bank_name: 'HSBC', routing_number: nil,
        address: { street_line1: '1 Queen\'s Road Central', street_line2: nil,
                   city: 'Hong Kong', state: nil, postal_code: nil, country: 'HK' }
      )
      beneficiary = Fintoc::V2::CrossborderBeneficiary.new(**payload)
      expect(beneficiary).to have_attributes(payload)
      expect(beneficiary.to_s).to eq("Crossborder beneficiary (#{payload[:id]}) - HSBC ****6789")
    end
  end

  describe '#beneficiaries' do
    let(:manager) { client.crossborder.beneficiaries }
    let(:payload) { fixture('crossborder_beneficiary') }
    let(:collection_url) { "#{base_url}/beneficiaries" }
    let(:resource_url) { "#{collection_url}/#{payload[:id]}" }

    describe '#create' do
      let(:params) do
        { holder_type: 'business', account_identifier: '123456789',
          routing_number: payload[:routing_number], bank_name: payload[:bank_name],
          address: payload[:address].compact, business_name: payload[:business_name] }
      end

      before do
        stub_request(:post, collection_url)
          .with(body: params.to_json, headers: { 'Idempotency-Key' => 'beneficiary-create' })
          .to_return(status: 201, body: payload.to_json, headers: headers)
      end

      it 'creates the beneficiary' do
        expect(manager.create(**params, idempotency_key: 'beneficiary-create'))
          .to be_a(Fintoc::V2::CrossborderBeneficiary).and have_attributes(payload)
      end

      context 'with an evm_address account' do
        let(:params) do
          { holder_type: 'business', account_identifier: evm_wallet,
            account_scheme: 'evm_address', network: 'polygon', business_name: 'Acme LLC' }
        end

        before do
          stub_request(:post, collection_url)
            .with(body: params.to_json)
            .to_return(status: 201, body: evm_payload.to_json, headers: headers)
        end

        it 'creates the beneficiary without bank details' do
          expect(manager.create(**params)).to have_attributes(evm_payload)
        end
      end
    end

    describe '#list' do
      let(:filters) { { starting_after: 'xbb_previous', ending_before: 'xbb_next', limit: 1 } }

      before do
        stub_request(:get, collection_url).with(query: filters)
                                          .to_return(body: [payload].to_json, headers: headers)
      end

      it 'passes pagination parameters' do
        expect(manager.list(**filters)).to contain_exactly(
          a_kind_of(Fintoc::V2::CrossborderBeneficiary).and(have_attributes(payload))
        )
      end
    end

    describe '#get' do
      before do
        stub_request(:get, resource_url).to_return(body: payload.to_json, headers: headers)
      end

      it 'returns the beneficiary' do
        expect(manager.get(payload[:id]))
          .to be_a(Fintoc::V2::CrossborderBeneficiary).and have_attributes(archived?: false)
      end
    end

    describe '#delete' do
      let(:archived) { payload.merge(archived_at: '2026-11-09T12:00:00Z') }

      before do
        stub_request(:delete, resource_url).to_return(body: archived.to_json, headers: headers)
      end

      it 'returns the archived beneficiary' do
        expect(manager.delete(payload[:id]))
          .to have_attributes(**archived, archived?: true)
      end
    end
  end

  describe '#quotes' do
    let(:manager) { client.crossborder.quotes }
    let(:payload) { fixture('crossborder_quote') }

    describe '#create' do
      let(:params) { { direction: 'mx_to_usd', source_amount: 200001 } }

      before do
        stub_request(:post, "#{base_url}/quotes")
          .with(body: params.to_json, headers: { 'Idempotency-Key' => 'quote-create' })
          .to_return(status: 201, body: payload.to_json, headers: headers)
      end

      it 'creates the quote' do
        expect(manager.create(**params, idempotency_key: 'quote-create'))
          .to be_a(Fintoc::V2::CrossborderQuote).and have_attributes(payload)
      end
    end

    describe '#create with a network' do
      let(:params) { { direction: 'mx_to_usdc', source_amount: 200001, network: 'ethereum' } }
      let(:usdc_payload) do
        payload.merge(direction: 'mx_to_usdc', network: 'ethereum', target_currency: 'USDC',
                      target_amount: 9313000)
      end

      before do
        stub_request(:post, "#{base_url}/quotes")
          .with(body: params.to_json)
          .to_return(status: 201, body: usdc_payload.to_json, headers: headers)
      end

      it 'forwards the network and exposes it' do
        expect(manager.create(**params))
          .to be_a(Fintoc::V2::CrossborderQuote).and have_attributes(usdc_payload)
      end
    end

    describe '#create with a target amount' do
      let(:params) do
        { direction: 'mx_to_usd', target_amount: 500000, beneficiary_id: 'xbb_cn_hk_bank' }
      end
      let(:target_payload) do
        payload.merge(destination_country: 'CN', payout_rail: 'local', source_amount: 9250000,
                      target_amount: 500000)
      end

      before do
        stub_request(:post, "#{base_url}/quotes")
          .with(body: params.to_json)
          .to_return(status: 201, body: target_payload.to_json, headers: headers)
      end

      it 'creates the quote without a source amount' do
        expect(manager.create(**params))
          .to be_a(Fintoc::V2::CrossborderQuote).and have_attributes(target_payload)
      end
    end

    describe '#get' do
      before do
        stub_request(:get, "#{base_url}/quotes/#{payload[:id]}")
          .to_return(body: payload.to_json, headers: headers)
      end

      it 'returns the quote' do
        expect(manager.get(payload[:id]))
          .to be_a(Fintoc::V2::CrossborderQuote).and have_attributes(payload)
      end
    end

    describe 'errors' do
      before do
        stub_request(:post, "#{base_url}/quotes").to_return(
          status: 503, headers: headers,
          body: { error: { type: 'api_error', code: 'provider_unavailable',
                           message: 'Provider unavailable' } }.to_json
        )
      end

      it 'raises the provider unavailable error' do
        expect { manager.create(direction: 'mx_to_usd', source_amount: 200001) }
          .to raise_error(Fintoc::Errors::ProviderUnavailableError) { |error|
            expect(error).to have_attributes(status: 503, code: 'provider_unavailable')
          }
      end
    end
  end

  describe '#invoices' do
    let(:manager) { client.crossborder.invoices }
    let(:payload) { fixture('crossborder_invoice') }
    let(:file_path) { 'spec/support/fixtures/sample_document.pdf' }

    describe '#create' do
      before do
        stub_request(:post, "#{base_url}/invoices")
          .with(headers: { 'Content-Type' => %r{\Amultipart/form-data},
                           'Idempotency-Key' => 'invoice-create' }) do |request|
          request.body.include?('name="file"; filename="sample_document.pdf"')
        end
          .to_return(status: 201, body: payload.to_json, headers: headers)
      end

      it 'uploads the file as multipart and returns the invoice' do
        invoice = manager.create(file: file_path, idempotency_key: 'invoice-create')
        expect(invoice).to be_a(Fintoc::V2::CrossborderInvoice).and have_attributes(payload)
        expect(invoice.to_s).to eq("Crossborder invoice (#{payload[:id]}) - invoice-001.pdf")
      end
    end
  end

  describe '#transfers' do
    let(:manager) { client.crossborder.transfers }
    let(:payload) { fixture('crossborder_transfer') }
    let(:collection_url) { "#{base_url}/transfers" }
    let(:expected_attributes) { payload.except(:beneficiary) }

    describe '#create' do
      let(:params) do
        { quote_id: payload[:quote_id], beneficiary_id: payload[:beneficiary][:id],
          invoice_id: 'xbi_2u6XjsX2BD3F8MzKQJf4Tr7Pcxw', reference: payload[:reference] }
      end

      before do
        stub_request(:post, collection_url)
          .with(body: params.to_json, headers: { 'Idempotency-Key' => 'transfer-create' })
          .to_return(status: 201, body: payload.to_json, headers: headers)
      end

      it 'creates the transfer and builds its beneficiary' do
        expect(manager.create(**params, idempotency_key: 'transfer-create'))
          .to be_a(Fintoc::V2::CrossborderTransfer)
          .and have_attributes(
            **expected_attributes,
            beneficiary: a_kind_of(Fintoc::V2::CrossborderBeneficiary)
              .and(have_attributes(payload[:beneficiary]))
          )
      end
    end

    describe '#list' do
      before do
        stub_request(:get, "#{collection_url}?direction=mx_to_usd&limit=10" \
                           '&status%5B%5D=pending_funds&status%5B%5D=failed')
          .to_return(body: [payload.merge(beneficiary: nil)].to_json, headers: headers)
      end

      it 'sends the status filter as status[]' do
        expect(manager.list(status: %w[pending_funds failed], direction: 'mx_to_usd', limit: 10))
          .to contain_exactly(have_attributes(**expected_attributes, beneficiary: nil))
      end
    end

    describe '#get' do
      before do
        stub_request(:get, "#{collection_url}/#{payload[:id]}")
          .to_return(body: payload.to_json, headers: headers)
      end

      it 'returns the transfer' do
        expect(manager.get(payload[:id]))
          .to be_a(Fintoc::V2::CrossborderTransfer).and have_attributes(expected_attributes)
      end
    end

    describe '#cancel' do
      let(:canceled) do
        payload.merge(direction: 'usdt_to_mx', status: 'canceled', beneficiary: nil,
                      funding_instructions: nil, canceled_at: '2026-11-09T12:00:00Z')
      end

      before do
        stub_request(:post, "#{collection_url}/#{payload[:id]}/cancel")
          .with(headers: { 'Idempotency-Key' => 'transfer-cancel' })
          .to_return(body: canceled.to_json, headers: headers)
      end

      it 'returns the canceled transfer' do
        expect(manager.cancel(payload[:id], idempotency_key: 'transfer-cancel'))
          .to be_a(Fintoc::V2::CrossborderTransfer).and have_attributes(canceled)
      end

      context 'when the transfer cannot be canceled' do
        before do
          stub_request(:post, "#{collection_url}/xbt_funded/cancel").to_return(
            status: 409, headers: headers,
            body: { error: { type: 'invalid_request_error', code: 'transfer_not_cancellable',
                             message: 'Transfer not cancellable' } }.to_json
          )
        end

        it 'raises the transfer not cancellable error' do
          expect { manager.cancel('xbt_funded') }
            .to raise_error(Fintoc::Errors::TransferNotCancellableError) { |error|
              expect(error).to have_attributes(status: 409, code: 'transfer_not_cancellable')
            }
        end
      end
    end

    describe '#simulate_credit' do
      let(:in_progress) do
        payload.merge(mode: 'test', direction: 'usdt_to_mx', status: 'in_progress',
                      beneficiary: nil, funding_instructions: nil)
      end

      before do
        stub_request(:post, "#{collection_url}/#{payload[:id]}/simulate_credit")
          .to_return(body: in_progress.to_json, headers: headers)
      end

      it 'returns the transfer' do
        expect(manager.simulate_credit(payload[:id]))
          .to be_a(Fintoc::V2::CrossborderTransfer).and have_attributes(in_progress)
      end
    end

    describe '#simulate_deposit' do
      let(:deposited) do
        payload.merge(mode: 'test', direction: 'usdc_to_mx', status: 'in_progress',
                      funds_received_at: '2026-12-02T12:00:00Z',
                      beneficiary: nil, funding_instructions: nil)
      end

      before do
        stub_request(:post, "#{collection_url}/#{payload[:id]}/simulate_deposit")
          .with(headers: { 'Idempotency-Key' => 'deposit-key' })
          .to_return(body: deposited.to_json, headers: headers)
      end

      it 'returns the transfer' do
        expect(manager.simulate_deposit(payload[:id], idempotency_key: 'deposit-key'))
          .to be_a(Fintoc::V2::CrossborderTransfer).and have_attributes(deposited)
      end
    end
  end
end
