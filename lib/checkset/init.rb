# frozen_string_literal: true

require "fileutils"

module Checkset
  class Init
    CHECKSET_YML = <<~YAML
      # Base domain for %{domain} interpolation in suite targets
      # base_domain: example.com

      # Directory containing check files (default: checks)
      # checks_dir: checks

      # Define suites to run checks against multiple targets:
      # suites:
      #   app:
      #     target: https://app.%{domain}
      #   admin:
      #     target: https://admin.%{domain}
    YAML

    EXAMPLE_CHECK = <<~RUBY
      # frozen_string_literal: true

      class Checks::HomepageLoads < Checkset::Check
        description "Verifies the homepage loads correctly"
        tags :homepage

        def call
          visit "/"

          verify "page has a title" do
            page.title.is_a?(String) && !page.title.empty?
          end

          verify "page has visible content" do
            page.text_content("body").strip.length > 0
          end
        end
      end
    RUBY

    def self.run(base_dir: ".")
      new(base_dir: base_dir).run
    end

    def initialize(base_dir: ".")
      @base_dir = base_dir
    end

    def run
      create_file("checkset.yml", CHECKSET_YML)
      create_file(File.join("checks", "homepage_loads.rb"), EXAMPLE_CHECK)
    end

    private

    def create_file(relative_path, content)
      path = File.join(@base_dir, relative_path)

      if File.exist?(path)
        puts "  exists  #{relative_path}"
      else
        FileUtils.mkdir_p(File.dirname(path))
        File.write(path, content)
        puts "  create  #{relative_path}"
      end
    end
  end
end
