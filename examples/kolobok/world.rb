# frozen_string_literal: true

require_relative "animal"
require_relative "bun"

module Kolobok
  # The rules of the game, step by step. It draws nothing, so tests can play it.
  class World
    LIVES = 3
    HONEY_STEPS = 420
    # They rest first, then hunt: this many steps of each, in turn.
    REST = 420
    HUNT = 1200

    attr_reader :maze, :bun, :animals, :score, :lives, :honey, :event

    # animals is how many of them there are: hare, wolf, bear and fox.
    def initialize(animals: 4)
      @maze = Maze.new
      @home = @maze.distances(9, 9, true)
      @count = animals
      @score = 0
      @lives = LIVES
      @event = :none
      gather
    end

    # Everyone back to the start, after a life is lost.
    def gather
      @bun = Bun.new(@maze)
      @animals = Array.new(@count) { |kind| Animal.new(@maze, kind, @home) }
      @honey = 0
      @beaten = 0
      @clock = 0
    end

    def won? = @maze.left == 0
    def lost? = @lives == 0
    def resting? = @clock % (REST + HUNT) < REST

    # One step. way is a direction or -1. What happened is then in event:
    # :none, :crumb, :honey, :beat or :caught.
    def step(way)
      @event = :none
      @clock += 1
      @bun.step(way)
      eat
      cool
      wolf = @animals.length > Animal::WOLF ? @animals[Animal::WOLF] : nil
      @animals.each do |animal|
        animal.step(@bun, wolf || animal, resting?)
        meet(animal)
      end
    end

    private

    def eat
      case @maze.eat(@bun.near_column, @bun.near_row)
      when 1
        @score += 10
        @event = :crumb
      when 2
        @score += 50
        @event = :honey
        @honey = HONEY_STEPS
        @beaten = 0
        @animals.each { |animal| animal.scare }
      end
    end

    def cool
      return if @honey == 0

      @honey -= 1
      @animals.each { |animal| animal.calm } if @honey == 0
    end

    def meet(animal)
      return if @event == :caught || !animal.meets?(@bun)

      if animal.mood == :scared
        animal.beat
        @beaten += 1
        @score += 100 * (1 << @beaten)
        @event = :beat
      elsif animal.mood == :hunting
        @lives -= 1
        @event = :caught
      end
    end
  end
end
