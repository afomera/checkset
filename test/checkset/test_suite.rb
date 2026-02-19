# frozen_string_literal: true

require "test_helper"

class TestSuite < Minitest::Test
  def test_name_and_target_url
    suite = Checkset::Suite.new(name: "app", target_url: "https://app.example.com")
    assert_equal "app", suite.name
    assert_equal "https://app.example.com", suite.target_url
  end

  def test_name_coerced_to_string
    suite = Checkset::Suite.new(name: :admin, target_url: "https://admin.example.com")
    assert_equal "admin", suite.name
  end

  def test_target_url_preserved
    url = "https://staging.myapp.com:3000/path"
    suite = Checkset::Suite.new(name: "staging", target_url: url)
    assert_equal url, suite.target_url
  end
end
