# frozen_string_literal: true

require "fileutils"

module Checkset
  class Runner
    def initialize(configuration: Checkset.configuration, filter: nil, tag: nil, target_url: nil, suite_name: nil, browser_manager: nil, preloaded: false)
      @configuration = configuration
      @filter = filter
      @tag = tag
      @target_url = target_url || @configuration.target_url
      @suite_name = suite_name
      @browser_manager = browser_manager || BrowserManager.new(configuration: configuration)
      @owns_browser = browser_manager.nil?
      @preloaded = preloaded
      @credentials = Credentials.new(provider: configuration.credentials_provider)
    end

    # Preload all check and prep files without running anything.
    # Call this before spawning concurrent suite runners.
    def self.preload(configuration: Checkset.configuration)
      configuration.checks_paths.each do |path|
        Dir.glob(File.join(path, "**", "*.rb")).sort.each { |f| require File.expand_path(f) }
      end
      configuration.preps_paths.each do |path|
        Dir.glob(File.join(path, "**", "*.rb")).sort.each { |f| require File.expand_path(f) }
      end
    end

    def run
      if @preloaded
        compute_check_files
      else
        load_check_files
        load_prep_files
      end
      check_classes = discover_checks

      if check_classes.empty?
        Checkset.logger.warn("No checks found in #{@configuration.checks_paths.inspect}")
        return []
      end

      @browser_manager.start! if @owns_browser

      results = if @configuration.parallel > 1
                  run_parallel(check_classes, pool_size: @configuration.parallel)
                else
                  check_classes.map { |klass| run_check(klass) }
                end

      results
    ensure
      @browser_manager.stop! if @owns_browser
    end

    private

    def compute_check_files
      @check_files = []

      @configuration.checks_paths.each do |path|
        if @suite_name
          @check_files.concat(Dir.glob(File.join(path, "*.rb")).sort)
          @check_files.concat(Dir.glob(File.join(path, @suite_name, "**", "*.rb")).sort)
        else
          @check_files.concat(Dir.glob(File.join(path, "**", "*.rb")).sort)
        end
      end

      @check_files.map! { |f| File.expand_path(f) }
    end

    def load_check_files
      compute_check_files
      @check_files.each { |f| require f }
    end

    def load_prep_files
      @configuration.preps_paths.each do |path|
        Dir.glob(File.join(path, "**", "*.rb")).sort.each { |f| require File.expand_path(f) }
      end
    end

    def discover_checks
      classes = ObjectSpace.each_object(Class).select { |klass| klass < Checkset::Check }

      if @check_files
        classes.select! do |klass|
          source = klass.instance_method(:call).source_location&.first
          source && @check_files.include?(source)
        end
      end

      if @filter
        classes.select! { |klass| klass.name&.include?(@filter) }
      end

      if @tag
        classes.select! { |klass| klass.tags.include?(@tag) }
      end

      # Sort top-level checks first, then suite-specific checks, alphabetically within each group
      top_level_files = @suite_name ? @configuration.checks_paths.flat_map { |p| Dir.glob(File.join(p, "*.rb")).map { |f| File.expand_path(f) } } : []

      classes.sort_by do |klass|
        source = klass.instance_method(:call).source_location&.first
        top_level = top_level_files.include?(source) ? 0 : 1
        [top_level, klass.name || ""]
      end
    end

    def run_check(klass)
      max_attempts = @configuration.retries + 1

      max_attempts.times do |attempt|
        result = attempt_check(klass)

        # Return immediately on pass, skip, or last attempt
        if result.passed? || result.status == :skipped || attempt == max_attempts - 1
          return result
        end

        Checkset.logger.info("Retrying #{klass.name} (attempt #{attempt + 2}/#{max_attempts})")
      end
    end

    def attempt_check(klass)
      result = Result.new(check_name: klass.name || klass.to_s)
      result.start!

      @browser_manager.with_context do |page, context|
        # Run preps
        prep_ok = run_preps(klass, page, result)
        unless prep_ok
          result.skip!(reason: "Prep failed")
          save_trace(context, result)
          next
        end

        # Run the check
        check = klass.new(
          page: page,
          result: result,
          credentials: @credentials,
          target_url: @target_url,
          configuration: @configuration
        )

        begin
          check.call

          if result.step_results.any?(&:failed?)
            result.fail!
            save_trace(context, result)
          else
            result.pass!
            discard_trace(context)
          end
        rescue => e
          # Emergency screenshot
          emergency_screenshot(page, klass)
          result.fail!(error: e)
          save_trace(context, result)
        end
      end

      result
    end

    def run_preps(klass, page, result)
      klass.preps.each do |prep_name|
        step_result = StepResult.new(name: prep_name.to_s, type: :prep)
        step_result.start!

        begin
          prep_class = Prep.resolve(prep_name)
          prep = prep_class.new(credentials: @credentials, target_url: @target_url)

          if prep.satisfied?(page)
            step_result.pass!
          else
            prep.satisfy(page)
            step_result.pass!
          end
        rescue => e
          step_result.fail!(error: e)
          result.add_prep_result(step_result)
          return false
        end

        result.add_prep_result(step_result)
      end

      true
    end

    def run_parallel(classes, pool_size:)
      results = []
      mutex = Mutex.new
      queue = Queue.new
      classes.each { |klass| queue << klass }

      workers = pool_size.times.map do
        Thread.new do
          while (klass = begin; queue.pop(true); rescue ThreadError; nil; end)
            r = run_check(klass)
            mutex.synchronize { results << r }
          end
        end
      end

      workers.each(&:join)
      results
    end

    def save_trace(context, result)
      check_name = result.check_name.to_s.gsub("::", "_").downcase
      timestamp = Time.now.strftime("%Y%m%d_%H%M%S")
      dir = @configuration.traces_dir
      FileUtils.mkdir_p(dir)
      path = File.join(dir, "#{check_name}_#{timestamp}.zip")
      context.tracing.stop(path: path)
      result.trace_path = path
    rescue => e
      Checkset.logger.warn("Failed to save trace: #{e.message}")
    end

    def discard_trace(context)
      context.tracing.stop
    rescue => e
      Checkset.logger.warn("Failed to discard trace: #{e.message}")
    end

    def emergency_screenshot(page, klass)
      check_name = (klass.name || "anonymous").gsub("::", "_").downcase
      dir = File.join(@configuration.screenshots_dir, check_name)
      FileUtils.mkdir_p(dir)
      timestamp = Time.now.strftime("%Y%m%d_%H%M%S_%L")
      page.screenshot(path: File.join(dir, "EMERGENCY_#{timestamp}.png"), fullPage: true)
    rescue => e
      Checkset.logger.warn("Emergency screenshot failed: #{e.message}")
    end
  end
end
