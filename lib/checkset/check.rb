# frozen_string_literal: true

require "fileutils"
require "uri"

module Checkset
  class Check
    attr_reader :page, :result, :credentials, :target_url

    # --- Class-level DSL ---

    def self.prep(*names)
      @preps ||= []
      @preps.concat(names)
    end

    def self.preps
      @preps || []
    end

    def self.description(text = nil)
      if text
        @description = text
      else
        @description
      end
    end

    def self.tags(*tag_list)
      if tag_list.any?
        @tags = tag_list
      else
        @tags || []
      end
    end

    # --- Instance ---

    def initialize(page:, result:, credentials:, target_url:, configuration: Checkset.configuration)
      @page = page
      @result = result
      @credentials = credentials
      @target_url = target_url
      @configuration = configuration
      @step_counter = 0
    end

    # Override in subclass
    def call
      raise NotImplementedError, "#{self.class}#call must be implemented"
    end

    private

    def verify(name, &block)
      step_result = StepResult.new(name: name, type: :verify)
      step_result.start!

      begin
        # Screenshot before assertion (captures current state)
        screenshot_path = take_screenshot(name, "verify")

        passed = block.call
        if passed
          step_result.pass!(screenshot_path: screenshot_path)
        else
          # Take full-page failure screenshot
          fail_screenshot = take_screenshot(name, "FAIL_verify", full_page: true)
          step_result.fail!(error: "Verification '#{name}' returned falsy", screenshot_path: fail_screenshot)
        end
      rescue => e
        fail_screenshot = take_screenshot(name, "FAIL_verify", full_page: true)
        step_result.fail!(error: e, screenshot_path: fail_screenshot)
      end

      @result.add_step_result(step_result)
      step_result
      # verify does NOT re-raise — continues collecting failures
    end

    def step(name, &block)
      step_result = StepResult.new(name: name, type: :step)
      step_result.start!

      begin
        block.call

        # Screenshot after action (captures result)
        screenshot_path = take_screenshot(name, "step")
        step_result.pass!(screenshot_path: screenshot_path)
      rescue => e
        fail_screenshot = take_screenshot(name, "FAIL_step", full_page: true)
        step_result.fail!(error: e, screenshot_path: fail_screenshot)
        @result.add_step_result(step_result)
        raise # step re-raises to halt execution
      end

      @result.add_step_result(step_result)
      step_result
    end

    def visit(path)
      url = URI.join(@target_url, path).to_s
      @page.goto(url)
    end

    def take_screenshot(name, type, full_page: false)
      @step_counter += 1
      check_name = sanitize_name(self.class.name || "anonymous")
      step_name = sanitize_name(name)
      timestamp = Time.now.strftime("%Y%m%d_%H%M%S_%L")
      filename = "#{@step_counter}_#{type}_#{step_name}_#{timestamp}.png"

      dir = File.join(@configuration.screenshots_dir, check_name)
      FileUtils.mkdir_p(dir)
      path = File.join(dir, filename)

      @page.screenshot(path: path, full_page: full_page)
      path
    rescue => e
      Checkset.logger.warn("Screenshot failed: #{e.message}")
      nil
    end

    def sanitize_name(name)
      name.to_s.gsub("::", "_").gsub(/[^a-zA-Z0-9_-]/, "_").downcase
    end
  end
end
