# frozen_string_literal: true

module Checks
  class ExampleDotCom < Checkset::Check
    description "Verifies example.com loads correctly"

    def call
      visit "/"

      verify "page has title" do
        page.title.include?("Example")
      end

      verify "page has heading" do
        page.get_by_role("heading", name: "Example Domain").visible?
      end
    end
  end
end
