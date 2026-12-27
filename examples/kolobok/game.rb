# frozen_string_literal: true

require "spin_top"
require_relative "art"
require_relative "title"
require_relative "world"

module Kolobok
  # The screens, and what the world looks and sounds like.
  class Game < SpinTop::Game
    CELL = 12
    TOP = 20
    WIDTH = Maze::COLUMNS * CELL
    HEIGHT = Maze::ROWS * CELL + TOP + 16

    GROUND = 0x1C130B
    EDGE = 0x4FA35C
    SCARED = 0x7FA8FF
    GOLD = 0xF2B544

    # How long the screens without control last, in steps.
    READY = 110
    CAUGHT = 100

    attr_reader :scene, :world

    # The scene is :title, :ready, :play, :caught, :won or :lost.
    def initialize
      @title = Title.new
      @world = World.new
      @best = 0
      show(:title)
    end

    def update(input)
      @time += 1
      case @scene
      when :title then start if start?(input)
      when :ready then show(:play) if @time > READY
      when :play then play(input)
      when :caught then after_caught if @time > CAUGHT
      else show(:title) if @time > 60 && start?(input)
      end
    end

    def draw(screen)
      return @title.draw(screen, @time, @best) if @scene == :title

      screen.clear(GROUND)
      draw_maze(screen)
      draw_walkers(screen)
      draw_score(screen)
      draw_message(screen)
    end

    private

    def show(scene)
      @scene = scene
      @time = 0
    end

    def start?(input) = input.pressed?(:start) || input.pressed?(:a)

    def start
      @world = World.new
      show(:ready)
      Art::TUNE.each_with_index { |sound, index| sound.play(delay: index * 130) }
    end

    def play(input)
      @world.step(way(input))
      case @world.event
      when :crumb then Art::CRUMBS[@world.maze.left % 2].play
      when :honey then Art::SWEET.play
      when :beat then Art::BEAT.play
      when :caught
        Art::CAUGHT.play
        Art::CRUNCH.play(delay: 700)
        show(:caught)
      end
      win if @world.won?
    end

    def way(input)
      return 0 if input.down?(:up)
      return 1 if input.down?(:left)
      return 2 if input.down?(:down)

      input.down?(:right) ? 3 : -1
    end

    def win
      Art::TUNE.each_with_index { |sound, index| sound.play(delay: index * 90) }
      finish(:won)
    end

    def after_caught
      return finish(:lost) if @world.lost?

      @world.gather
      show(:ready)
    end

    def finish(scene)
      @best = [@best, @world.score].max
      show(scene)
    end

    def draw_maze(screen)
      maze = @world.maze
      row = 0
      while row < Maze::ROWS
        column = 0
        while column < Maze::COLUMNS
          draw_cell(screen, maze, column, row)
          column += 1
        end
        row += 1
      end
      screen.rect(9 * CELL, 8 * CELL + TOP + 4, CELL, 3, 0xB98B56)
    end

    def draw_cell(screen, maze, column, row)
      x = column * CELL
      y = row * CELL + TOP
      if maze.tree?(column, row)
        screen.sprite(Art::TREE, x, y)
        screen.rect(x, y, CELL, 1, EDGE) if row > 0 && !maze.tree?(column, row - 1)
        screen.rect(x, y + CELL - 1, CELL, 1, EDGE) if row < Maze::ROWS - 1 && !maze.tree?(column, row + 1)
        screen.rect(x, y, 1, CELL, EDGE) if column > 0 && !maze.tree?(column - 1, row)
        screen.rect(x + CELL - 1, y, 1, CELL, EDGE) if column < Maze::COLUMNS - 1 && !maze.tree?(column + 1, row)
      elsif maze.food(column, row) == 1
        screen.rect(x + 5, y + 5, 2, 2, 0xF3D9A4)
      elsif maze.food(column, row) == 2 && @time % 40 < 28
        screen.sprite(Art::HONEY, x + 2, y + 2)
      end
    end

    def draw_walkers(screen)
      bun = @world.bun
      @world.animals.each { |animal| draw_animal(screen, animal) } unless @scene == :won
      # He rolls the way he goes, and spins when he is caught.
      turn = @scene == :caught ? @time / 5 : bun.rolled / 7
      turn = -turn if bun.way == 1 || bun.way == 0
      return if @scene == :lost || (@scene == :caught && @time > 60)

      across(screen, Art::ROLL[turn % 4], bun.x(CELL), bun.y(CELL) + TOP, SpinTop::Screen::WHITE)
    end

    def draw_animal(screen, animal)
      x = animal.x(CELL)
      y = animal.y(CELL) + TOP
      return across(screen, Art::EYES, x, y, SpinTop::Screen::WHITE) if animal.mood == :beaten

      ending = @world.honey < 120 && @world.honey % 20 < 10
      tint = animal.mood == :scared && !ending ? SCARED : SpinTop::Screen::WHITE
      hop = @scene == :play && @time / 8 % 2 == animal.kind % 2 ? 1 : 0
      across(screen, Art::ANIMALS[animal.kind], x, y - hop, tint)
    end

    # Someone on the way round is seen on both sides.
    def across(screen, sprite, x, y, tint)
      screen.sprite(sprite, x, y, tint: tint)
      screen.sprite(sprite, x + WIDTH, y, tint: tint) if x < 0
      screen.sprite(sprite, x - WIDTH, y, tint: tint) if x > WIDTH - CELL
    end

    def draw_score(screen)
      screen.text("SCORE #{@world.score}", 4, 6)
      best = "BEST #{[@best, @world.score].max}"
      screen.text(best, WIDTH - best.length * SpinTop::Font::WIDTH - 3, 6, GOLD)
      (@world.lives - 1).times { |life| screen.sprite(Art::ROLL[0], 4 + life * 15, HEIGHT - 14) }
    end

    def draw_message(screen)
      case @scene
      when :ready then message(screen, "READY!", "")
      when :won then message(screen, "YOU GOT AWAY!", "SCORE #{@world.score}")
      when :lost then message(screen, "EATEN!", "THE END OF THE TALE")
      end
    end

    def message(screen, line, small)
      tall = small.empty? ? 24 : 38
      y = 13 * CELL + TOP - 6
      screen.rect(20, y - 6, WIDTH - 40, tall, 0x000000)
      screen.centered(line, y, GOLD, scale: 2)
      screen.centered(small, y + 20) unless small.empty?
    end
  end
end
