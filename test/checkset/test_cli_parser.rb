# frozen_string_literal: true

require "test_helper"

class TestCliParser < Minitest::Test
  def setup
    Checkset.reset!
  end

  def test_target_flag
    Checkset::CLI.new(["--target", "https://example.com"])
    assert_equal "https://example.com", Checkset.configuration.target_url
  end

  def test_headed_flag
    Checkset::CLI.new(["--headed", "--target", "https://example.com"])
    assert_equal false, Checkset.configuration.headless
  end

  def test_browser_flag
    Checkset::CLI.new(["--browser", "firefox", "--target", "https://example.com"])
    assert_equal :firefox, Checkset.configuration.browser_type
  end

  def test_parallel_flag
    Checkset::CLI.new(["--parallel", "4", "--target", "https://example.com"])
    assert_equal 4, Checkset.configuration.parallel
  end

  def test_timeout_flag
    Checkset::CLI.new(["--timeout", "30000", "--target", "https://example.com"])
    assert_equal 30_000, Checkset.configuration.default_timeout
  end

  def test_slow_mo_flag
    Checkset::CLI.new(["--slow-mo", "500", "--target", "https://example.com"])
    assert_equal 500, Checkset.configuration.slow_mo
  end

  def test_version_flag
    assert_output("checkset #{Checkset::VERSION}\n") do
      assert_raises(SystemExit) { Checkset::CLI.new(["--version"]) }
    end
  end
end
