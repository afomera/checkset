# frozen_string_literal: true

require "optparse"

module Checkset
  class CLI
    def initialize(argv)
      @argv = argv
      @filter = nil
      parse_options!
    end

    def run
      config = Checkset.configuration

      unless config.target_url
        $stderr.puts "Error: --target URL is required"
        $stderr.puts "Usage: bundle exec checkset --target https://staging.myapp.com"
        exit 1
      end

      cli_reporter = Reporter::CLI.new(target_url: config.target_url)
      json_reporter = Reporter::JSON.new(configuration: config)

      cli_reporter.print_header

      runner = Runner.new(configuration: config, filter: @filter)
      results = runner.run

      results.each { |r| cli_reporter.report_result(r) }
      cli_reporter.print_summary(results)

      json_path = json_reporter.write(results)
      cli_reporter.print_results_path(json_path)

      exit 1 if results.any?(&:failed?)
    end

    private

    def parse_options!
      parser = OptionParser.new do |opts|
        opts.banner = "Usage: checkset [options] [CheckName]"
        opts.separator ""
        opts.separator "Options:"

        opts.on("--target URL", "Target URL to verify against (required)") do |url|
          Checkset.configuration.target_url = url
        end

        opts.on("--headed", "Run browser in headed mode") do
          Checkset.configuration.headless = false
        end

        opts.on("--headless", "Run browser in headless mode (default)") do
          Checkset.configuration.headless = true
        end

        opts.on("--browser TYPE", "Browser type: chromium, firefox, webkit (default: chromium)") do |type|
          Checkset.configuration.browser_type = type.to_sym
        end

        opts.on("--screenshots-dir DIR", "Directory for screenshots") do |dir|
          Checkset.configuration.screenshots_dir = dir
        end

        opts.on("--timeout MS", Integer, "Default timeout in milliseconds") do |ms|
          Checkset.configuration.default_timeout = ms
        end

        opts.on("--playwright-server URL", "WebSocket URL for remote Playwright server") do |url|
          Checkset.configuration.playwright_server_url = url
        end

        opts.on("--slow-mo MS", Integer, "Slow down actions by N milliseconds") do |ms|
          Checkset.configuration.slow_mo = ms
        end

        opts.on("--parallel N", Integer, "Number of concurrent checks (default: 1)") do |n|
          Checkset.configuration.parallel = n
        end

        opts.on("--checks-dir DIR", "Directory containing check files (default: checks)") do |dir|
          Checkset.configuration.checks_paths = [dir]
        end

        opts.on("--preps-dir DIR", "Directory containing prep files (default: preps)") do |dir|
          Checkset.configuration.preps_paths = [dir]
        end

        opts.on("-v", "--version", "Print version") do
          puts "checkset #{Checkset::VERSION}"
          exit
        end

        opts.on("-h", "--help", "Print help") do
          puts opts
          exit
        end
      end

      # Parse known options, remaining args are filter
      remaining = parser.parse(@argv)
      @filter = remaining.first if remaining.any?
    end
  end
end
