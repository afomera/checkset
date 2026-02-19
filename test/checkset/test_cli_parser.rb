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

  def test_suite_flag
    cli = Checkset::CLI.new(["--suite", "app", "--target", "https://example.com"])
    assert_equal "app", cli.instance_variable_get(:@suite_name)
  end

  def test_config_flag
    cli = Checkset::CLI.new(["--config", "custom.yml", "--target", "https://example.com"])
    assert_equal "custom.yml", cli.instance_variable_get(:@config_path)
  end

  def test_domain_flag
    cli = Checkset::CLI.new(["--domain", "staging.com", "--target", "https://example.com"])
    assert_equal "staging.com", cli.instance_variable_get(:@domain)
  end

  def test_clean_flag
    cli = Checkset::CLI.new(["--clean"])
    assert_equal true, cli.instance_variable_get(:@clean)
  end

  def test_tag_flag
    cli = Checkset::CLI.new(["--tag", "homepage", "--target", "https://example.com"])
    assert_equal :homepage, cli.instance_variable_get(:@tag)
  end

  def test_retries_flag
    Checkset::CLI.new(["--retries", "3", "--target", "https://example.com"])
    assert_equal 3, Checkset.configuration.retries
  end

  def test_checks_dir_flag
    Checkset::CLI.new(["--checks-dir", "custom/checks", "--target", "https://example.com"])
    assert_equal ["custom/checks"], Checkset.configuration.checks_paths
  end

  def test_preps_dir_flag
    Checkset::CLI.new(["--preps-dir", "custom/preps", "--target", "https://example.com"])
    assert_equal ["custom/preps"], Checkset.configuration.preps_paths
  end
end
