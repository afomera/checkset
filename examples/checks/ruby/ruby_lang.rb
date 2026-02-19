# frozen_string_literal: true

module Checks
  class RubyLang < Checkset::Check
    description "Verifies ruby-lang.org loads and has key content"
    tags :ruby, :community

    def call
      visit "/"

      verify "page title mentions Ruby" do
        page.title.include?("Ruby")
      end

      verify "shows Ruby version info" do
        page.locator("text=/Ruby \\d+\\.\\d+/").first.visible?
      end

      step "navigate to downloads" do
        page.get_by_role("link", name: /download/i).first.click
      end

      verify "downloads page loaded" do
        page.url.include?("download")
      end
    end
  end
end
