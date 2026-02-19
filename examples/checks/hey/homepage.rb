# frozen_string_literal: true

module Checks
  class HeyHomepage < Checkset::Check
    description "Verifies hey.com homepage loads and key elements are present"
    tags :hey, :homepage

    def call
      visit "/"

      verify "page has title" do
        page.title.downcase.include?("hey")
      end

      verify "has main heading" do
        page.get_by_role("heading", name: /hey/i).first.visible?
      end

      verify "has sign up or login link" do
        page.get_by_role("link", name: /sign up|sign in|log in/i).first.visible?
      end
    end
  end
end
