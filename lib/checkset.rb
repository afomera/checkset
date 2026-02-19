# frozen_string_literal: true

require "logger"

require_relative "checkset/version"
require_relative "checkset/configuration"
require_relative "checkset/credentials"
require_relative "checkset/step_result"
require_relative "checkset/result"
require_relative "checkset/browser_manager"
require_relative "checkset/prep"
require_relative "checkset/check"
require_relative "checkset/suite"
require_relative "checkset/config_file"
require_relative "checkset/runner"
require_relative "checkset/reporter/cli"
require_relative "checkset/reporter/json"
require_relative "checkset/init"
require_relative "checkset/cli"

# Auto-define namespaces for user checks and preps
module Checks; end
module Preps; end

module Checkset
  class Error < StandardError; end

  class << self
    def configuration
      @configuration ||= Configuration.new
    end

    def configure
      yield(configuration)
    end

    def logger
      @logger ||= Logger.new($stdout, level: Logger::INFO)
    end

    def logger=(logger)
      @logger = logger
    end

    def reset!
      @configuration = Configuration.new
      @logger = nil
    end
  end
end
