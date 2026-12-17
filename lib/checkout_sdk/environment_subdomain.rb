# frozen_string_literal: true

module CheckoutSdk
  # The merchant-specific subdomain applied to an environment's API and OAuth token hosts.
  # A Private Link subdomain (`pl-` prefix) applies the prefix to the API host only: the
  # token host always uses the subdomain without `pl-`.
  #
  # @!attribute base_uri
  #   @return [String] The API URL, with the subdomain as given (including any `pl-` prefix),
  #     for example `https://pl-vkuhvk4v.api.checkout.com/`.
  # @!attribute authorization_uri
  #   @return [String] The OAuth token URL, with the subdomain without a Private Link `pl-`
  #     prefix, for example `https://vkuhvk4v.access.checkout.com/connect/token`.
  # @!attribute environment
  #   @return [Environment]
  # @!attribute subdomain
  #   @return [String, Symbol] The subdomain as given.
  class EnvironmentSubdomain
    attr_reader :base_uri, :authorization_uri, :environment, :subdomain

    # Prefix of a Private Link subdomain. Private Link covers the API host only.
    PRIVATE_LINK_PREFIX = 'pl-'
    # Valid subdomain: an optional Private Link prefix followed by lowercase letters and digits.
    SUBDOMAIN_PATTERN = /\A(?:#{Regexp.escape(PRIVATE_LINK_PREFIX)})?[a-z0-9]+\z/.freeze
    private_constant :PRIVATE_LINK_PREFIX, :SUBDOMAIN_PATTERN

    # Initializes the EnvironmentSubdomain with the given environment and subdomain.
    #
    # @param environment [Environment] The environment object which should have a base_uri method.
    # @param subdomain [String, Symbol] The subdomain to prepend to the environment's API host, as given,
    #   and to its OAuth token host without a Private Link `pl-` prefix.
    # @raise [CheckoutArgumentException] If the subdomain is not a valid merchant-specific
    #   subdomain.
    def initialize(environment, subdomain)
      @environment = environment
      @subdomain = subdomain
      @base_uri = create_url_with_subdomain(environment.base_uri, subdomain)
      @authorization_uri = create_url_with_subdomain(environment.authorization_uri, subdomain,
                                                     strip_private_link: true)
    end

    private

    # Applies subdomain transformation to any given URI, prepending the subdomain to the host.
    # The subdomain is validated as given, before any Private Link prefix is removed.
    #
    # @param original_url [String] The original URL to transform.
    # @param subdomain [String, Symbol] The subdomain to prepend to the host.
    # @param strip_private_link [Boolean] Whether to prepend the subdomain without its `pl-` prefix.
    # @return [String] The transformed URL with subdomain.
    # @raise [CheckoutArgumentException] If the subdomain is not a valid merchant-specific
    #   subdomain.
    def create_url_with_subdomain(original_url, subdomain, strip_private_link: false)
      unless subdomain =~ SUBDOMAIN_PATTERN
        raise CheckoutArgumentException,
              'invalid environment subdomain - provide your merchant-specific subdomain, ' \
              'typically your client ID excluding the cli_ prefix (see ' \
              'https://api-reference.checkout.com/#section/Base-URLs)'
      end

      host_subdomain = strip_private_link ? subdomain.to_s.delete_prefix(PRIVATE_LINK_PREFIX) : subdomain
      url_parts = URI.parse(original_url)
      new_host = "#{host_subdomain}.#{url_parts.host}"

      port = url_parts.scheme == 'https' && url_parts.port == 443 ? nil : url_parts.port

      URI::Generic.build(
        scheme: url_parts.scheme,
        userinfo: url_parts.userinfo,
        host: new_host,
        port: port,
        path: url_parts.path,
        query: url_parts.query,
        fragment: url_parts.fragment
      ).to_s
    end
  end
end
