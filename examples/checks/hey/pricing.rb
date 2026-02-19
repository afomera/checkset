# frozen_string_literal: true

module Checks
  class HeyPricing < Checkset::Check
    description "Verifies hey.com pricing page loads with plan details"
    tags :hey, :pricing

    def call
      visit "/"

      step "navigate to pricing" do
        page.get_by_role("link", name: /pricing/i).first.click
      end

      verify "pricing page loaded" do
        page.url.include?("pricing") || page.title.downcase.include?("pricing")
      end

      verify "shows a price" do
        page.locator("text=/\\$\\d+/").first.visible?
      end
    end
  end
end
