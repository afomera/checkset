# frozen_string_literal: true

require_relative "lib/checkset/version"

Gem::Specification.new do |spec|
  spec.name = "checkset"
  spec.version = Checkset::VERSION
  spec.authors = ["Andrea Fomera"]
  spec.email = ["afomera@hey.com"]

  spec.summary = "Browser-based verification suite built on Playwright"
  spec.description = "A standalone Ruby gem for running browser-based verification checks against any URL. " \
                     "Built on Playwright with automatic screenshots, structured JSON results, and a prep system " \
                     "for state management."
  spec.homepage = "https://github.com/afomera/checkset"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.1"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["changelog_uri"] = "#{spec.homepage}/blob/main/CHANGELOG.md"

  spec.files = Dir.chdir(__dir__) do
    `git ls-files -z`.split("\x0").reject do |f|
      (File.expand_path(f) == __FILE__) ||
        f.start_with?(*%w[bin/ test/ spec/ features/ .git .github appveyor Gemfile])
    end
  end
  spec.bindir = "exe"
  spec.executables = ["checkset"]
  spec.require_paths = ["lib"]

  spec.add_dependency "playwright-ruby-client", "~> 1.50"
end
