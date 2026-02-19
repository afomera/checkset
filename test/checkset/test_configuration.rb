# frozen_string_literal: true

require "test_helper"

class TestConfiguration < Minitest::Test
  def setup
    Checkset.reset!
  end

  def test_default_values
    config = Checkset::Configuration.new
    assert_equal true, config.headless
    assert_equal "tmp/checkset/screenshots", config.screenshots_dir
    assert_equal "tmp/checkset/traces", config.traces_dir
    assert_equal "tmp/checkset/results", config.results_dir
    assert_equal 10_000, config.default_timeout
    assert_equal :env, config.credentials_provider
    assert_equal ["checks"], config.checks_paths
    assert_equal ["preps"], config.preps_paths
    assert_equal :chromium, config.browser_type
    assert_equal({ width: 1280, height: 720 }, config.viewport_size)
    assert_nil config.slow_mo
    assert_equal 1, config.parallel
    assert_equal 0, config.retries
  end

  def test_configure_block
    Checkset.configure do |c|
      c.target_url = "https://example.com"
      c.headless = false
      c.browser_type = :firefox
      c.parallel = 4
    end

    assert_equal "https://example.com", Checkset.configuration.target_url
    assert_equal false, Checkset.configuration.headless
    assert_equal :firefox, Checkset.configuration.browser_type
    assert_equal 4, Checkset.configuration.parallel
  end

  def test_env_defaults
    ENV["CHECKSET_TARGET_URL"] = "https://from-env.com"
    config = Checkset::Configuration.new
    assert_equal "https://from-env.com", config.target_url
  ensure
    ENV.delete("CHECKSET_TARGET_URL")
  end
end
