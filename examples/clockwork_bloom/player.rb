# frozen_string_literal: true

require_relative "trig"

module ClockworkBloom
  # Player craft with fast and focused movement, hitbox and graze radii.
  class Player
    FAST_SPEED = 144     # 2.25 px/frame
    FOCUS_SPEED = 72     # 1.125 px/frame
    DIAG_NUM = 181       # round(256 / sqrt(2))
    HIT_RADIUS = 160     # 2.5 px core hitbox
    GRAZE_RADIUS = 832   # 13 px graze ring
    MARGIN = 8 * Trig::SCALE
    START_LIVES = 3
    INVULN_FRAMES = 90

    attr_reader :pos_x, :pos_y, :lives, :invuln, :focused

    def initialize(width, height)
      @width = width
      @height = height
      reset
    end

    def reset
      @pos_x = @width / 2 * Trig::SCALE
      @pos_y = (@height - 44) * Trig::SCALE
      @lives = START_LIVES
      @invuln = 0
      @focused = false
    end

    def pixel_x = @pos_x / Trig::SCALE
    def pixel_y = @pos_y / Trig::SCALE
    def vulnerable? = @invuln == 0 && @lives > 0

    def step(input)
      @invuln -= 1 if @invuln > 0
      @focused = input.down?(:b)
      dx = axis(input, :left, :right)
      dy = axis(input, :up, :down)
      move(dx, dy)
    end

    def take_hit
      return false unless vulnerable?

      @lives -= 1
      @invuln = INVULN_FRAMES
      true
    end

    private

    def axis(input, neg, pos)
      value = 0
      value -= 1 if input.down?(neg)
      value += 1 if input.down?(pos)
      value
    end

    def move(dir_x, dir_y)
      return if dir_x == 0 && dir_y == 0

      speed = @focused ? FOCUS_SPEED : FAST_SPEED
      speed = speed * DIAG_NUM / Trig::UNIT if dir_x != 0 && dir_y != 0
      @pos_x = clamp(@pos_x + dir_x * speed, MARGIN, @width * Trig::SCALE - MARGIN)
      @pos_y = clamp(@pos_y + dir_y * speed, MARGIN + 24 * Trig::SCALE, @height * Trig::SCALE - MARGIN)
    end

    def clamp(value, low, high)
      return low if value < low
      return high if value > high

      value
    end
  end
end
