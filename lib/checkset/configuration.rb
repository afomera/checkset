# frozen_string_literal: true

module Checkset
  class Configuration
    attr_accessor :target_url,
                  :playwright_cli_path,
                  :playwright_server_url,
                  :headless,
                  :screenshots_dir,
                  :traces_dir,
                  :results_dir,
                  :default_timeout,
                  :credentials_provider,
                  :checks_paths,
                  :preps_paths,
                  :browser_type,
                  :viewport_size,
                  :slow_mo,
                  :parallel,
                  :retries

    def initialize
      @target_url           = ENV["CHECKSET_TARGET_URL"]
      @playwright_cli_path  = ENV["PLAYWRIGHT_CLI_PATH"]
      @playwright_server_url = ENV["PLAYWRIGHT_SERVER_URL"]
      @headless             = true
      @screenshots_dir      = "tmp/checkset/screenshots"
      @traces_dir           = "tmp/checkset/traces"
      @results_dir          = "tmp/checkset/results"
      @default_timeout      = 10_000
      @credentials_provider = :env
      @checks_paths         = ["checks"]
      @preps_paths          = ["preps"]
      @browser_type         = :chromium
      @viewport_size        = { width: 1280, height: 720 }
      @slow_mo              = nil
      @parallel             = 1
      @retries              = 0
    end
  end
end
