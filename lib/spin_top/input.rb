# frozen_string_literal: true

module SpinTop
  # The buttons of a keyboard, a gamepad and swipes, as one set of names.
  class Input
    UP = 1
    DOWN = 2
    LEFT = 4
    RIGHT = 8
    A = 16
    B = 32
    START = 64

    def self.mask(button)
      case button
      when :up then UP
      when :down then DOWN
      when :left then LEFT
      when :right then RIGHT
      when :a then A
      when :b then B
      when :start then START
      else raise ArgumentError, "No such button: #{button}"
      end
    end

    def initialize
      @held = 0
      @pressed = 0
    end

    # Sets both as sums of the constants above.
    def feed(held, pressed)
      @held = held
      @pressed = pressed
    end

    # Is the button held?
    def down?(button) = (@held | @pressed) & Input.mask(button) != 0

    # Did the button go down in this step?
    def pressed?(button) = @pressed & Input.mask(button) != 0
  end
end
