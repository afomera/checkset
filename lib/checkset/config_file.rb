# frozen_string_literal: true

require "yaml"

module Checkset
  class ConfigFile
    attr_reader :suites, :checks_dir, :base_domain

    def self.load(path = "checkset.yml", domain: nil)
      return nil unless File.exist?(path)

      new(path, domain: domain)
    end

    def initialize(path, domain: nil)
      data = YAML.safe_load_file(path, permitted_classes: [Symbol])
      @checks_dir = data["checks_dir"]
      @base_domain = domain || data["base_domain"]
      @suites = parse_suites(data)
    end

    def find_suite(name)
      @suites.find { |s| s.name == name.to_s }
    end

    private

    def parse_suites(data)
      suites_data = data.fetch("suites", {})

      suites_data.map do |name, config|
        Suite.new(
          name: name,
          target_url: interpolate(config.fetch("target"))
        )
      end
    end

    def interpolate(value)
      # Replace %{domain} with base_domain
      result = value.gsub("%{domain}") do
        @base_domain || raise("No domain set — use --domain or set base_domain in checkset.yml")
      end

      # Replace ${ENV_VAR} with environment variables
      result.gsub(/\$\{([^}]+)\}/) do
        ENV.fetch($1) { raise "Environment variable #{$1} is not set" }
      end
    end
  end
end
