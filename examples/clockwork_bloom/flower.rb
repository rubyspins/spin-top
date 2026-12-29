# frozen_string_literal: true

require_relative "trig"

module ClockworkBloom
  # Clockwork flower mechanical state: petal unfolding, aiming, dual rings and core pulse.
  class Flower
    PETAL_COUNT = 8
    OPEN_MAX = 32
    OPEN_STEP = 1

    attr_reader :open_level, :aim_angle, :outer_angle, :inner_angle, :core_charge, :telegraph

    def initialize = reset

    def reset
      @open_level = 0
      @aim_angle = 64
      @outer_angle = 0
      @inner_angle = 0
      @core_charge = 0
      @telegraph = 0
      @target_open = 0
    end

    def opening? = @open_level < @target_open

    def unfold_to(level) = @target_open = level

    def step(phase, timer, aim)
      advance_opening
      @aim_angle = aim if phase >= 2 && @telegraph <= 6
      @outer_angle = (@outer_angle + 2) & Trig::MASK if phase >= 3
      @inner_angle = (@inner_angle - 3) & Trig::MASK if phase >= 3
      @core_charge = phase == 4 ? timer % 26 : 0
      @telegraph = @telegraph > 0 ? @telegraph - 1 : 0
    end

    def start_telegraph(frames) = @telegraph = frames

    # Petal tip offset in subpixel units from boss center for petal index 0..7.
    def petal_offset(index)
      radius = (10 + @open_level / 2) * Trig::SCALE
      angle = (index * Trig::STEPS / PETAL_COUNT + @outer_angle / 2) & Trig::MASK
      [Trig.cos_at(angle) * radius / Trig::UNIT, Trig.sin_at(angle) * radius / Trig::UNIT]
    end

    private

    def advance_opening
      return if @open_level >= @target_open

      @open_level += OPEN_STEP
      @open_level = @target_open if @open_level > @target_open
    end
  end
end
