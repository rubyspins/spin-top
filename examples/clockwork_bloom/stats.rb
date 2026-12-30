# frozen_string_literal: true

module ClockworkBloom
  # Score, graze, hit and milestone telemetry for a fight.
  class Stats
    SHOT_SCORE = 10
    GRAZE_SCORE = 50
    CLEAR_SCORE = 25

    attr_reader :frame, :score, :graze, :hits, :phase_frames, :victory_frame

    def initialize = reset

    def reset
      @frame = 0
      @score = 0
      @graze = 0
      @hits = 0
      @phase_frames = []
      @victory_frame = nil
    end

    def tick = @frame += 1
    def record_shot_hit = @score += SHOT_SCORE
    def record_hit = @hits += 1

    def record_graze
      @graze += 1
      @score += GRAZE_SCORE
    end

    def record_phases(phases) = phases.each { |phase| @phase_frames << [phase, @frame] }

    def record_victory(cleared_bullets)
      return if @victory_frame

      @victory_frame = @frame
      @score += cleared_bullets * CLEAR_SCORE
    end
  end
end
