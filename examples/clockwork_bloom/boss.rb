# frozen_string_literal: true

require_relative "bullet"
require_relative "trig"

module ClockworkBloom
  # The mechanical flower boss. Starts as a closed bud firing slow spirals.
  class Boss
    MAX_HEALTH = 1200
    SPIRAL_ARMS = 6
    SPIRAL_INTERVAL = 12
    SPIRAL_SPEED = 96

    attr_reader :pos_x, :pos_y, :health, :phase, :timer

    def initialize(width)
      @center_x = width / 2 * Trig::SCALE
      reset
    end

    def reset
      @pos_x = @center_x
      @pos_y = 76 * Trig::SCALE
      @health = MAX_HEALTH
      @phase = 1
      @timer = 0
      @spiral_angle = 0
    end

    def pixel_x = @pos_x / Trig::SCALE
    def pixel_y = @pos_y / Trig::SCALE

    def step(_player, bullets)
      @timer += 1
      fire_spiral(bullets) if @timer % SPIRAL_INTERVAL == 0
    end

    private

    def fire_spiral(bullets)
      arm = 0
      while arm < SPIRAL_ARMS
        angle = (@spiral_angle + arm * Trig::STEPS / SPIRAL_ARMS) & Trig::MASK
        vx = Trig.cos_at(angle) * SPIRAL_SPEED / Trig::UNIT
        vy = Trig.sin_at(angle) * SPIRAL_SPEED / Trig::UNIT
        bullets << Bullet.new(@pos_x, @pos_y, vx, vy, :spiral)
        arm += 1
      end
      @spiral_angle = (@spiral_angle + 9) & Trig::MASK
    end
  end
end
