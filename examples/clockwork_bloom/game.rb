# frozen_string_literal: true

require "spin_top"
require_relative "art"
require_relative "world"

module ClockworkBloom
  # Playable SpinTop game driving ClockworkBloom::World.
  class Game < SpinTop::Game
    WIDTH = World::WIDTH
    HEIGHT = World::HEIGHT
    BACKGROUND = 0x101320
    HUD_COLOR = 0xE8DFC8

    attr_reader :world

    def initialize = @world = World.new
    def reset = @world.reset
    def update(input) = @world.step(input)

    def draw(screen)
      screen.clear(BACKGROUND)
      draw_boss(screen)
      draw_player(screen)
      draw_bullets(screen)
      draw_hud(screen)
    end

    private

    def draw_boss(screen)
      boss = @world.boss
      screen.sprite(Art::BUD, boss.pixel_x - Art::BUD.width / 2, boss.pixel_y - Art::BUD.height / 2)
    end

    def draw_player(screen)
      player = @world.player
      return if player.invuln > 0 && (player.invuln / 4).odd?

      screen.sprite(Art::PLAYER, player.pixel_x - Art::PLAYER.width / 2, player.pixel_y - Art::PLAYER.height / 2)
      screen.sprite(Art::HITBOX, player.pixel_x - Art::HITBOX.width / 2, player.pixel_y - Art::HITBOX.height / 2)
    end

    def draw_bullets(screen)
      bullets = @world.bullets
      index = 0
      while index < bullets.length
        bullet = bullets[index]
        screen.sprite(Art::BULLET_SPIRAL, bullet.pixel_x - 2, bullet.pixel_y - 2)
        index += 1
      end
    end

    def draw_hud(screen)
      screen.text("SCORE #{@world.score}", 6, 4, HUD_COLOR)
      screen.text("LIVES #{@world.player.lives}", WIDTH - 54, 4, HUD_COLOR)
    end
  end
end
