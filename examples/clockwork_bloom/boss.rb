# frozen_string_literal: true

require_relative "bullet"
require_relative "flower"
require_relative "trig"

module ClockworkBloom
  # The Clockwork Bloom boss across four unfolding geometric attack phases.
  class Boss
    MAX_HEALTH = 1440
    PHASE_TWO_HP = 1080   # 75%
    PHASE_THREE_HP = 720  # 50%
    PHASE_FOUR_HP = 360   # 25%
    HIT_RADIUS = 1152     # 18 px

    SPIRAL_ARMS = 6
    SPIRAL_SPEED = 92
    AIMED_SPEED = 128
    RING_ARMS = 8
    OUTER_SPEED = 104
    INNER_SPEED = 96
    CORE_ARMS = 12
    CORE_SPEED = 112

    attr_reader :pos_x, :pos_y, :health, :phase, :timer, :flower

    def initialize(width)
      @center_x = width / 2 * Trig::SCALE
      @flower = Flower.new
      reset
    end

    def reset
      @pos_x = @center_x
      @pos_y = 74 * Trig::SCALE
      @health = MAX_HEALTH
      @phase = 1
      @timer = 0
      @spiral_angle = 0
      @flower.reset
    end

    def pixel_x = @pos_x / Trig::SCALE
    def pixel_y = @pos_y / Trig::SCALE
    def defeated? = @health <= 0

    # Applies damage and returns newly entered phases (each threshold triggers at most once).
    def take_damage(amount)
      return [] if defeated?

      @health -= amount
      @health = 0 if @health < 0
      entered = []
      advance_phase(2, PHASE_TWO_HP, 14, entered)
      advance_phase(3, PHASE_THREE_HP, 24, entered)
      advance_phase(4, PHASE_FOUR_HP, Flower::OPEN_MAX, entered)
      entered
    end

    def step(player, bullets)
      return if defeated?

      @timer += 1
      update_position
      aim = Trig.angle_to(player.pos_x - @pos_x, player.pos_y - @pos_y)
      @flower.step(@phase, @timer, aim)
      return if @flower.opening?

      fire_phase(bullets)
    end

    private

    def advance_phase(next_phase, threshold, open_target, entered)
      return unless @phase < next_phase && @health <= threshold

      @phase = next_phase
      @timer = 0
      @flower.unfold_to(open_target)
      entered << next_phase
    end

    def update_position
      return if @phase == 1

      sway = Trig.sin_at(@timer * 2) * 20 * Trig::SCALE / Trig::UNIT
      @pos_x = @center_x + sway
    end

    def fire_phase(bullets)
      case @phase
      when 1 then fire_bud_spiral(bullets)
      when 2 then fire_aimed_petals(bullets)
      when 3 then fire_counter_rings(bullets)
      else fire_exposed_core(bullets)
      end
    end

    def fire_bud_spiral(bullets)
      return unless @timer % 10 == 0

      emit_ring(bullets, SPIRAL_ARMS, @spiral_angle, SPIRAL_SPEED, :spiral)
      @spiral_angle = (@spiral_angle + 7) & Trig::MASK
    end

    def fire_aimed_petals(bullets)
      cycle = @timer % 32
      @flower.start_telegraph(12) if cycle == 20
      emit_aimed_fan(bullets) if cycle == 0
      return unless @timer % 24 == 0

      emit_ring(bullets, 5, @spiral_angle, 78, :spiral)
      @spiral_angle = (@spiral_angle + 11) & Trig::MASK
    end

    def emit_aimed_fan(bullets)
      base = @flower.aim_angle
      [-12, 0, 12].each do |offset|
        angle = (base + offset) & Trig::MASK
        bullets << Bullet.angled(@pos_x - 14 * Trig::SCALE, @pos_y + 6 * Trig::SCALE, angle, AIMED_SPEED, :aimed)
        bullets << Bullet.angled(@pos_x + 14 * Trig::SCALE, @pos_y + 6 * Trig::SCALE, angle, AIMED_SPEED, :aimed)
      end
    end

    def fire_counter_rings(bullets)
      cycle = @timer % 16
      emit_ring(bullets, RING_ARMS, @flower.outer_angle, OUTER_SPEED, :wave_cw) if cycle == 0
      emit_ring(bullets, RING_ARMS, @flower.inner_angle, INNER_SPEED, :wave_ccw) if cycle == 8
    end

    def fire_exposed_core(bullets)
      if @timer % 24 == 0
        pulse_offset = (@timer / 24).odd? ? 11 : 0
        emit_ring(bullets, CORE_ARMS, pulse_offset, CORE_SPEED, :core)
      end
      return unless @timer % 14 == 0

      emit_ring(bullets, 4, @flower.outer_angle, 86, :wave_cw)
      emit_ring(bullets, 4, @flower.inner_angle, 86, :wave_ccw)
    end

    def emit_ring(bullets, arms, start_angle, speed, kind)
      arm = 0
      while arm < arms
        angle = (start_angle + arm * Trig::STEPS / arms) & Trig::MASK
        bullets << Bullet.angled(@pos_x, @pos_y, angle, speed, kind)
        arm += 1
      end
    end
  end
end
