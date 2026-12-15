# frozen_string_literal: true

RSpec.describe CheckoutSdk::Payments::PaymentMethodsType do
  let(:spec_values) do
    %w[
      alipay_cn alipay_hk alma applepay bancontact benefit bizum blik card dana eps gcash
      googlepay ideal kakaopay klarna knet mbway mobilepay multibanco octopus p24 paynow
      paypal plaid qpay sepa stcpay stored_card swish tabby tamara tng truemoney twint vipps
      wechatpay
    ]
  end

  # Supported by the API but unlisted in the public specification on purpose.
  let(:sdk_only_values) { %w[remember_me] }

  # Deprecated constants kept for backward compatibility.
  let(:deprecated_values) { %w[giropay sofort] }

  it 'declares exactly the spec values plus the SDK only and deprecated ones' do
    values = described_class.constants.map { |c| described_class.const_get(c) }

    expect(values).to contain_exactly(*(spec_values + sdk_only_values + deprecated_values))
  end
end

RSpec.describe CheckoutSdk::Payments::PaymentSessionsRequest do
  let(:types) { CheckoutSdk::Payments::PaymentMethodsType }

  # Checks the serialized hash and the JSON wire roundtrip carry the same values.
  def expect_wire(request, enabled, disabled)
    hash = CheckoutSdk::JsonSerializer.to_custom_hash(request)
    [hash, JSON.parse(hash.to_json)].each do |body|
      expect(body.values_at('enabled_payment_methods', 'disabled_payment_methods')).to eq([enabled, disabled])
    end
  end

  it 'serializes and roundtrips blik and swish in enabled and disabled payment methods' do
    request = described_class.new
    request.enabled_payment_methods = [types::CARD, types::BLIK, types::SWISH]
    request.disabled_payment_methods = [types::BLIK, types::SWISH]

    expect_wire(request, %w[card blik swish], %w[blik swish])
  end

  it 'serializes every value of the enum in enabled payment methods' do
    all_values = types.constants.map { |c| types.const_get(c) }
    request = described_class.new
    request.enabled_payment_methods = all_values

    expect_wire(request, all_values, nil)
  end

  it 'serializes and roundtrips the swagger examples' do
    request = described_class.new
    request.enabled_payment_methods = [types::CARD, types::APPLEPAY, types::GOOGLEPAY]
    request.disabled_payment_methods = [types::EPS, types::IDEAL, types::KNET]

    expect_wire(request, %w[card applepay googlepay], %w[eps ideal knet])
  end
end
