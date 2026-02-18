# frozen_string_literal: true

module Checkset
  class Prep
    attr_reader :credentials, :target_url

    def initialize(credentials:, target_url:)
      @credentials = credentials
      @target_url = target_url
    end

    # Override in subclass — perform the prep action.
    # Receives the same Playwright page the check will use,
    # so browser state (cookies, localStorage) persists.
    def satisfy(page)
      raise NotImplementedError, "#{self.class}#satisfy must be implemented"
    end

    # Override in subclass — optional optimization.
    # Return true to skip satisfy (e.g., already signed in).
    def satisfied?(page)
      false
    end

    # Resolve a prep name to its class.
    # :sign_in_as_admin → Preps::SignInAsAdmin
    def self.resolve(name)
      return name if name.is_a?(Class) && name < Checkset::Prep

      const_name = name.to_s.split("_").map(&:capitalize).join
      if defined?(Preps) && Preps.const_defined?(const_name)
        Preps.const_get(const_name)
      else
        raise NameError, "Could not resolve prep :#{name} — expected class Preps::#{const_name}"
      end
    end
  end
end
