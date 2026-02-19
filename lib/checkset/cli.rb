# frozen_string_literal: true

require "optparse"
require "fileutils"

module Checkset
  class CLI
    def initialize(argv)
      @argv = argv
      @init = @argv.first == "init"
      @filter = nil
      @suite_name = nil
      @config_path = "checkset.yml"
      @domain = nil
      @tag = nil
      @clean = false
      parse_options! unless @init
    end

    def run
      if @init
        Init.run
        return
      end

      if @clean
        clean!
        return
      end

      config = Checkset.configuration

      if config.target_url
        run_single(config)
      elsif (config_file = ConfigFile.load(@config_path, domain: @domain))
        run_suites(config, config_file)
      else
        $stderr.puts "Error: --target URL is required (or provide a checkset.yml)"
        $stderr.puts "Usage: bundle exec checkset --target https://staging.myapp.com"
        exit 1
      end
    end

    private

    def clean!
      config = Checkset.configuration
      dirs = [config.screenshots_dir, config.traces_dir, config.results_dir]

      dirs.each do |dir|
        if File.directory?(dir)
          FileUtils.rm_rf(dir)
          puts "Removed #{dir}"
        end
      end

      puts "Clean!"
    end

    def run_single(config)
      cli_reporter = Reporter::CLI.new(target_url: config.target_url)
      json_reporter = Reporter::JSON.new(configuration: config)

      cli_reporter.print_header

      runner = Runner.new(configuration: config, filter: @filter, tag: @tag)
      results = runner.run

      results.each { |r| cli_reporter.report_result(r) }
      cli_reporter.print_summary(results)

      json_path = json_reporter.write(results)
      cli_reporter.print_results_path(json_path)

      exit 1 if results.any?(&:failed?)
    end

    def run_suites(config, config_file)
      config.checks_paths = [config_file.checks_dir] if config_file.checks_dir

      suites = if @suite_name
                 suite = config_file.find_suite(@suite_name)
                 unless suite
                   $stderr.puts "Error: Suite '#{@suite_name}' not found in #{@config_path}"
                   $stderr.puts "Available suites: #{config_file.suites.map(&:name).join(', ')}"
                   exit 1
                 end
                 [suite]
               else
                 config_file.suites
               end

      if suites.empty?
        $stderr.puts "Error: No suites defined in #{@config_path}"
        $stderr.puts ""
        $stderr.puts "Either add suites to your checkset.yml:"
        $stderr.puts ""
        $stderr.puts "  suites:"
        $stderr.puts "    app:"
        $stderr.puts "      target: https://app.%{domain}"
        $stderr.puts ""
        $stderr.puts "Or run against a single target:"
        $stderr.puts ""
        $stderr.puts "  bundle exec checkset --target https://example.com"
        exit 1
      end

      json_reporter = Reporter::JSON.new(configuration: config)
      browser_manager = BrowserManager.new(configuration: config)
      started_at = Process.clock_gettime(Process::CLOCK_MONOTONIC)

      # Preload all check/prep files before spawning threads
      Runner.preload(configuration: config)

      begin
        browser_manager.start!

        mutex = Mutex.new
        suite_outputs = {}

        threads = suites.map do |suite|
          Thread.new do
            runner = Runner.new(
              configuration: config,
              filter: @filter,
              tag: @tag,
              target_url: suite.target_url,
              suite_name: suite.name,
              browser_manager: browser_manager,
              preloaded: true
            )
            results = runner.run
            json_path = mutex.synchronize { json_reporter.write(results, target_url: suite.target_url, suite_name: suite.name) }

            suite_outputs[suite.name] = { suite: suite, results: results, json_path: json_path }
          end
        end

        threads.each(&:join)
      ensure
        browser_manager.stop!
      end

      # Print results in suite order
      any_failed = false
      suites.each do |suite|
        output = suite_outputs[suite.name]
        next unless output

        cli_reporter = Reporter::CLI.new(target_url: suite.target_url, suite_name: suite.name)
        cli_reporter.print_header
        output[:results].each { |r| cli_reporter.report_result(r) }
        cli_reporter.print_summary(output[:results])
        cli_reporter.print_results_path(output[:json_path])

        any_failed = true if output[:results].any?(&:failed?)
      end

      total_duration = Process.clock_gettime(Process::CLOCK_MONOTONIC) - started_at
      all_results = suites.flat_map { |s| suite_outputs.dig(s.name, :results) || [] }
      passed = all_results.count(&:passed?)
      failed = all_results.count(&:failed?)
      skipped = all_results.count { |r| r.status == :skipped }

      puts
      puts "━" * 50
      puts "All suites: #{passed + failed + skipped} checks across #{suites.size} suites — #{passed} passed, #{failed} failed, #{skipped} skipped (#{format("%.1fs", total_duration)})"
      puts

      exit 1 if any_failed
    end

    def parse_options!
      parser = OptionParser.new do |opts|
        opts.banner = "Usage: checkset [options] [CheckName]\n       checkset init"
        opts.separator ""
        opts.separator "Options:"

        opts.on("--target URL", "Target URL to verify against") do |url|
          Checkset.configuration.target_url = url
        end

        opts.on("--suite NAME", "Run only the named suite from checkset.yml") do |name|
          @suite_name = name
        end

        opts.on("--config FILE", "Path to checkset.yml (default: checkset.yml)") do |path|
          @config_path = path
        end

        opts.on("--domain DOMAIN", "Base domain for suite targets (overrides base_domain in yml)") do |domain|
          @domain = domain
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

        opts.on("--tag TAG", "Only run checks tagged with TAG") do |tag|
          @tag = tag.to_sym
        end

        opts.on("--retries N", Integer, "Retry failed checks N times (default: 0)") do |n|
          Checkset.configuration.retries = n
        end

        opts.on("--clean", "Remove all screenshots, traces, and results") do
          @clean = true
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

      remaining = parser.parse(@argv)
      @filter = remaining.first if remaining.any?
    end
  end
end
