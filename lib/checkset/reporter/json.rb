# frozen_string_literal: true

require "json"
require "fileutils"

module Checkset
  module Reporter
    class JSON
      def initialize(configuration: Checkset.configuration)
        @configuration = configuration
      end

      def write(results, target_url: @configuration.target_url, suite_name: nil)
        dir = @configuration.results_dir
        FileUtils.mkdir_p(dir)

        timestamp = Time.now.strftime("%Y%m%d_%H%M%S")
        prefix = suite_name ? "results_#{suite_name}" : "results"
        path = File.join(dir, "#{prefix}_#{timestamp}.json")

        total_duration = results.sum { |r| r.duration || 0 }

        data = {
          run_at: Time.now.iso8601,
          target_url: target_url,
          duration: total_duration.round(2),
          summary: {
            total: results.size,
            passed: results.count(&:passed?),
            failed: results.count(&:failed?),
            skipped: results.count { |r| r.status == :skipped }
          },
          checks: results.map(&:to_h)
        }

        File.write(path, ::JSON.pretty_generate(data))
        path
      end
    end
  end
end
