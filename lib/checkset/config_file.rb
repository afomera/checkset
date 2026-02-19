# frozen_string_literal: true

require "yaml"

module Checkset
  class ConfigFile
    attr_reader :suites, :checks_dir

    def self.load(path = "checkset.yml")
      return nil unless File.exist?(path)

      new(path)
    end

    def initialize(path)
      data = YAML.safe_load_file(path, permitted_classes: [Symbol])
      @checks_dir = data["checks_dir"]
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
          target_url: config.fetch("target")
        )
      end
    end
  end
end
