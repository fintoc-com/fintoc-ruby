require 'http'
require 'json'
require 'fintoc/utils'
require 'fintoc/errors'
require 'fintoc/constants'
require 'fintoc/version'
require 'fintoc/jws'

module Fintoc
  class BaseClient
    include Utils

    attr_accessor :default_params

    def initialize(api_key, jws_private_key: nil)
      @api_key = api_key
      @user_agent = "fintoc-ruby/#{Fintoc::VERSION}"
      @headers = { Authorization: "Bearer #{@api_key}", 'User-Agent': @user_agent }
      @link_headers = nil
      @link_header_pattern = '<(?<url>.*)>;\s*rel="(?<rel>.*)"'
      @default_params = {}
      @jws = jws_private_key ? Fintoc::JWS.new(jws_private_key) : nil
    end

    def get(version: :v1)
      request('get', version:)
    end

    def delete(version: :v1)
      request('delete', version:)
    end

    def post(version: :v1, use_jws: false, idempotency_key: nil)
      request('post', version:, use_jws:, idempotency_key:)
    end

    def patch(version: :v1, use_jws: false, idempotency_key: nil)
      request('patch', version:, use_jws:, idempotency_key:)
    end

    def put(version: :v1, use_jws: false, idempotency_key: nil)
      request('put', version:, use_jws:, idempotency_key:)
    end

    def request(method, version: :v1, use_jws: false, idempotency_key: nil)
      proc do |resource, form: nil, **kwargs|
        parameters = form ? { form: build_form(form) } : params(method, **kwargs)
        response = make_request(method, resource, parameters, version:, use_jws:, idempotency_key:)
        next nil if response.status.no_content?

        status = response.status
        raise_response_error(response) if status.client_error? || status.server_error?

        content = JSON.parse(response.body, symbolize_names: true)
        @link_headers = response.headers.get('link')
        content
      end
    end

    def fetch_next
      next_ = link_headers['next']
      Enumerator.new do |yielder|
        while next_
          yielder << get.call(next_)
          next_ = link_headers['next']
        end
      end
    end

    def to_s
      visible_chars = 8
      visible_key = @api_key.slice(0, visible_chars)
      hidden_part = '*' * (@api_key.size - visible_chars)
      "#{self.class.name}(🔑=#{visible_key + hidden_part})"
    end

    private

    def client
      @client ||= HTTP.headers(@headers)
    end

    def parse_headers(dict, link)
      matches = link.strip.match(@link_header_pattern)
      dict[matches[:rel]] = matches[:url]
      dict
    end

    def build_url(resource, version: :v1)
      base_url = version == :v2 ? Fintoc::Constants::BASE_URL_V2 : Fintoc::Constants::BASE_URL
      "#{Fintoc::Constants::SCHEME}#{base_url}#{resource}"
    end

    def should_use_jws?(method, use_jws)
      use_jws && @jws && %w[post patch put].include?(method.downcase)
    end

    def should_use_idempotency_key?(method, idempotency_key)
      idempotency_key && %w[post patch put].include?(method.downcase)
    end

    def make_request(
      method, resource, parameters, version: :v1, use_jws: false, idempotency_key: nil
    )
      # this is to handle url returned in the link headers
      # I'm sure there is a better and more clever way to solve this
      if resource.start_with? 'https'
        return client.send(method, resource)
      end

      url = build_url(resource, version:)
      request_client = client

      if should_use_jws?(method, use_jws)
        request_body = parameters[:json]&.to_json || ''
        jws_signature = @jws.generate_signature(request_body)

        request_client = request_client.headers('Fintoc-JWS-Signature' => jws_signature)
      end

      if should_use_idempotency_key?(method, idempotency_key)
        request_client = request_client.headers('Idempotency-Key' => idempotency_key)
      end

      request_client.send(method, url, **parameters)
    end

    def params(method, **kwargs)
      if method == 'get'
        { params: { **@default_params, **kwargs } }
      else
        { json: { **@default_params, **kwargs } }
      end
    end

    def build_form(form)
      form.transform_values do |value|
        next value if value.is_a?(HTTP::FormData::Part)

        file?(value) ? HTTP::FormData::File.new(value) : value
      end
    end

    def file?(value)
      value.respond_to?(:read) || (value.is_a?(String) && File.file?(value))
    end

    def raise_response_error(response)
      status = response.status.code
      body = response.body.to_s
      headers = response.headers.to_h
      error = api_error(body)

      unless error
        raise Fintoc::Errors::UnexpectedResponseError.new(
          "Unexpected HTTP #{status} response without a Fintoc API error", status:, body:, headers:
        )
      end

      raise error_class(error[:code]).new(
        error[:message], error[:doc_url], status:, code: error[:code], body:, headers:
      )
    end

    def api_error(body)
      content = JSON.parse(body, symbolize_names: true)
      error = content[:error] if content.is_a?(Hash)
      error if error.is_a?(Hash)
    rescue JSON::ParserError
      nil
    end

    def error_class(snake_code)
      pascal_klass_name = Utils.snake_to_pascal(snake_code.to_s)
      klass =
        pascal_klass_name.end_with?('Error') ? pascal_klass_name : "#{pascal_klass_name}Error"
      Fintoc::Errors.const_get(klass, false)
    rescue NameError
      Fintoc::Errors::FintocError
    end

    # rubocop:disable Layout/LineLength
    # This attribute getter parses the link headers using some regex 24K magic in the air...
    # Ex.
    # <https://api.fintoc.com/v1/links?page=1>; rel="first", <https://api.fintoc.com/v1/links?page=1>; rel="last"
    # this helps to handle pagination see: https://fintoc.com/docs#paginacion
    # return a hash like { first:"https://api.fintoc.com/v1/links?page=1" }
    #
    # @param link_headers [String]
    # @return [Hash]
    # rubocop:enable Layout/LineLength
    def link_headers
      return if @link_headers.nil?

      @link_headers[0].split(',').reduce({}) { |dict, link| parse_headers(dict, link) }
    end
  end
end
