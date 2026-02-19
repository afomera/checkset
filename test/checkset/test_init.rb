# frozen_string_literal: true

require "test_helper"
require "tmpdir"

class TestInit < Minitest::Test
  def test_creates_files
    Dir.mktmpdir do |dir|
      Checkset::Init.run(base_dir: dir)

      yml_path = File.join(dir, "checkset.yml")
      check_path = File.join(dir, "checks", "homepage_loads.rb")

      assert File.exist?(yml_path), "checkset.yml should be created"
      assert File.exist?(check_path), "checks/homepage_loads.rb should be created"

      assert_includes File.read(yml_path), "base_domain"
      assert_includes File.read(check_path), "HomepageLoads"
    end
  end

  def test_does_not_overwrite_existing_files
    Dir.mktmpdir do |dir|
      yml_path = File.join(dir, "checkset.yml")
      File.write(yml_path, "original content")

      output = capture_io { Checkset::Init.run(base_dir: dir) }.first

      assert_equal "original content", File.read(yml_path)
      assert_includes output, "exists"
      assert_includes output, "create"
    end
  end

  def test_cli_dispatches_init
    Dir.mktmpdir do |dir|
      Dir.chdir(dir) do
        output = capture_io { Checkset::CLI.new(["init"]).run }.first

        assert File.exist?(File.join(dir, "checkset.yml"))
        assert File.exist?(File.join(dir, "checks", "homepage_loads.rb"))
        assert_includes output, "create"
      end
    end
  end
end
