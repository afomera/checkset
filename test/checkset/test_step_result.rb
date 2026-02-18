# frozen_string_literal: true

require "test_helper"

class TestStepResult < Minitest::Test
  def test_initial_state
    sr = Checkset::StepResult.new(name: "page loads", type: :verify)
    assert_equal "page loads", sr.name
    assert_equal :verify, sr.type
    assert_equal :pending, sr.status
    assert_nil sr.duration
    refute sr.passed?
    refute sr.failed?
  end

  def test_pass_flow
    sr = Checkset::StepResult.new(name: "click button", type: :step)
    sr.start!
    assert_equal :running, sr.status
    assert_instance_of Time, sr.started_at

    sr.pass!(screenshot_path: "/tmp/screenshot.png")
    assert sr.passed?
    refute sr.failed?
    assert_equal "/tmp/screenshot.png", sr.screenshot_path
    assert sr.duration >= 0
  end

  def test_fail_with_string
    sr = Checkset::StepResult.new(name: "check title", type: :verify)
    sr.start!
    sr.fail!(error: "Expected 'Home' but got 'Login'")
    assert sr.failed?
    assert_equal "Expected 'Home' but got 'Login'", sr.error
    assert_nil sr.error_backtrace
  end

  def test_fail_with_exception
    sr = Checkset::StepResult.new(name: "check title", type: :verify)
    sr.start!
    begin
      raise StandardError, "element not found"
    rescue => e
      sr.fail!(error: e)
    end
    assert sr.failed?
    assert_equal "element not found", sr.error
    assert_instance_of Array, sr.error_backtrace
  end

  def test_skip
    sr = Checkset::StepResult.new(name: "optional check", type: :verify)
    sr.start!
    sr.skip!(reason: "not applicable")
    assert_equal :skipped, sr.status
    assert_equal "not applicable", sr.error
  end

  def test_to_h
    sr = Checkset::StepResult.new(name: "test", type: :step)
    sr.start!
    sr.pass!(screenshot_path: "/tmp/s.png")
    h = sr.to_h
    assert_equal "test", h[:name]
    assert_equal :step, h[:type]
    assert_equal :passed, h[:status]
    assert_equal "/tmp/s.png", h[:screenshot_path]
    assert h.key?(:duration)
  end
end
