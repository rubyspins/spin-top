# frozen_string_literal: true

require_relative "boss"
require_relative "player"

module ClockworkBloom
  # Pure simulation state of the boss fight, independent of drawing.
  class World
    WIDTH = 240
    HEIGHT = 320
    BULLET_MARGIN = 12
    BULLET_HIT_RADIUS = 192 # 3 px

    attr_reader :player, :boss, :bullets, :frame, :hits, :score

    def initialize
      @player = Player.new(WIDTH, HEIGHT)
      @boss = Boss.new(WIDTH)
      @bullets = []
      reset
    end

    def reset
      @player.reset
      @boss.reset
      @bullets.clear
      @frame = 0
      @hits = 0
      @score = 0
    end

    def step(input)
      @frame += 1
      @player.step(input)
      @boss.step(@player, @bullets)
      step_bullets
    end

    private

    def step_bullets
      hit_limit = Player::HIT_RADIUS + BULLET_HIT_RADIUS
      write = 0
      read = 0
      while read < @bullets.length
        bullet = @bullets[read]
        bullet.step
        if bullet.inside?(WIDTH, HEIGHT, BULLET_MARGIN) && !check_hit(bullet, hit_limit)
          @bullets[write] = bullet
          write += 1
        end
        read += 1
      end
      @bullets.pop while @bullets.length > write
    end

    def check_hit(bullet, limit)
      dx = bullet.pos_x - @player.pos_x
      dy = bullet.pos_y - @player.pos_y
      return false unless Trig.within?(dx, dy, limit)

      if @player.take_hit
        @hits += 1
        return true
      end
      false
    end
  end
end
