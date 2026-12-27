# frozen_string_literal: true

require_relative "walker"

module Kolobok
  # Kolobok himself. He takes the way asked for as soon as it opens, and rolls on until a tree stops him.
  class Bun < Walker
    SPEED = 24

    attr_reader :rolled

    def initialize(maze)
      super(maze, 9, 15, 1)
      @wanted = 1
      @rolled = 0
    end

    # way is a direction, or -1 when no button is down.
    def step(way)
      @wanted = way if way >= 0
      turn_back if @wanted == (@way + 2) % 4
      column = @column
      row = @row
      done = @done
      walk(SPEED)
      @rolled += 1 unless column == @column && row == @row && done == @done
    end

    private

    def choose
      return @wanted if open?(@wanted, false)

      open?(@way, false) ? @way : -1
    end
  end
end
