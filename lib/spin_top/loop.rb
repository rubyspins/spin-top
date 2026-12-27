# frozen_string_literal: true

require_relative "input"
require_relative "screen"

module SpinTop
  # Plays a game frame by frame. It needs no window, so tests can play a game with it.
  class Loop
    attr_reader :screen

    def initialize(game, width, height)
      @game = game
      @input = Input.new
      @screen = Screen.new(width, height)
    end

    # Goes on by some steps with these buttons, and draws. A press counts for the first step only.
    def frame(steps, held, pressed)
      step = 0
      while step < steps
        @input.feed(held, step == 0 ? pressed : 0)
        @game.update(@input)
        step += 1
      end
      @screen.start
      @game.draw(@screen)
    end
  end
end
