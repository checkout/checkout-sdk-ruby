class FakeHttpClient
end

class FakeLogger
end

RSpec.describe CheckoutSdk::StaticKeysSdkCredentials do
  before do
    @secret_key = ENV['CHECKOUT_DEFAULT_SECRET_KEY']
    @public_key = ENV['CHECKOUT_DEFAULT_PUBLIC_KEY']
    @credentials = CheckoutSdk::StaticKeysSdkCredentials.new(@secret_key, @public_key)
    @http_client = FakeHttpClient.new
    @multipart_http_client = FakeHttpClient.new
    @logger = FakeLogger.new
  end

  it 'should create configuration' do
    configuration = CheckoutSdk::CheckoutConfiguration.new(
      @credentials,
      CheckoutSdk::Environment.sandbox,
      @http_client,
      @multipart_http_client,
      @logger
    )

    expect(configuration.credentials).to eq(@credentials)
    expect(configuration.environment.base_uri).to eq(CheckoutSdk::Environment.sandbox.base_uri)
    expect(configuration.environment.base_uri).to eq("https://api.sandbox.checkout.com/")
    expect(configuration.environment.forward_uri).to eq("https://forward.sandbox.checkout.com/")
    expect(configuration.http_client).to eq(@http_client)
    expect(configuration.environment_subdomain).to be_nil
  end

  it 'should have correct forward URL for production' do
    configuration = CheckoutSdk::CheckoutConfiguration.new(
      @credentials,
      CheckoutSdk::Environment.production,
      @http_client,
      @multipart_http_client,
      @logger
    )

    expect(configuration.environment.forward_uri).to eq("https://forward.checkout.com/")
  end

  [
    %w[a https://a.api.sandbox.checkout.com/ https://a.access.sandbox.checkout.com/connect/token],
    %w[ab https://ab.api.sandbox.checkout.com/ https://ab.access.sandbox.checkout.com/connect/token],
    %w[abc https://abc.api.sandbox.checkout.com/ https://abc.access.sandbox.checkout.com/connect/token],
    %w[abc1 https://abc1.api.sandbox.checkout.com/ https://abc1.access.sandbox.checkout.com/connect/token],
    %w[12345domain https://12345domain.api.sandbox.checkout.com/
       https://12345domain.access.sandbox.checkout.com/connect/token],
    %w[pl-vkuhvk4v https://pl-vkuhvk4v.api.sandbox.checkout.com/
       https://vkuhvk4v.access.sandbox.checkout.com/connect/token],
    %w[pl-abc123 https://pl-abc123.api.sandbox.checkout.com/ https://abc123.access.sandbox.checkout.com/connect/token]
  ].each do |subdomain, expected_url, expected_authorization_uri|
    it "should create configuration with subdomain #{subdomain}" do
      environment_subdomain = CheckoutSdk::EnvironmentSubdomain.new(CheckoutSdk::Environment.sandbox, subdomain)

      configuration = CheckoutSdk::CheckoutConfiguration.new(
        @credentials,
        CheckoutSdk::Environment.sandbox,
        @http_client,
        @multipart_http_client,
        @logger,
        environment_subdomain
      )

      expect(configuration.credentials).to eq(@credentials)
      expect(configuration.environment.base_uri).to eq(CheckoutSdk::Environment.sandbox.base_uri)
      expect(configuration.http_client).to eq(@http_client)
      expect(configuration.environment_subdomain.base_uri).to eq(expected_url)
      expect(configuration.environment_subdomain.authorization_uri).to eq(expected_authorization_uri)
    end
  end

  ['', ' ', '  ', ' - ', 'a b', 'ab bc1', 'foo-', '-foo', 'FOO', 'Foo-Bar', 'test-123', 'foo-bar',
   'pl-'].each do |subdomain|
    it "should fail with bad subdomain #{subdomain}" do
      expect do
        CheckoutSdk::EnvironmentSubdomain.new(CheckoutSdk::Environment.sandbox, subdomain)
      end.to raise_error(CheckoutSdk::CheckoutArgumentException, /invalid environment subdomain/)
    end
  end

  it 'should create configuration with subdomain for production' do
    subdomain = '1234prod'
    environment_subdomain = CheckoutSdk::EnvironmentSubdomain.new(CheckoutSdk::Environment.production, subdomain)

    configuration = CheckoutSdk::CheckoutConfiguration.new(
      @credentials,
      CheckoutSdk::Environment.production,
      @http_client,
      @multipart_http_client,
      @logger,
      environment_subdomain
    )

    expect(configuration.credentials).to eq(@credentials)
    expect(configuration.environment.base_uri).to eq(CheckoutSdk::Environment.production.base_uri)
    expect(configuration.http_client).to eq(@http_client)
    expect(configuration.environment_subdomain.base_uri).to eq("https://#{subdomain}.api.checkout.com/")
    expect(configuration.environment_subdomain.authorization_uri).to eq("https://#{subdomain}.access.checkout.com/connect/token")
  end

  it 'should keep the Private Link prefix on the production API host only' do
    subdomain = 'pl-vkuhvk4v'
    environment_subdomain = CheckoutSdk::EnvironmentSubdomain.new(CheckoutSdk::Environment.production, subdomain)

    configuration = CheckoutSdk::CheckoutConfiguration.new(
      @credentials,
      CheckoutSdk::Environment.production,
      @http_client,
      @multipart_http_client,
      @logger,
      environment_subdomain
    )

    expect(configuration.environment_subdomain.subdomain).to eq(subdomain)
    expect(configuration.environment_subdomain.base_uri).to eq('https://pl-vkuhvk4v.api.checkout.com/')
    expect(configuration.environment_subdomain.authorization_uri)
      .to eq('https://vkuhvk4v.access.checkout.com/connect/token')
  end

  [
    [:abc, 'https://abc.api.sandbox.checkout.com/', 'https://abc.access.sandbox.checkout.com/connect/token'],
    [:'pl-abc', 'https://pl-abc.api.sandbox.checkout.com/', 'https://abc.access.sandbox.checkout.com/connect/token']
  ].each do |subdomain, expected_url, expected_authorization_uri|
    it "should accept the subdomain as a Symbol #{subdomain.inspect}" do
      environment_subdomain = CheckoutSdk::EnvironmentSubdomain.new(CheckoutSdk::Environment.sandbox, subdomain)

      expect(environment_subdomain.subdomain).to eq(subdomain)
      expect(environment_subdomain.base_uri).to eq(expected_url)
      expect(environment_subdomain.authorization_uri).to eq(expected_authorization_uri)
    end
  end
end
