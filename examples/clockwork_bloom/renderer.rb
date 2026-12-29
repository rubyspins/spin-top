# frozen_string_literal: true

require_relative "art"
require_relative "boss"
require_relative "flower"
require_relative "trig"

module ClockworkBloom
  # Draws the Clockwork Bloom arena, animated flower, bullets, player hitbox and HUD.
  class Renderer
    BACKGROUND = 0x0E1120
    DIAL_RING = 0x1A2138
    DIAL_TICK = 0x283252
    HUD_COLOR = 0xECE3CE
    GOLD = 0xF5C85B
    CRIMSON = 0xE83B52
    CYAN = 0x5AD2FF
    SHOT_COLOR = 0x8CE8FF
    BAR_BG = 0x241E33
    BAR_FRAME = 0x8C6B32
    TICK_COLOR = 0x0E1120
    OVERLAY_BG = 0x090B14

    def initialize(width, height)
      @width = width
      @height = height
    end

    def draw(screen, world, scene, best)
      screen.clear(BACKGROUND)
      draw_backdrop(screen, world.frame)
      return draw_title(screen, best) if scene == :title

      draw_boss(screen, world.boss) unless world.boss.defeated?
      draw_shots(screen, world.shots)
      draw_player(screen, world.player)
      draw_bullets(screen, world.bullets)
      draw_hud(screen, world)
      draw_overlay(screen, world, scene) unless scene == :play
    end

    private

    def draw_backdrop(screen, frame)
      center_x = @width / 2
      center_y = 74
      step = 0
      while step < 12
        angle = (step * 21 + frame / 8) & Trig::MASK
        px = center_x + Trig.cos_at(angle) * 52 / Trig::UNIT
        py = center_y + Trig.sin_at(angle) * 52 / Trig::UNIT
        screen.rect(px, py, 2, 2, DIAL_TICK)
        step += 1
      end
      screen.rect(0, 26, @width, 1, DIAL_RING)
    end

    def draw_title(screen, best)
      screen.sprite(Art::BUD, @width / 2 - Art::BUD.width / 2, 64)
      screen.centered("CLOCKWORK", 112, GOLD, scale: 2)
      screen.centered("BLOOM", 134, CRIMSON, scale: 2)
      screen.centered("ARROWS MOVE  X FOCUS", 178, HUD_COLOR)
      screen.centered("AUTO FIRE  GRAZE FOR BONUS", 192, CYAN)
      screen.centered("PRESS START OR Z", 224, GOLD)
      screen.centered("BEST #{best}", 250, HUD_COLOR) if best > 0
    end

    def draw_boss(screen, boss)
      flower = boss.flower
      draw_rings(screen, boss, flower) if boss.phase >= 3
      draw_petals(screen, boss, flower) if boss.phase >= 2 || flower.open_level > 0
      draw_aim_nozzles(screen, boss, flower) if boss.phase == 2 && !flower.opening?
      draw_core(screen, boss, flower)
    end

    def draw_rings(screen, boss, flower)
      draw_cog_ring(screen, boss, flower.outer_angle, 28, Art::COG_OUTER)
      draw_cog_ring(screen, boss, flower.inner_angle, 19, Art::COG_INNER)
    end

    def draw_cog_ring(screen, boss, base_angle, radius, sprite)
      half_w = sprite.width / 2
      half_h = sprite.height / 2
      tooth = 0
      while tooth < 8
        angle = (base_angle + tooth * 32) & Trig::MASK
        px = boss.pixel_x + Trig.cos_at(angle) * radius / Trig::UNIT - half_w
        py = boss.pixel_y + Trig.sin_at(angle) * radius / Trig::UNIT - half_h
        screen.sprite(sprite, px, py)
        tooth += 1
      end
    end

    def draw_petals(screen, boss, flower)
      sprite = flower.telegraph > 0 ? Art::PETAL_CHARGED : Art::PETAL
      index = 0
      while index < Flower::PETAL_COUNT
        draw_petal(screen, boss, flower.petal_offset(index), sprite)
        index += 1
      end
    end

    def draw_petal(screen, boss, offset, sprite)
      off_x, off_y = offset
      screen.rect((boss.pos_x + off_x / 2) / Trig::SCALE - 1, (boss.pos_y + off_y / 2) / Trig::SCALE - 1, 2, 2, BAR_FRAME)
      px = (boss.pos_x + off_x) / Trig::SCALE - sprite.width / 2
      py = (boss.pos_y + off_y) / Trig::SCALE - sprite.height / 2
      screen.sprite(sprite, px, py)
    end

    def draw_aim_nozzles(screen, boss, flower)
      return unless flower.telegraph > 0

      cos_v = Trig.cos_at(flower.aim_angle)
      sin_v = Trig.sin_at(flower.aim_angle)
      [-14, 14].each do |side|
        origin_x = boss.pixel_x + side
        origin_y = boss.pixel_y + 6
        step = 1
        while step <= 3
          px = origin_x + cos_v * step * 8 / Trig::UNIT
          py = origin_y + sin_v * step * 8 / Trig::UNIT
          screen.rect(px, py, 2, 2, GOLD)
          step += 1
        end
      end
    end

    def draw_core(screen, boss, flower)
      sprite = core_sprite(boss, flower)
      screen.sprite(sprite, boss.pixel_x - sprite.width / 2, boss.pixel_y - sprite.height / 2)
    end

    def core_sprite(boss, flower)
      return Art::BUD if boss.phase == 1
      return Art::CALYX if boss.phase < 4

      flower.core_charge >= 18 ? Art::CORE_PULSE : Art::CORE_IDLE
    end

    def draw_shots(screen, shots)
      index = 0
      while index < shots.length
        shot = shots[index]
        screen.rect(shot.pixel_x - 1, shot.pixel_y - 3, 2, 6, SHOT_COLOR)
        index += 1
      end
    end

    def draw_player(screen, player)
      return unless player.alive?
      return if player.invuln > 0 && (player.invuln / 4).odd?

      px = player.pixel_x
      py = player.pixel_y
      draw_focus_ring(screen, px, py) if player.focused
      screen.sprite(Art::PLAYER, px - Art::PLAYER.width / 2, py - Art::PLAYER.height / 2)
      screen.sprite(Art::HITBOX, px - Art::HITBOX.width / 2, py - Art::HITBOX.height / 2)
    end

    def draw_focus_ring(screen, center_x, center_y)
      screen.rect(center_x - 10, center_y - 1, 2, 2, CYAN)
      screen.rect(center_x + 9, center_y - 1, 2, 2, CYAN)
      screen.rect(center_x - 1, center_y - 10, 2, 2, CYAN)
      screen.rect(center_x - 1, center_y + 9, 2, 2, CYAN)
    end

    def draw_bullets(screen, bullets)
      index = 0
      while index < bullets.length
        bullet = bullets[index]
        sprite = Art::BULLETS[bullet.kind] || Art::BULLET_SPIRAL
        screen.sprite(sprite, bullet.pixel_x - sprite.width / 2, bullet.pixel_y - sprite.height / 2)
        index += 1
      end
    end

    def draw_hud(screen, world)
      screen.rect(0, 0, @width, 26, BACKGROUND)
      screen.rect(0, 26, @width, 1, DIAL_RING)
      draw_health_bar(screen, world.boss)
      screen.text("SCORE #{world.score}", 6, 16, HUD_COLOR)
      screen.text("GRZ #{world.graze}", 98, 16, GOLD)
      screen.text("P#{world.boss.phase}", 158, 16, CYAN)
      draw_lives(screen, world.player.lives)
    end

    def draw_health_bar(screen, boss)
      bar_width = @width - 16
      fill = boss.health * bar_width / Boss::MAX_HEALTH
      screen.rect(7, 5, bar_width + 2, 8, BAR_FRAME)
      screen.rect(8, 6, bar_width, 6, BAR_BG)
      screen.rect(8, 6, fill, 6, phase_color(boss.phase)) if fill > 0
      [1, 2, 3].each { |quarter| screen.rect(8 + bar_width * quarter / 4, 6, 1, 6, TICK_COLOR) }
    end

    def phase_color(phase)
      case phase
      when 1 then GOLD
      when 2 then 0xFF7B47
      when 3 then CYAN
      else CRIMSON
      end
    end

    def draw_lives(screen, lives)
      index = 0
      while index < lives
        screen.rect(@width - 12 - index * 9, 17, 6, 5, CRIMSON)
        screen.rect(@width - 11 - index * 9, 18, 2, 2, HUD_COLOR)
        index += 1
      end
    end

    def draw_overlay(screen, world, scene)
      won = scene == :won
      screen.rect(18, 124, @width - 36, 62, OVERLAY_BG)
      screen.centered(won ? "BLOOM SILENCED" : "WILTED", 134, won ? GOLD : CRIMSON, scale: 2)
      screen.centered("SCORE #{world.score}  GRZ #{world.graze}", 158, HUD_COLOR)
      screen.centered("PRESS START TO RETRY", 172, CYAN)
    end
  end
end
