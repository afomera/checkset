# frozen_string_literal: true

module Checkset
  module Reporter
    class CLI
      COLORS = {
        green:  "\e[32m",
        red:    "\e[31m",
        yellow: "\e[33m",
        bold:   "\e[1m",
        dim:    "\e[2m",
        reset:  "\e[0m"
      }.freeze

      def initialize(target_url:, suite_name: nil, io: $stdout)
        @target_url = target_url
        @suite_name = suite_name
        @io = io
        @color = io.respond_to?(:tty?) && io.tty?
        @mutex = Mutex.new
      end

      def print_header
        puts
        if @suite_name
          puts "#{bold}Checkset#{reset} — #{bold}#{@suite_name}#{reset} → #{@target_url}"
        else
          puts "#{bold}Checkset#{reset} — #{@target_url}"
        end
        puts line
        puts
      end

      def report_result(result)
        @mutex.synchronize do
          status = format_status(result.status)
          name = result.check_name.to_s.split("::").last || result.check_name
          duration = result.duration ? format("%.1fs", result.duration) : "?"
          dots = "." * [2, 50 - name.length].max

          puts "  #{status}  #{name} #{dim}#{dots}#{reset} #{duration}"

          if result.failed?
            result.step_results.select(&:failed?).each do |sr|
              puts "        #{red}✗#{reset} #{sr.type} #{dim}\"#{sr.name}\"#{reset} — #{sr.error}"
            end

            result.step_results.select(&:failed?).each do |sr|
              if sr.screenshot_path
                puts "        #{dim}screenshot: #{sr.screenshot_path}#{reset}"
              end
            end

            if result.trace_path
              puts "        #{dim}trace: #{result.trace_path}#{reset}"
            end

            if result.error && result.step_results.none?(&:failed?)
              puts "        #{red}✗#{reset} #{result.error}"
            end
          end

          if result.status == :skipped
            puts "        #{yellow}⊘#{reset} #{result.error || "skipped"}"
          end
        end
      end

      def print_summary(results)
        puts
        puts line

        passed = results.count(&:passed?)
        failed = results.count(&:failed?)
        skipped = results.count { |r| r.status == :skipped }
        total_duration = results.sum { |r| r.duration || 0 }

        parts = []
        parts << "#{green}#{passed} passed#{reset}" if passed > 0
        parts << "#{red}#{failed} failed#{reset}" if failed > 0
        parts << "#{yellow}#{skipped} skipped#{reset}" if skipped > 0

        puts "#{parts.join(", ")} #{dim}(#{format("%.1fs", total_duration)})#{reset}"
      end

      def print_results_path(path)
        puts "#{dim}Results: #{path}#{reset}"
        puts
      end

      private

      def puts(text = "")
        @io.puts(text)
      end

      def line
        "━" * 50
      end

      def format_status(status)
        case status
        when :passed  then "#{green}#{bold} PASS #{reset}"
        when :failed  then "#{red}#{bold} FAIL #{reset}"
        when :skipped then "#{yellow}#{bold} SKIP #{reset}"
        else               "  ??  "
        end
      end

      def bold   = @color ? COLORS[:bold]   : ""
      def dim    = @color ? COLORS[:dim]    : ""
      def green  = @color ? COLORS[:green]  : ""
      def red    = @color ? COLORS[:red]    : ""
      def yellow = @color ? COLORS[:yellow] : ""
      def reset  = @color ? COLORS[:reset]  : ""
    end
  end
end
