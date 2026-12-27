# frozen_string_literal: true

require "spin_top"
require_relative "art"

module Kolobok
  # The first screen: Kolobok rolls through a forest in 3D, with the words over it.
  class Title
    TREES = 14
    SKY = 0x8FD0F0

    def draw(screen, time, best)
      screen.clear(SKY)
      draw_forest(screen, time / 60.0)
      draw_words(screen, time, best)
    end

    private

    def draw_forest(screen, seconds)
      screen.camera(0, 1.9, 7.5, 0, 1.55, 0)
      screen.mesh(Art::GROUND, 0, 0, 0)
      screen.mesh(Art::PATH, 0, 0, 0)
      TREES.times do |tree|
        x = (tree * 2.3 - seconds * 1.6) % (TREES * 2.3) - TREES * 1.15
        screen.mesh(Art::FIR, x, 0, -3.0 - tree * 5 % 7, scale: 1.0 + tree % 3 * 0.25)
      end
      hop = Math.sin(seconds * 6).abs * 0.12
      screen.mesh(Art::BALL, 0, 1.0 + hop, 0, turn_y: Math.sin(seconds) * 0.35, turn_z: -seconds * 1.6)
    end

    def draw_words(screen, time, best)
      width = screen.width
      screen.centered("KOLOBOK", 25, 0x5A2E0C, scale: 4)
      screen.centered("KOLOBOK", 22, 0xFFE9A8, scale: 4)
      screen.rect(0, 226, width, 62, 0x1C130B)
      4.times do |kind|
        x = 24 + kind * 50
        screen.sprite(Art::ANIMALS[kind], x + 6, 232)
        screen.text(Art::NAMES[kind], x, 247, 0xC9B48C)
      end
      screen.centered("PRESS ENTER, A OR TAP", 262) if time % 60 < 42
      screen.centered("BEST #{best}", 274, 0xF2B544) if best > 0
    end
  end
end
