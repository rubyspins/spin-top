# frozen_string_literal: true

module SpinTop
  # Stands in for the window where there is none: on CRuby, and in a plain Spinel build.
  module Host
    def self.run(_loop, _title)
      raise "This program has no window: build it with the spin-top command"
    end
  end
end
