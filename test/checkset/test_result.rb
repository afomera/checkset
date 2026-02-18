# frozen_string_literal: true

require "test_helper"

class TestResult < Minitest::Test
  def test_initial_state
    r = Checkset::Result.new(check_name: "Checks::UserCanSignIn")
    assert_equal "Checks::UserCanSignIn", r.check_name
    assert_equal :pending, r.status
    assert_equal [], r.step_results
    assert_equal [], r.prep_results
    assert_nil r.trace_path
  end

  def test_pass_flow
    r = Checkset::Result.new(check_name: "MyCheck")
    r.start!
    assert_equal :running, r.status

    r.pass!
    assert r.passed?
    refute r.failed?
    assert r.duration >= 0
  end

  def test_fail_with_error
    r = Checkset::Result.new(check_name: "MyCheck")
    r.start!
    r.fail!(error: "something broke")
    assert r.failed?
    assert_equal "something broke", r.error
  end

  def test_fail_with_exception
    r = Checkset::Result.new(check_name: "MyCheck")
    r.start!
    begin
      raise RuntimeError, "crash"
    rescue => e
      r.fail!(error: e)
    end
    assert r.failed?
    assert_equal "crash", r.error
    assert_instance_of Array, r.error_backtrace
  end

  def test_skip
    r = Checkset::Result.new(check_name: "MyCheck")
    r.start!
    r.skip!(reason: "prep failed")
    assert_equal :skipped, r.status
    assert_equal "prep failed", r.error
  end

  def test_add_step_and_prep_results
    r = Checkset::Result.new(check_name: "MyCheck")
    sr = Checkset::StepResult.new(name: "click", type: :step)
    pr = Checkset::StepResult.new(name: "sign_in", type: :prep)

    r.add_step_result(sr)
    r.add_prep_result(pr)

    assert_equal 1, r.step_results.size
    assert_equal 1, r.prep_results.size
  end

  def test_to_h
    r = Checkset::Result.new(check_name: "Checks::Test")
    r.start!
    r.pass!

    h = r.to_h
    assert_equal "Checks::Test", h[:check]
    assert_equal :passed, h[:status]
    assert h.key?(:duration)
    assert_equal [], h[:steps]
    assert_equal [], h[:preps]
  end
end
