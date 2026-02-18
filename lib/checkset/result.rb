# frozen_string_literal: true

module Checkset
  class Result
    attr_reader :check_name, :status, :started_at, :finished_at,
                :step_results, :prep_results, :trace_path,
                :error, :error_backtrace

    def initialize(check_name:)
      @check_name = check_name
      @status = :pending
      @started_at = nil
      @finished_at = nil
      @step_results = []
      @prep_results = []
      @trace_path = nil
      @error = nil
      @error_backtrace = nil
    end

    def start!
      @status = :running
      @started_at = Time.now
    end

    def pass!
      @status = :passed
      @finished_at = Time.now
    end

    def fail!(error: nil)
      @status = :failed
      @finished_at = Time.now
      if error.is_a?(Exception)
        @error = error.message
        @error_backtrace = error.backtrace&.first(10)
      elsif error
        @error = error.to_s
      end
    end

    def skip!(reason: nil)
      @status = :skipped
      @finished_at = Time.now
      @error = reason
    end

    def add_step_result(step_result)
      @step_results << step_result
    end

    def add_prep_result(prep_result)
      @prep_results << prep_result
    end

    def trace_path=(path)
      @trace_path = path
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
        check: @check_name,
        status: @status,
        duration: duration,
        preps: @prep_results.map(&:to_h),
        steps: @step_results.map(&:to_h),
        trace_path: @trace_path,
        error: @error,
        error_backtrace: @error_backtrace
      }.compact
    end
  end
end
