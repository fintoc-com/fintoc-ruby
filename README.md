# Fintoc meets Ruby

You have just found the [Ruby](https://www.ruby-lang.org/)-flavored client of [Fintoc](https://fintoc.com). It mainly consists of a port (more of a carbon copy, really) of [fintoc-python](https://github.com/fintoc-com/fintoc-python).

## Why?

You can think of [Fintoc API](https://fintoc.com/docs) as a piscola.
And the key ingredient to a properly made piscola are the ice cubes.
Sure, you can still have a [piscola without ice cubes](https://curl.haxx.se/).
But hey… that’s not enjoyable -- why would you do that?
Do yourself a favor: go grab some ice cubes by installing this refreshing library.

## Table of contents

- [Fintoc meets Ruby](#fintoc-meets-ruby)
  - [Why?](#why)
  - [Table of contents](#table-of-contents)
  - [How to Install](#how-to-install)
  - [Quickstart](#quickstart)
  - [Client Architecture](#client-architecture)
    - [**API V1 Client**](#api-v1-client)
    - [**API V2 Client**](#api-v2-client)
    - [**Pagination**](#pagination)
    - [**Backward compatibility**](#backward-compatibility)
  - [Documentation](#documentation)
  - [Examples](#examples)
    - [Movements API Examples](#movements-api-examples)
      - [Get accounts](#get-accounts)
      - [Get movements](#get-movements)
    - [Transfers API Examples](#transfers-api-examples)
      - [Entities](#entities)
      - [Accounts](#accounts)
      - [Account Numbers](#account-numbers)
      - [Transfers](#transfers)
      - [Transfer Batches](#transfer-batches)
      - [Recipients](#recipients)
      - [Crossborder](#crossborder)
      - [Simulate](#simulate)
      - [Account Verifications](#account-verifications)
    - [Entity onboardings API Examples](#entity-onboardings-api-examples)
  - [Idempotency Keys](#idempotency-keys)
    - [Idempotency Examples](#idempotency-examples)
      - [Account Methods with Idempotency Key](#account-methods-with-idempotency-key)
      - [Account Number Methods with Idempotency Key](#account-number-methods-with-idempotency-key)
      - [Transfer Methods with Idempotency Key](#transfer-methods-with-idempotency-key)
      - [Simulation with Idempotency Key](#simulation-with-idempotency-key)
      - [Account Verification with Idempotency Key](#account-verification-with-idempotency-key)
    - [About idempotency keys](#about-idempotency-keys)
  - [Development](#development)
    - [Dependencies](#dependencies)
    - [Setup](#setup)
  - [Contributing](#contributing)

## How to Install

Add this line to your application's Gemfile:

```ruby
gem 'fintoc'
```

And then execute:

  $ bundle install

Or install it yourself as:

  $ gem install fintoc

## Quickstart

1. Get your API key and link your bank account using the [Fintoc dashboard](https://app.fintoc.com/login).
2. Open your command-line interface.
3. Write a few lines of Ruby code to see your bank movements.

```ruby
require 'fintoc'

client = Fintoc::Client.new('api_key', jws_private_key: 'jws_private_key')
link = client.v1.links.get('link_token')
account = link.find(type: 'checking_account')

# Get the last 30 movements
movements = account.movements.list

# Or get all the movements since a specific date
movements = account.movements.list(since: '2020-08-15')
```

And that’s it!

## Client Architecture

The Fintoc Ruby client is organized into separate clients that mirror the official API structure:

### **API V1 Client**

The API V1 client provides access to the Movements, Payments and Webhooks APIs:

```ruby
client = Fintoc::Client.new('api_key', jws_private_key: 'jws_private_key')

# Link management
links = client.v1.links.list
link = client.v1.links.get('link_token')
link = client.v1.links.exchange(exchange_token: 'exchange_token')
client.v1.links.update('link_token', active: false)
client.v1.links.delete('link_id')
link_intent = client.v1.link_intents.create(country: 'cl', holder_type: 'business', product: 'movements')
institutions = client.v1.institutions.list(country: 'cl')

# Account access
account = link.find(id: account_id)
accounts = client.v1.accounts.list(link_token: 'link_token')
account = client.v1.accounts.get('account_id', link_token: 'link_token')
movement = client.v1.movements.get('account_id', 'movement_id', link_token: 'link_token')

# Refresh intents
refresh_intent = client.v1.refresh_intents.create(link_token: 'link_token', refresh_type: 'only_last')
refresh_intent = client.v1.refresh_intents.create(link_token: 'link_token', bank_account_ids: ['acc_123'])
refresh_intents = client.v1.refresh_intents.list(link_token: 'link_token')

# Fiscal data (invoices, tax returns and tax statements) of a link
invoices = client.v1.invoices.list(link_token: 'link_token', since: '2026-01-01')
tax_return = client.v1.tax_returns.get('tax_return_id', link_token: 'link_token')
tax_statements = client.v1.tax_statements.list(link_token: 'link_token')

# Payment intents and payment links
payment_intent = client.v1.payment_intents.create(amount: 1000, currency: 'CLP')
client.v1.payment_intents.expire('payment_intent_id')
payment_link = client.v1.payment_links.create(amount: 1000, currency: 'CLP')
client.v1.payment_links.cancel('payment_link_id')

# Subscriptions and charges
subscription_intent = client.v1.subscription_intents.create(customer_email: 'payer@example.com')
subscriptions = client.v1.subscriptions.list
charge = client.v1.charges.create(amount: 1000, currency: 'CLP', subscription_id: 'sub_id')
client.v1.charges.update('charge_id', amount: 2000)
client.v1.charges.cancel('charge_id')

# Refunds
refund = client.v1.refunds.create(resource_id: 'pi_id', resource_type: 'payment_intent')
client.v1.refunds.cancel('refund_id')
voucher = client.v1.refunds.voucher_url('refund_id') # => { url: '...' }

# Payouts. `list_resources` returns payment intents, charges or refunds
payouts = client.v1.payouts.list(status: 'succeeded')
resources = client.v1.payouts.list_resources('payout_id', resource_type: 'payment_intent')
# Payout items, when the payout's `items_status` is 'ready'
items = client.v1.payouts.list_items('payout_id', resource_type: %w[refund chargeback])

# Disputes
disputes = client.v1.disputes.list(status: 'needs_response')
client.v1.disputes.create_document('dispute_id', file: 'path/to/evidence.pdf')
client.v1.disputes.submit_for_review('dispute_id')

# Referred organizations
organization = client.v1.organizations.create(
  name: 'Empresa SpA',
  tax_id: '11.111.111-1',
  founder_email: 'founder@example.com',
  products: { business_accounts: {} },
  external_reference: 'SOL-123'
)
client.v1.organizations.update(
  organization.id,
  founder_email: 'new-founder@example.com',
  previous_founder_email: 'founder@example.com'
)
```

### **API V2 Client**

The API V2 client provides access to the Transfers, Payments and Billing APIs:

```ruby
client = Fintoc::Client.new('api_key', jws_private_key: 'jws_private_key')

# Entities
entities = client.v2.entities.list
entity = client.v2.entities.get('entity_id')

# Accounts
accounts = client.v2.accounts.list
account = client.v2.accounts.get('account_id')
account = client.v2.accounts.create(entity_id: 'entity_id', description: 'My Account')
client.v2.accounts.update('account_id', description: 'Updated')

# Account Numbers
account_numbers = client.v2.account_numbers.list
account_number = client.v2.account_numbers.get('account_number_id')
account_number = client.v2.account_numbers.create(account_id: 'account_id', description: 'Main')
client.v2.account_numbers.update('account_number_id', description: 'Updated')

# Transfers
transfers = client.v2.transfers.list
transfer = client.v2.transfers.get('transfer_id')
transfer = client.v2.transfers.create(
  amount: 1000,
  currency: 'CLP',
  account_id: 'account_id',
  counterparty: {...}
)
client.v2.transfers.return('transfer_id')

# Transfer Batches
transfer_batches = client.v2.transfer_batches.list
transfer_batch = client.v2.transfer_batches.get('transfer_batch_id')
transfer_batch = client.v2.transfer_batches.create(
  description: 'Supplier payments',
  currency: 'MXN',
  transfers: [{...}]
)

# Recipients
recipients = client.v2.recipients.list(entity_id: 'entity_id')
recipient = client.v2.recipients.get('recipient_id')
recipient = client.v2.recipients.create(
  entity_id: 'entity_id',
  account_number: 'account_number',
  holder_name: 'Jon Snow'
)
recipient = client.v2.recipients.update('recipient_id', alias: 'Jon')
client.v2.recipients.delete('recipient_id')

# Simulate
simulated_transfer = client.v2.simulate.receive_transfer(
  account_number_id: 'account_number_id',
  amount: 1000,
  currency: 'CLP'
)

# Account Verifications
account_verifications = client.v2.account_verifications.list
account_verification = client.v2.account_verifications.get('account_verification_id')
account_verification = client.v2.account_verifications.create(account_number: 'account_number')

# Entity onboardings
entity = client.v2.entities.get('entity_id')
onboardings = entity.onboardings.list
onboarding = entity.onboardings.get('onboarding_id')

# Settlement account of an entity
settlement_account = client.v2.entities.settlement_account('entity_id')

# Transfer receipts
receipt = client.v2.transfers.receipt('transfer_id') # => { download_url: '...', ... }

# Customers and payment methods
customer = client.v2.customers.create(email: 'customer@example.com', name: 'Jon Snow')
# Replaces the customer's metadata; omitted keys are removed
customer = client.v2.customers.update('customer_id', metadata: { channel: 'digital' })
customer = client.v2.customers.update('customer_id', default_payment_method: 'payment_method_id')
payment_methods = client.v2.payment_methods.list(customer: 'customer_id')
client.v2.payment_methods.cancel('payment_method_id')
mandate = client.v2.payment_methods.mandate_document('payment_method_id')
installments = client.v2.payment_methods.installments('payment_method_id', amount: 1000, currency: 'CLP')
# => {
#      available_installments: [3, 6, 12],
#      installment_options: [
#        { count: 3, financed_by: 'merchant' },
#        { count: 6, financed_by: 'issuer' },
#        { count: 12, financed_by: 'issuer' }
#      ]
#    }
# Mexican direct debit mandates are sent as multipart. Nested fields are sent in
# bracket notation and consent documents accept a path or an IO.
payment_method = client.v2.payment_methods.create(
  type: 'mx_direct_debit',
  customer: 'customer_id',
  mx_direct_debit: {
    account_number: '000000000000000000',
    account_type: 'clabe',
    interval: 'month',
    interval_count: 1,
    max_amount: 100000,
    consent_documents: {
      contract: 'contract.pdf', selfie: 'selfie.jpg', id_front: 'front.jpg', id_back: 'back.jpg'
    }
  }
)

# Payment intents, checkout sessions and setup intents
payment_intent = client.v2.payment_intents.create(
  amount: 5000, currency: 'CLP', payment_method: 'payment_method_id'
)
client.v2.payment_intents.cancel('payment_intent_id')
eligibility = client.v2.payment_intents.check_eligibility(
  amount: 5000, currency: 'CLP', sender_account: { institution_id: 'cl_banco_de_chile' }
)
checkout_session = client.v2.checkout_sessions.create(currency: 'CLP', flow: 'payment', amount: 5000)
client.v2.checkout_sessions.expire('checkout_session_id')
# Charge the card submitted to a `ui_mode: 'fields'` session. Call it again while
# the session is still `in_progress` (202 Accepted) to get the result. Optional
# `metadata` is merged into the session and its payment intent.
checkout_session = client.v2.checkout_sessions.confirm('checkout_session_id', metadata: { order_id: '123' })
setup_intent = client.v2.setup_intents.get('setup_intent_id')

# Products, subscriptions and invoices
product = client.v2.products.create(name: 'Gym membership')
subscription = client.v2.subscriptions.create(customer: 'customer_id', items: [{...}])
subscription.subscription_items.create(price_data: {...}, quantity: 1)
client.v2.subscriptions.cancel('subscription_id')
invoice = client.v2.invoices.create(customer: 'customer_id', lines: [{...}])
client.v2.invoices.finalize('invoice_id')
client.v2.invoices.pay('invoice_id', external_payment: true)
invoice.invoice_lines.update('invoice_line_id', quantity: 2)

# Events
events = client.v2.events.list(type: 'payment_intent.succeeded')
event = client.v2.events.get('event_id')
```

### **Pagination**

Manager `list` methods (`client.v1.*`, `client.v2.*`) return a single page. Pass the pagination params to fetch the next one: `page` and `per_page` in V1, and `limit` and `starting_after` in V2.

### **Backward compatibility**

The methods of the previous `Fintoc::Client` class implementation are kept for backward compatibility purposes.

```ruby
client = Fintoc::Client.new('api_key', jws_private_key: 'jws_private_key')

link = client.get_link('link_token')
links = client.get_links
client.delete_link(link.id)
account = client.get_account('link_token', 'account_id')
```

## Documentation

This client covers the public `v1` and `v2` endpoints of the Fintoc API. For complete information about the API, head to the [docs](https://docs.fintoc.com/reference).

## Examples

### Movements API Examples

#### Get accounts

```ruby
require 'fintoc'

client = Fintoc::Client.new('api_key', jws_private_key: 'jws_private_key')
link = client.v1.links.get('link_token')
puts link.accounts

# Or... you can pretty print all the accounts in a Link

link = client.v1.links.get('link_token')
link.show_accounts

```

If you want to find a specific account in a link, you can use **find**. You can search by any account field:

```ruby
require 'fintoc'

client = Fintoc::Client.new('api_key', jws_private_key: 'jws_private_key')
link = client.v1.links.get('link_token')
account = link.find(type: 'checking_account')

# Or by number
account = link.find(number: '1111111')

# Or by account id
account = link.find(id: 'sdfsdf234')
```

You can also search for multiple accounts matching a specific criteria with **find_all**:

```ruby
require 'fintoc'

client = Fintoc::Client.new('api_key', jws_private_key: 'jws_private_key')
link = client.v1.links.get('link_token')
accounts = link.find_all(currency: 'CLP')
```

To update the account balance you can use **update_balance**:

```ruby
require 'fintoc'

client = Fintoc::Client.new('api_key', jws_private_key: 'jws_private_key')
link = client.v1.links.get('link_token')
account = link.find(number: '1111111')
account.update_balance
```

#### Get movements

```ruby
require 'fintoc'
require 'time'

client = Fintoc::Client.new('api_key', jws_private_key: 'jws_private_key')
link = client.v1.links.get('link_token')
account = link.find(type: 'checking_account')

# You can get the account movements since a specific DateTime
yesterday = DateTime.now - 1
account.movements.list(since: yesterday)

# Or you can use an ISO 8601 formatted string representation of the Date
account.movements.list(since: '2020-01-01')

# You can also set how many movements you want per_page
account.movements.list(since: '2020-01-01', per_page: 100)
```

Calling **movements.list** without arguments gets the last 30 movements of the account

### Transfers API Examples

#### Entities

```ruby
require 'fintoc'

client = Fintoc::Client.new('api_key', jws_private_key: 'jws_private_key')

# Get all entities
entities = client.v2.entities.list

# Get a specific entity
entity = client.v2.entities.get('entity_id')
```

You can also list entities with pagination:

```ruby
# Get entities with pagination
entities = client.v2.entities.list(limit: 10, starting_after: 'entity_id')
```

#### Accounts

```ruby
require 'fintoc'

client = Fintoc::Client.new('api_key', jws_private_key: 'jws_private_key')

# Create an account
account = client.v2.accounts.create(
  entity_id: 'entity_id',
  description: 'My Business Account'
)

# Get a specific account
account = client.v2.accounts.get('account_id')

# List all accounts
accounts = client.v2.accounts.list

# Update an account
updated_account = client.v2.accounts.update('account_id', description: 'Updated Description')

# Get the account certificate (signed download URL)
certificate = client.v2.accounts.certificate('account_id')
certificate.download_url
```

#### Account Numbers

```ruby
require 'fintoc'

client = Fintoc::Client.new('api_key', jws_private_key: 'jws_private_key')

# Create an account number
account_number = client.v2.account_numbers.create(
  account_id: 'account_id',
  description: 'Main account number'
)

# Get a specific account number
account_number = client.v2.account_numbers.get('account_number_id')

# List all account numbers
account_numbers = client.v2.account_numbers.list

# Update an account number
updated_account_number = client.v2.account_numbers.update(
  'account_number_id',
  description: 'Updated account number'
)

# Get the certificate for an account number
certificate = client.v2.account_numbers.certificate('account_number_id')
```

#### Transfers

```ruby
require 'fintoc'

client = Fintoc::Client.new('api_key', jws_private_key: 'jws_private_key')

# Create a transfer
transfer = client.v2.transfers.create(
  amount: 10000,
  currency: 'CLP',
  account_id: 'account_id',
  counterparty: {
    name: 'John Doe',
    rut: '12345678-9',
    email: 'john@example.com',
    bank: 'banco_de_chile',
    account_type: 'checking_account',
    account_number: '1234567890'
  }
)

# Get a specific transfer
transfer = client.v2.transfers.get('transfer_id')

# List all transfers
transfers = client.v2.transfers.list

# Return a transfer
returned_transfer = client.v2.transfers.return('transfer_id')
```

#### Transfer Batches

```ruby
require 'fintoc'

client = Fintoc::Client.new('api_key', jws_private_key: 'jws_private_key')

# Create a transfer batch. Each transfer has the same shape as `transfers.create`, without `currency`
transfer_batch = client.v2.transfer_batches.create(
  description: 'Supplier payments',
  currency: 'MXN',
  transfers: [
    {
      account_id: 'account_id',
      amount: 10000,
      comment: 'Invoice 1234',
      reference_id: '123456',
      counterparty: { account_number: '735969000000203297' }
    }
  ]
)

# Get a specific transfer batch
transfer_batch = client.v2.transfer_batches.get('transfer_batch_id')

# List transfer batches, optionally filtered by status and creation date
transfer_batches = client.v2.transfer_batches.list(
  'status[]': %w[succeeded partially_succeeded],
  since: '2026-10-01T00:00:00Z',
  until: '2026-10-31T23:59:59Z'
)

# List the transfers of a batch
transfers = client.v2.transfers.list(transfer_batch_id: 'transfer_batch_id')
```

#### Recipients

```ruby
require 'fintoc'

client = Fintoc::Client.new('api_key', jws_private_key: 'jws_private_key')

# Create a recipient
recipient = client.v2.recipients.create(
  entity_id: 'entity_id',
  account_number: '000000001',
  holder_name: 'Jon Snow',
  account_type: 'checking_account',
  holder_id: '11.111.111-1',
  holder_type: 'person',
  institution_id: 'cl_banco_de_chile',
  alias: 'Jon',
  email: 'jon.snow@example.com'
)

# Get a specific recipient
recipient = client.v2.recipients.get('recipient_id')

# List recipients, optionally filtered
recipients = client.v2.recipients.list(entity_id: 'entity_id', holder_type: 'person')

# Update a recipient
recipient = client.v2.recipients.update('recipient_id', alias: 'Lord Snow')

# Delete a recipient
client.v2.recipients.delete('recipient_id')
```

#### Crossborder

Crossborder beneficiaries, invoices, quotes and transfers are under the `v2.crossborder` namespace.
Create a quote to lock the exchange rate, and accept it with a transfer to a beneficiary:

```ruby
require 'fintoc'

client = Fintoc::Client.new('api_key')

beneficiary = client.v2.crossborder.beneficiaries.create(
  holder_type: 'business',
  business_name: 'Acme LLC',
  account_identifier: '123456789',
  routing_number: '021000021',
  bank_name: 'JPMorgan Chase Bank, N.A.',
  address: { street_line1: '100 Main St', city: 'New York', state: 'NY', postal_code: '10001' }
)
beneficiaries = client.v2.crossborder.beneficiaries.list(limit: 10)
client.v2.crossborder.beneficiaries.delete(beneficiary.id) # archives the beneficiary

wallet = client.v2.crossborder.beneficiaries.create(
  holder_type: 'business',
  business_name: 'Acme LLC',
  account_scheme: 'evm_address',
  network: 'polygon',
  account_identifier: '0x52908400098527886E0F7030069857D2E4169EE7'
)

quote = client.v2.crossborder.quotes.create(direction: 'mx_to_usd', source_amount: 200001)
quote = client.v2.crossborder.quotes.get(quote.id)
# USDT/USDC quotes accept a network: polygon (default), ethereum or bsc (USDT only)
usdc_quote = client.v2.crossborder.quotes.create(
  direction: 'usdc_to_mx', source_amount: 20000000, network: 'ethereum'
)

transfer = client.v2.crossborder.transfers.create(
  quote_id: quote.id, beneficiary_id: beneficiary.id, reference: 'Factura 123'
)

# To China or Hong Kong: fix the amount the cn_hk_bank beneficiary receives and attach an invoice
cn_quote = client.v2.crossborder.quotes.create(
  direction: 'mx_to_cn_hk', target_amount: 500000, beneficiary_id: 'cn_hk_bank_beneficiary_id'
)
cn_quote.destination_country # => 'CN'
invoice = client.v2.crossborder.invoices.create(file: 'invoice-001.pdf') # PDF path or IO
client.v2.crossborder.transfers.create(
  quote_id: cn_quote.id, beneficiary_id: 'cn_hk_bank_beneficiary_id', invoice_id: invoice.id
)

# To the eurozone: an iban beneficiary with a bic, and the EUR cents it receives
iban = client.v2.crossborder.beneficiaries.create(
  holder_type: 'business',
  business_name: 'Acme GmbH',
  account_scheme: 'iban',
  account_identifier: 'DE89370400440532013000',
  country: 'DE',
  bank_name: 'Commerzbank',
  bic: 'COBADEFFXXX'
)
eur_quote = client.v2.crossborder.quotes.create(
  direction: 'mx_to_eur', target_amount: 100000, beneficiary_id: iban.id
)
client.v2.crossborder.transfers.create(quote_id: eur_quote.id, beneficiary_id: iban.id)

# usd_to_mx quotes can fix the pesos to receive instead of the dollars to send
client.v2.crossborder.quotes.create(direction: 'usd_to_mx', target_amount: 2000000)
# usdt_to_mx and usdc_to_mx transfers require the network where the payer sends the funds
client.v2.crossborder.transfers.create(quote_id: usdc_quote.id, network: 'ethereum')
transfer.funding_instructions[:clabe]
transfers = client.v2.crossborder.transfers.list(status: %w[pending_funds failed], direction: 'mx_to_usd')
transfer = client.v2.crossborder.transfers.get('crossborder_transfer_id')

# Transfers waiting for their funds (pending_funds) can be canceled, except usd_to_mx
client.v2.crossborder.transfers.cancel('crossborder_transfer_id')
# Test mode only: simulates the arrival of the pesos of a usdt_to_mx transfer
client.v2.crossborder.transfers.simulate_credit('crossborder_transfer_id')
# Test mode only: simulates the arrival of the crypto of a usdt_to_mx or usdc_to_mx transfer
client.v2.crossborder.transfers.simulate_deposit('crossborder_transfer_id')
```

#### Simulate

```ruby
require 'fintoc'

client = Fintoc::Client.new('api_key', jws_private_key: 'jws_private_key')

# Simulate receiving a transfer
simulated_transfer = client.v2.simulate.receive_transfer(
  account_number_id: 'account_number_id',
  amount: 5000,
  currency: 'CLP'
)
```

#### Account Verifications

```ruby
require 'fintoc'

client = Fintoc::Client.new('api_key', jws_private_key: 'jws_private_key')

# Create an account verification
account_verification = client.v2.account_verifications.create(account_number: 'account_number')

# Create an account verification for a Chilean account
account_verification = client.v2.account_verifications.create(
  account_number: '000000001',
  institution_id: 'cl_banco_de_chile',
  account_type: 'checking_account',
  holder_id: '11.111.111-1'
)

# Get a specific account verification
account_verification = client.v2.account_verifications.get('account_verification_id')

# List all account verifications
account_verifications = client.v2.account_verifications.list
```

### Entity onboardings API Examples

An entity onboarding represents the onboarding process for an entity. You access it from
an `Entity` instance (`entity.onboardings`); the full lifecycle is available: list,
retrieve, create, submit, and upload documents to a slot.

```ruby
require 'fintoc'

client = Fintoc::Client.new('api_key', jws_private_key: 'jws_private_key')
entity = client.v2.entities.get('entity_id')

# List the onboardings of an entity (cursor-paginated, light shape)
onboardings = entity.onboardings.list

# Retrieve a single onboarding (full shape, includes legal representatives,
# shareholders and documents)
onboarding = entity.onboardings.get('onboarding_id')
puts onboarding                     # 📋 Onboarding onbprc_0ujs... (in_progress)
onboarding.type                     # => 'account_holder'
onboarding.legal_representatives    # => array of legal representative hashes
onboarding.shareholders             # => array of shareholder hashes
onboarding.documents                # => array of document hashes

# Create an onboarding. `type` selects the onboarding to run (`account_holder` or
# `settlement_recipient`) and `data` holds the nested structures, which are passed
# through as-is and validated by the API.
onboarding = entity.onboardings.create(
  type: 'account_holder',
  data: {
    company_information: {
      incorporation_date: '2020-01-15',
      business_activity: 'Servicios financieros',
      fiscal_address: 'Av. Reforma 123, CDMX',
      business_address: 'Av. Insurgentes 456, CDMX',
      settlement_account: '646180357600000013',
      phone: '+521111111111'
    },
    legal_representatives: [
      {
        first_name: 'Jane',
        last_name: 'Doe',
        email: 'jane@acme.com',
        nationality: 'mx',
        identification_number: 'AAAA010101HDFAAA01',
        position: 'Director General'
      }
    ],
    transactional_profile: {
      resource_origins: %w[trusts investments],
      monthly_amount_range: '1_500000',
      monthly_operations_range: '1_15000'
    },
    shareholders: [
      {
        type: 'natural_person',
        name: 'Jane',
        last_name: 'Doe',
        holder_id: 'AAAA010101AAA',
        nationality: 'mx',
        percentage: 100
      }
    ]
  }
)

# Upload a document for a given slot (multipart). `file:` accepts a path or an IO.
entity.onboardings.upload_document('onboarding_id', 'slot_key', file: 'path/to/file.pdf')

# Upload a document for a specific shareholder (multipart).
entity.onboardings.upload_shareholder_document(
  'onboarding_id', 'shareholder_id', file: 'path/to/file.pdf'
)

# Upload a document for a specific legal representative (multipart).
# Slots: `identification` and `power_of_attorney`.
entity.onboardings.upload_legal_representative_document(
  'onboarding_id', 'legal_representative_id', 'identification', file: 'path/to/file.pdf'
)

# Add another document to a slot that accepts several documents (multipart).
entity.onboardings.append_document('onboarding_id', 'slot_key', file: 'path/to/file.pdf')

# Delete a document from a slot.
entity.onboardings.delete_document('onboarding_id', 'slot_key', 'document_id')

# Submit the onboarding for review.
onboarding = entity.onboardings.submit('onboarding_id')
```

## Idempotency Keys

The Fintoc API supports [idempotency](https://docs.fintoc.com/reference/idempotent-requests) for safely retrying requests without accidentally performing the same operation twice. This is particularly useful when creating transfers, account numbers, accounts, or other resources where you want to avoid duplicates due to network issues.

To use idempotency keys, provide an `idempotency_key` parameter when making POST/PATCH requests:

### Idempotency Examples

#### Account Methods with Idempotency Key

Create and update methods support the use of idempotency keys to prevent duplication:

```ruby
require 'fintoc'
require 'securerandom'

client = Fintoc::Client.new('api_key', jws_private_key: 'jws_private_key')

idempotency_key = SecureRandom.uuid
account = client.v2.accounts.create(
  entity_id: 'entity_id', description: 'My Business Account', idempotency_key:
)

idempotency_key = SecureRandom.uuid
updated_account = client.v2.accounts.update(
  'account_id', description: 'Updated Description', idempotency_key:
)
```

Simulation of transfers can also be done with idempotency key:

```ruby
idempotency_key = SecureRandom.uuid
account.simulate_receive_transfer(amount: 1000, idempotency_key:)
```

#### Account Number Methods with Idempotency Key

Create and update methods support the use of idempotency keys as well:

```ruby
idempotency_key = SecureRandom.uuid
account_number = client.v2.account_numbers.create(
  account_id: 'account_id', description: 'Main account number', idempotency_key:
)

idempotency_key = SecureRandom.uuid
updated_account_number = client.v2.account_numbers.update(
  'account_number_id', description: 'Updated description', idempotency_key:
)
```

Simulation of transfers can also be done with idempotency key:

```ruby
account_number.simulate_receive_transfer(amount: 1000, currency: 'MXN', idempotency_key:)
```

#### Transfer Methods with Idempotency Key

Creating and returning transfers support the use of idempotency keys:

```ruby
idempotency_key = SecureRandom.uuid
transfer = client.v2.transfers.create(
  amount: 10000, currency: 'CLP', account_id: 'account_id', counterparty: { ... }, idempotency_key:
)

idempotency_key = SecureRandom.uuid
returned_transfer = client.v2.transfers.return('transfer_id', idempotency_key:)
```

Returning a transfer as an instance method also supports the use of idempotency key:

```ruby
idempotency_key = SecureRandom.uuid
transfer.return_transfer(idempotency_key:)
```

#### Simulation with Idempotency Key

For simulating transfers, the use of idempotency keys is also supported:

```ruby
idempotency_key = SecureRandom.uuid
simulated_transfer = client.v2.simulate.receive_transfer(
  account_number_id: 'account_number_id', amount: 5000, currency: 'CLP', idempotency_key:
)
```

#### Account Verification with Idempotency Key

```ruby
idempotency_key = SecureRandom.uuid
account_verification = client.v2.account_verifications.create(
  account_number: 'account_number', idempotency_key:
)
```

### About idempotency keys

- Idempotency keys can be up to 255 characters long
- Use consistent unique identifiers for the same logical operation (e.g. order IDs, transaction references). If you set them randomly, we suggest using V4 UUIDs, or another random string with enough entropy to avoid collisions.
- The same idempotency key will return the same result, including errors
- Keys are automatically removed after 24 hours
- Only POST and PATCH requests currently support idempotency keys
- If parameters differ with the same key, an error will be raised

For more information, see the [Fintoc API documentation on idempotent requests](https://docs.fintoc.com/reference/idempotent-requests).

## Development

### Dependencies

Development requires Ruby 3.2.2+, Bundler 2.7.1, Git and Make. No local services or API credentials are required.

### Setup

```bash
git clone https://github.com/fintoc-com/fintoc-ruby.git
cd fintoc-ruby
make
make setup
make test-file FILE=spec/lib/fintoc/v1/link_spec.rb
make lint
```

`make` prints help offline. `make setup` runs `bin/setup` to install the locked gems and is safe to repeat. `make teardown` leaves installed gems in place.

Use `make test` for the full suite. Both Make test targets disable VCR recording, so a missing cassette fails instead of contacting the API. Direct RSpec and Rake commands retain their existing recording behavior.

## Contributing

Bug reports and pull requests are welcome on GitHub at [https://github.com/fintoc-com/fintoc-ruby](https://github.com/fintoc-com/fintoc-ruby).
