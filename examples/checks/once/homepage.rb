# frozen_string_literal: true

module Checks
  class OnceHomepage < Checkset::Check
    description "Verifies once.com homepage loads correctly"
    tags :once, :homepage

    def call
      visit "/"

      verify "page has title" do
        page.title.length > 0
      end

      verify "has visible text content" do
        page.locator("body").text_content.length > 50
      end

      verify "shows product offerings" do
        page.get_by_role("link").count > 3
      end
    end
  end
end
