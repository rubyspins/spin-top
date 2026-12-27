# frozen_string_literal: true

require_relative "walker"

module Kolobok
  # One of those who would eat Kolobok. Each has a way of its own to choose where to go:
  # the wolf runs at him, the hare ahead of him, the bear cuts him off from the wolf's other side,
  # and the fox comes near and then slips away.
  class Animal < Walker
    HARE = 0
    WOLF = 1
    BEAR = 2
    FOX = 3

    # Where each starts and waits, for how many steps, and the corner it goes back to.
    STARTS = [[8, 9, 120], [9, 7, 0], [9, 9, 420], [10, 9, 720]].freeze
    CORNERS = [[1, 1], [17, 1], [1, 19], [17, 19]].freeze
    DOOR_ROW = 7

    attr_reader :kind, :mood

    # The mood is :waiting in the den, :leaving it, :hunting, :scared by the honey, or :beaten and going home.
    def initialize(maze, kind, home)
      start = STARTS[kind]
      super(maze, start[0], start[1], 0)
      @kind = kind
      @home = home
      @wait = start[2]
      @mood = @wait == 0 ? :hunting : :waiting
      @target_column = 0
      @target_row = 0
      @luck = 1 + kind * 7919
    end

    def scare
      return unless @mood == :hunting

      @mood = :scared
      turn_back
    end

    def calm
      @mood = :hunting if @mood == :scared
    end

    def beat
      @mood = :beaten
    end

    def step(bun, wolf, resting)
      if @mood == :waiting
        @wait -= 1
        @mood = :leaving if @wait <= 0
        return
      end

      aim(bun, wolf, resting)
      walk(speed)
    end

    private

    def speed
      case @mood
      when :scared then 13
      when :beaten then 48
      else 22
      end
    end

    def aim(bun, wolf, resting)
      if resting
        go_to_corner
      else
        case @kind
        when HARE then target(bun.column + Maze::DX[bun.way] * 4, bun.row + Maze::DY[bun.way] * 4)
        when WOLF then target(bun.column, bun.row)
        when BEAR then target(bun.column * 2 - wolf.column, bun.row * 2 - wolf.row)
        else far?(bun) ? target(bun.column, bun.row) : go_to_corner
        end
      end
    end

    def target(column, row)
      @target_column = column
      @target_row = row
    end

    def go_to_corner = target(CORNERS[@kind][0], CORNERS[@kind][1])

    def far?(bun)
      x = bun.column - @column
      y = bun.row - @row
      x * x + y * y > 36
    end

    def choose
      if @mood == :beaten
        return way_home if @home[@row * Maze::COLUMNS + @column] > 0

        @mood = :leaving
      end
      if @mood == :leaving
        return way_out if @row > DOOR_ROW

        @mood = :hunting
      end
      @mood == :scared ? any_way : way_to_target
    end

    def way_home
      here = @home[@row * Maze::COLUMNS + @column]
      4.times do |way|
        row = @row + Maze::DY[way]
        column = @maze.wrap(@column + Maze::DX[way])
        return way if row.between?(0, Maze::ROWS - 1) && @home[row * Maze::COLUMNS + column] < here
      end
      -1
    end

    def way_out
      return 0 if @column == 9

      @column < 9 ? 3 : 1
    end

    # They do not turn back, unless there is nowhere else to go.
    def way_to_target
      best = -1
      nearest = 0
      4.times do |way|
        next if way == (@way + 2) % 4 || !open?(way, false)

        x = @column + Maze::DX[way] - @target_column
        y = @row + Maze::DY[way] - @target_row
        distance = x * x + y * y
        next unless best < 0 || distance < nearest

        best = way
        nearest = distance
      end
      best < 0 ? (@way + 2) % 4 : best
    end

    def any_way
      @luck = (@luck * 75 + 74) % 65_537 # small enough for the 32-bit integers of the web
      4.times do |turn|
        way = (@luck + turn) % 4
        return way if way != (@way + 2) % 4 && open?(way, false)
      end
      (@way + 2) % 4
    end
  end
end
