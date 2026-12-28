# frozen_string_literal: true

module Kolobok
  # The forest: where one can go, and what is left to eat. The sides mirror each other.
  class Maze
    # The left half and the middle column. # trees, . crumb, o honey, - door of the den, = inside it.
    HALF = [
      "##########",
      "#o.......#",
      "#.##.###.#",
      "#.........",
      "#.##.#.###",
      "#....#...#",
      "####.###.#",
      "####.#....",
      "####.#.##-",
      "    ...#==",
      "####.#.###",
      "####.#....",
      "####.#.###",
      "#........#",
      "#.##.###.#",
      "#o.#......",
      "##.#.#.###",
      "#....#...#",
      "#.######.#",
      "#.........",
      "##########"
    ].freeze
    COLUMNS = 19
    ROWS = 21

    # Directions: up, left, down, right.
    DX = [0, -1, 0, 1].freeze
    DY = [-1, 0, 1, 0].freeze
    FAR = 9999

    attr_reader :left

    def initialize
      @cells = HALF.map { |half| half + half[0, 9].to_s.reverse }.join
      @food = @cells.each_char.map do |cell|
        if cell == "."
          1
        else
          cell == "o" ? 2 : 0
        end
      end
      @left = @food.count { |food| food > 0 }
    end

    # The path through the forest goes round, from one side to the other.
    def wrap(column) = column % COLUMNS

    def cell(column, row) = row < 0 || row >= ROWS ? "#" : @cells[row * COLUMNS + wrap(column)].to_s

    def tree?(column, row) = cell(column, row) == "#"

    # Only animals on their way in or out use the den.
    def open?(column, row, den)
      cell = cell(column, row)
      cell != "#" && (den || (cell != "-" && cell != "="))
    end

    # 0 for nothing, 1 for a crumb, 2 for honey.
    def food(column, row) = @food[row * COLUMNS + wrap(column)]

    # Takes the food there, and answers what it was.
    def eat(column, row)
      index = row * COLUMNS + wrap(column)
      food = @food[index]
      return 0 if food == 0

      @food[index] = 0
      @left -= 1
      food
    end

    # How many steps each cell is from this one, by the paths open to those who can use the den, or not.
    def distances(column, row, den)
      steps = Array.new(COLUMNS * ROWS, FAR)
      steps[row * COLUMNS + column] = 0
      queue = [row * COLUMNS + column]
      index = 0
      while index < queue.length
        here = queue[index]
        index += 1
        4.times do |way|
          x = wrap(here % COLUMNS + DX[way])
          y = here / COLUMNS + DY[way]
          next if !open?(x, y, den) || steps[y * COLUMNS + x] != FAR

          steps[y * COLUMNS + x] = steps[here] + 1
          queue << y * COLUMNS + x
        end
      end
      steps
    end
  end
end
