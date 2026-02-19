# frozen_string_literal: true

module Checkset
  class Suite
    attr_reader :name, :target_url

    def initialize(name:, target_url:)
      @name = name.to_s
      @target_url = target_url
    end
  end
end
