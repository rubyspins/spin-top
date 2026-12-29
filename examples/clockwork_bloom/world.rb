# frozen_string_literal: true

require_relative "boss"
require_relative "player"
require_relative "stats"

module ClockworkBloom
  # Pure simulation state of the boss fight, independent of drawing.
  class World
    WIDTH = 240
    HEIGHT = 320
    BULLET_MARGIN = 12
    BULLET_HIT_RADIUS = 192   # 3 px
    BULLET_GRAZE_RADIUS = 256 # 4 px

    attr_reader :player, :boss, :bullets, :shots, :stats

    def initialize
      @player = Player.new(WIDTH, HEIGHT)
      @boss = Boss.new(WIDTH)
      @bullets = []
      @shots = []
      @stats = Stats.new
      reset
    end

    def reset
      @player.reset
      @boss.reset
      @bullets.clear
      @shots.clear
      @stats.reset
    end

    def frame = @stats.frame
    def score = @stats.score
    def graze = @stats.graze
    def hits = @stats.hits
    def phase_frames = @stats.phase_frames
    def victory_frame = @stats.victory_frame
    def won? = @boss.defeated?
    def lost? = !@player.alive?

    def step(input)
      return if won? || lost?

      @stats.tick
      @player.step(input, @shots)
      step_shots
      return finish_victory if won?

      @boss.step(@player, @bullets)
      step_bullets
    end

    private

    def finish_victory
      cleared = @bullets.length
      @bullets.clear
      @stats.record_victory(cleared)
    end

    def step_shots
      hit_limit = Boss::HIT_RADIUS
      write = 0
      read = 0
      while read < @shots.length
        shot = @shots[read]
        shot.step
        if shot.inside? && !hit_boss?(shot, hit_limit)
          @shots[write] = shot
          write += 1
        end
        read += 1
      end
      @shots.pop while @shots.length > write
    end

    def hit_boss?(shot, limit)
      return false if @boss.defeated?
      return false unless Trig.within?(shot.pos_x - @boss.pos_x, shot.pos_y - @boss.pos_y, limit)

      @stats.record_shot_hit
      entered = @boss.take_damage(PlayerShot::DAMAGE)
      @stats.record_phases(entered) unless entered.empty?
      true
    end

    def step_bullets
      hit_limit = Player::HIT_RADIUS + BULLET_HIT_RADIUS
      graze_limit = Player::GRAZE_RADIUS + BULLET_GRAZE_RADIUS
      write = 0
      read = 0
      while read < @bullets.length
        bullet = @bullets[read]
        bullet.step
        if bullet.inside?(WIDTH, HEIGHT, BULLET_MARGIN) && !check_player(bullet, hit_limit, graze_limit)
          @bullets[write] = bullet
          write += 1
        end
        read += 1
      end
      @bullets.pop while @bullets.length > write
    end

    def check_player(bullet, hit_limit, graze_limit)
      diff_x = bullet.pos_x - @player.pos_x
      diff_y = bullet.pos_y - @player.pos_y
      if Trig.within?(diff_x, diff_y, hit_limit) && @player.take_hit
        @stats.record_hit
        return true
      end
      check_graze(bullet, diff_x, diff_y, graze_limit)
      false
    end

    def check_graze(bullet, diff_x, diff_y, limit)
      return if bullet.grazed? || !@player.alive?
      return unless Trig.within?(diff_x, diff_y, limit)

      bullet.mark_grazed
      @stats.record_graze
    end
  end
end
