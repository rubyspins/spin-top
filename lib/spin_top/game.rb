# frozen_string_literal: true

module SpinTop
  # What a game inherits from.
  class Game
    # One step of the game, 60 times a second however fast the screen is.
    def update(input); end

    # The whole picture, once for each frame shown.
    def draw(screen); end
  end
end
