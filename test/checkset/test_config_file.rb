# frozen_string_literal: true

require "test_helper"
require "tempfile"

class TestConfigFile < Minitest::Test
  def setup
    Checkset.reset!
  end

  def teardown
    @tmpfiles&.each { |f| f.close; f.unlink }
  end

  def test_load_parses_suites
    yml = write_yml(<<~YAML)
      suites:
        app:
          target: https://app.example.com
        admin:
          target: https://admin.example.com
    YAML

    cf = Checkset::ConfigFile.load(yml)
    assert_equal 2, cf.suites.size
    assert_equal "app", cf.suites[0].name
    assert_equal "https://app.example.com", cf.suites[0].target_url
    assert_equal "admin", cf.suites[1].name
    assert_equal "https://admin.example.com", cf.suites[1].target_url
  end

  def test_checks_dir
    yml = write_yml(<<~YAML)
      checks_dir: custom/checks
      suites:
        app:
          target: https://app.example.com
    YAML

    cf = Checkset::ConfigFile.load(yml)
    assert_equal "custom/checks", cf.checks_dir
  end

  def test_domain_interpolation
    yml = write_yml(<<~YAML)
      base_domain: example.com
      suites:
        app:
          target: https://app.%{domain}
    YAML

    cf = Checkset::ConfigFile.load(yml)
    assert_equal "https://app.example.com", cf.suites[0].target_url
  end

  def test_env_var_interpolation
    ENV["TEST_CHECKSET_HOST"] = "staging.example.com"
    yml = write_yml(<<~YAML)
      suites:
        app:
          target: https://${TEST_CHECKSET_HOST}
    YAML

    cf = Checkset::ConfigFile.load(yml)
    assert_equal "https://staging.example.com", cf.suites[0].target_url
  ensure
    ENV.delete("TEST_CHECKSET_HOST")
  end

  def test_domain_override_via_param
    yml = write_yml(<<~YAML)
      base_domain: production.com
      suites:
        app:
          target: https://app.%{domain}
    YAML

    cf = Checkset::ConfigFile.load(yml, domain: "staging.com")
    assert_equal "https://app.staging.com", cf.suites[0].target_url
  end

  def test_missing_domain_raises
    yml = write_yml(<<~YAML)
      suites:
        app:
          target: https://app.%{domain}
    YAML

    assert_raises(RuntimeError) { Checkset::ConfigFile.load(yml) }
  end

  def test_find_suite
    yml = write_yml(<<~YAML)
      suites:
        app:
          target: https://app.example.com
        admin:
          target: https://admin.example.com
    YAML

    cf = Checkset::ConfigFile.load(yml)
    suite = cf.find_suite("admin")
    assert_equal "admin", suite.name
    assert_equal "https://admin.example.com", suite.target_url
  end

  def test_find_suite_returns_nil_for_unknown
    yml = write_yml(<<~YAML)
      suites:
        app:
          target: https://app.example.com
    YAML

    cf = Checkset::ConfigFile.load(yml)
    assert_nil cf.find_suite("nonexistent")
  end

  def test_load_returns_nil_for_missing_file
    assert_nil Checkset::ConfigFile.load("nonexistent_#{Time.now.to_i}.yml")
  end

  private

  def write_yml(content)
    @tmpfiles ||= []
    f = Tempfile.new(["checkset", ".yml"])
    f.write(content)
    f.flush
    @tmpfiles << f
    f.path
  end
end
