# frozen_string_literal: true

module Checkset
  class StepResult
    attr_reader :name, :type, :status, :started_at, :finished_at,
                :screenshot_path, :error, :error_backtrace

    def initialize(name:, type:)
      @name = name
      @type = type # :verify, :step, :prep
      @status = :pending
      @started_at = nil
      @finished_at = nil
      @screenshot_path = nil
      @error = nil
      @error_backtrace = nil
    end

    def start!
      @status = :running
      @started_at = Time.now
    end

    def pass!(screenshot_path: nil)
      @status = :passed
      @finished_at = Time.now
      @screenshot_path = screenshot_path
    end

    def fail!(error:, screenshot_path: nil)
      @status = :failed
      @finished_at = Time.now
      @screenshot_path = screenshot_path
      if error.is_a?(Exception)
        @error = error.message
        @error_backtrace = error.backtrace&.first(10)
      else
        @error = error.to_s
      end
    end

    def skip!(reason: nil)
      @status = :skipped
      @finished_at = Time.now
      @error = reason
    end

    def duration
      return nil unless @started_at && @finished_at
      @finished_at - @started_at
    end

    def passed?
      @status == :passed
    end

    def failed?
      @status == :failed
    end

    def to_h
      {
        name: @name,
        type: @type,
        status: @status,
        duration: duration,
        screenshot_path: @screenshot_path,
        error: @error,
        error_backtrace: @error_backtrace
      }.compact
    end
  end
end
