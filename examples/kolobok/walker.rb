# frozen_string_literal: true

require_relative "maze"

module Kolobok
  # Anyone who walks the maze: from the middle of one cell to the middle of the next.
  class Walker
    # A cell in parts, so that slow and fast walkers both move in whole numbers.
    PARTS = 240

    attr_reader :column, :row, :way

    def initialize(maze, column, row, way)
      @maze = maze
      @column = column
      @row = row
      @way = way
      @done = 0
    end

    # The place in pixels, for cells of this size.
    def x(size) = @column * size + Maze::DX[@way] * @done * size / PARTS
    def y(size) = @row * size + Maze::DY[@way] * @done * size / PARTS

    # The cell it is in, or mostly in.
    def near_column = @maze.wrap(@done * 2 > PARTS ? @column + Maze::DX[@way] : @column)
    def near_row = @done * 2 > PARTS ? @row + Maze::DY[@way] : @row

    def meets?(other)
      width = Maze::COLUMNS * PARTS
      across = (x(PARTS) - other.x(PARTS)).abs
      across = width - across if across * 2 > width
      across + (y(PARTS) - other.y(PARTS)).abs < PARTS * 2 / 3
    end

    private

    # Goes on by some parts. In the middle of a cell, choose answers the way to go on, or -1 to stay.
    def walk(parts)
      while parts > 0
        if @done == 0
          way = choose
          return if way < 0

          @way = way
        end
        step = [parts, PARTS - @done].min
        @done += step
        parts -= step
        arrive if @done == PARTS
      end
    end

    def arrive
      @column = @maze.wrap(@column + Maze::DX[@way])
      @row += Maze::DY[@way]
      @done = 0
    end

    def turn_back
      return if @done == 0

      @column = @maze.wrap(@column + Maze::DX[@way])
      @row += Maze::DY[@way]
      @way = (@way + 2) % 4
      @done = PARTS - @done
    end

    def open?(way, den)
      @maze.open?(@column + Maze::DX[way], @row + Maze::DY[way], den)
    end
  end
end
