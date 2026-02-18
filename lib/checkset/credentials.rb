# frozen_string_literal: true

module Checkset
  class Credentials
    def initialize(provider: Checkset.configuration.credentials_provider)
      @provider = provider
    end

    def fetch(key)
      case @provider
      when :env
        ENV.fetch(key.to_s.upcase)
      when :rails_credentials
        fetch_rails_credential(key)
      else
        raise ArgumentError, "Unknown credentials provider: #{@provider}"
      end
    end

    alias_method :[], :fetch

    private

    def fetch_rails_credential(key)
      if defined?(Rails) && Rails.application.respond_to?(:credentials)
        value = Rails.application.credentials.dig(:checkset, key)
        return value if value
      end

      # Fall back to ENV
      ENV.fetch(key.to_s.upcase)
    end
  end
end
