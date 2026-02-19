# frozen_string_literal: true

module Checks
  class BasecampHomepage < Checkset::Check
    description "Verifies basecamp.com homepage loads correctly"
    tags :basecamp, :homepage

    def call
      visit "/"

      verify "page has title" do
        page.title.downcase.include?("basecamp")
      end

      verify "has primary heading" do
        page.get_by_role("heading").first.visible?
      end

      verify "has sign up call to action" do
        page.get_by_role("link", name: /try|sign up|get started|free/i).first.visible?
      end
    end
  end
end
