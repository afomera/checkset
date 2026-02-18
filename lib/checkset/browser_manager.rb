# frozen_string_literal: true

module Checkset
  class BrowserManager
    def initialize(configuration: Checkset.configuration)
      @configuration = configuration
      @execution = nil
      @playwright = nil
      @browser = nil
    end

    def start!
      require "playwright"

      if @configuration.playwright_server_url
        start_remote!
      else
        start_local!
      end
    end

    def stop!
      @browser&.close
      @execution&.stop
      @browser = nil
      @playwright = nil
      @execution = nil
    end

    def with_context
      viewport = @configuration.viewport_size
      context = @browser.new_context(
        viewport: { width: viewport[:width], height: viewport[:height] }
      )
      context.set_default_timeout(@configuration.default_timeout)
      context.tracing.start(screenshots: true, snapshots: true)

      page = context.new_page
      yield page, context
    ensure
      context&.close
    end

    private

    def start_local!
      cli_path = @configuration.playwright_cli_path || find_playwright_cli
      launch_options = { headless: @configuration.headless }
      launch_options[:slowMo] = @configuration.slow_mo if @configuration.slow_mo

      @execution = Playwright.create(playwright_cli_executable_path: cli_path)
      @playwright = @execution.playwright
      @browser = @playwright.send(@configuration.browser_type).launch(**launch_options)
    end

    def start_remote!
      @playwright = Playwright.connect_to_playwright_server(@configuration.playwright_server_url)
      launch_options = { headless: @configuration.headless }
      launch_options[:slowMo] = @configuration.slow_mo if @configuration.slow_mo

      @browser = @playwright.send(@configuration.browser_type).launch(**launch_options)
    end

    def find_playwright_cli
      # Check common locations
      candidates = [
        File.join(Dir.pwd, "node_modules", ".bin", "playwright"),
        `which playwright 2>/dev/null`.strip
      ]

      candidates.each do |path|
        return path if !path.empty? && File.exist?(path)
      end

      raise <<~MSG
        Could not find Playwright CLI. Either:
        1. Install it: npm install playwright
        2. Set PLAYWRIGHT_CLI_PATH environment variable
        3. Configure: Checkset.configure { |c| c.playwright_cli_path = "/path/to/playwright" }
      MSG
    end
  end
end
