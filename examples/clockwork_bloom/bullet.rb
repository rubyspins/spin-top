# frozen_string_literal: true

require_relative "trig"

module ClockworkBloom
  # An enemy projectile moving in integer subpixel units.
  class Bullet
    def self.angled(pos_x, pos_y, angle, speed, kind)
      vx = Trig.cos_at(angle) * speed / Trig::UNIT
      vy = Trig.sin_at(angle) * speed / Trig::UNIT
      new(pos_x, pos_y, vx, vy, kind)
    end

    attr_reader :pos_x, :pos_y, :vel_x, :vel_y, :kind

    def initialize(pos_x, pos_y, vel_x, vel_y, kind)
      @pos_x = pos_x
      @pos_y = pos_y
      @vel_x = vel_x
      @vel_y = vel_y
      @kind = kind
      @grazed = false
    end

    def step
      @pos_x += @vel_x
      @pos_y += @vel_y
    end

    def pixel_x = @pos_x / Trig::SCALE
    def pixel_y = @pos_y / Trig::SCALE
    def grazed? = @grazed
    def mark_grazed = @grazed = true

    def inside?(width, height, margin)
      min_x = -margin * Trig::SCALE
      max_x = (width + margin) * Trig::SCALE
      min_y = -margin * Trig::SCALE
      max_y = (height + margin) * Trig::SCALE
      @pos_x >= min_x && @pos_x <= max_x && @pos_y >= min_y && @pos_y <= max_y
    end
  end

  # An upward projectile fired automatically by the player.
  class PlayerShot
    SPEED = -384 # -6 px/frame
    DAMAGE = 2

    attr_reader :pos_x, :pos_y

    def initialize(pos_x, pos_y)
      @pos_x = pos_x
      @pos_y = pos_y
    end

    def step = @pos_y += SPEED
    def pixel_x = @pos_x / Trig::SCALE
    def pixel_y = @pos_y / Trig::SCALE
    def inside? = @pos_y >= -8 * Trig::SCALE
  end
end
