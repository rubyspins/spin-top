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
    GOLD = 0xF5C85B
    CRIMSON = 0xE84855
    RESTART_DELAY = 20

    attr_reader :world, :scene

    def initialize
      @world = World.new
      @best = 0
      reset
    end

    def reset
      @world.reset
      @scene = :title
      @scene_time = 0
    end

    def start_fight
      @world.reset
      @scene = :play
      @scene_time = 0
    end

    def update(input)
      @scene_time += 1
      case @scene
      when :title then start_fight if start_pressed?(input)
      when :play then step_play(input)
      else start_fight if @scene_time > RESTART_DELAY && start_pressed?(input)
      end
    end

    def draw(screen)
      screen.clear(BACKGROUND)
      return draw_title(screen) if @scene == :title

      draw_boss(screen)
      draw_shots(screen)
      draw_player(screen)
      draw_bullets(screen)
      draw_hud(screen)
      draw_overlay(screen) unless @scene == :play
    end

    private

    def start_pressed?(input) = input.pressed?(:start) || input.pressed?(:a)

    def step_play(input)
      @world.step(input)
      finish(:won) if @world.won?
      finish(:lost) if @world.lost?
    end

    def finish(next_scene)
      @best = @world.score if @world.score > @best
      @scene = next_scene
      @scene_time = 0
    end

    def draw_title(screen)
      screen.centered("CLOCKWORK BLOOM", 88, GOLD, scale: 2)
      screen.centered("ARROWS MOVE  X FOCUS", 160, HUD_COLOR)
      screen.centered("PRESS START OR Z", 190, CRIMSON)
      screen.centered("BEST #{@best}", 230, HUD_COLOR) if @best > 0
    end

    def draw_boss(screen)
      boss = @world.boss
      return if boss.defeated?

      screen.sprite(Art::BUD, boss.pixel_x - Art::BUD.width / 2, boss.pixel_y - Art::BUD.height / 2)
    end

    def draw_shots(screen)
      shots = @world.shots
      index = 0
      while index < shots.length
        shot = shots[index]
        screen.rect(shot.pixel_x - 1, shot.pixel_y - 3, 2, 6, 0x8CE8FF)
        index += 1
      end
    end

    def draw_player(screen)
      player = @world.player
      return unless player.alive?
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
      draw_health_bar(screen)
      screen.text("SCORE #{@world.score}", 6, 16, HUD_COLOR)
      screen.text("GRZ #{@world.graze}", 104, 16, GOLD)
      screen.text("HP #{@world.player.lives}", WIDTH - 42, 16, HUD_COLOR)
    end

    def draw_health_bar(screen)
      bar_width = WIDTH - 16
      fill = @world.boss.health * bar_width / Boss::MAX_HEALTH
      screen.rect(8, 6, bar_width, 6, 0x2A2338)
      screen.rect(8, 6, fill, 6, CRIMSON) if fill > 0
    end

    def draw_overlay(screen)
      label = @scene == :won ? "BLOOM SILENCED" : "WILTED"
      screen.rect(20, 128, WIDTH - 40, 56, 0x090B14)
      screen.centered(label, 138, @scene == :won ? GOLD : CRIMSON, scale: 2)
      screen.centered("SCORE #{@world.score}  GRAZE #{@world.graze}", 164, HUD_COLOR)
    end
  end
end
