# frozen_string_literal: true

module Checks
  class HomepageLoads < Checkset::Check
    description "Verifies the target homepage loads without errors"

    def call
      visit "/"

      verify "page returns a response" do
        page.title.is_a?(String)
      end

      verify "page has visible content" do
        page.locator("body").text_content.strip.length > 0
      end

      verify "no error status in title" do
        !page.title.match?(/404|500|502|503|error/i)
      end
    end
  end
end
