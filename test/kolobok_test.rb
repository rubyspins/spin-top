# frozen_string_literal: true

require "spin_top"
require_relative "../examples/kolobok/game"

# The maze
maze = Kolobok::Maze.new
mirrored = true
dead_ends = 0
reached = maze.distances(9, 15, false)
missed = 0
Kolobok::Maze::ROWS.times do |row|
  Kolobok::Maze::COLUMNS.times do |column|
    mirrored = false if maze.cell(column, row) != maze.cell(18 - column, row)
    next unless maze.open?(column, row, false)

    ways = 0
    4.times { |way| ways += 1 if maze.open?(column + Kolobok::Maze::DX[way], row + Kolobok::Maze::DY[way], false) }
    dead_ends += 1 if ways < 2
    missed += 1 if reached[row * Kolobok::Maze::COLUMNS + column] == Kolobok::Maze::FAR
  end
end
puts "maze: food=#{maze.left} mirrored=#{mirrored} dead_ends=#{dead_ends} missed=#{missed}"
puts "tunnel=#{maze.open?(-1, 9, false)} den=#{maze.open?(9, 8, false)} for_animals=#{maze.open?(9, 8, true)}"
puts "honey=#{maze.eat(1, 1)} again=#{maze.eat(1, 1)} left=#{maze.left}"

# Goes to the nearest food, by the shortest path.
def way_to_food(world)
  maze = world.maze
  steps = maze.distances(world.bun.near_column, world.bun.near_row, false)
  best = Kolobok::Maze::FAR
  goal = 0
  steps.each_with_index do |step, index|
    next if step >= best || maze.food(index % 19, index / 19) == 0

    best = step
    goal = index
  end
  return -1 if best == Kolobok::Maze::FAR || best == 0

  back = maze.distances(goal % 19, goal / 19, false)
  4.times do |way|
    x = maze.wrap(world.bun.near_column + Kolobok::Maze::DX[way])
    y = world.bun.near_row + Kolobok::Maze::DY[way]
    return way if maze.open?(x, y, false) && back[y * 19 + x] < best
  end
  -1
end

# Alone in the forest, he eats everything.
world = Kolobok::World.new(animals: 0)
steps = 0
until world.won? || steps == 20_000
  world.step(way_to_food(world))
  steps += 1
end
puts "alone: won=#{world.won?} score=#{world.score} lives=#{world.lives} steps=#{steps}"

# Standing still, he is caught until no life is left.
world = Kolobok::World.new
steps = 0
until world.lost? || steps == 20_000
  world.step(-1)
  steps += 1
  world.gather if world.event == :caught
end
puts "still: lost=#{world.lost?} steps=#{steps}"

# With everyone there, the animals stay out of the trees, all leave the den, and honey turns the hunt.
world = Kolobok::World.new
in_trees = 0
out = [false, false, false, false]
beat = 0
caught = 0
6000.times do
  break if world.won? || world.lost?

  world.step(way_to_food(world))
  beat += 1 if world.event == :beat
  world.animals.each do |animal|
    in_trees += 1 unless world.maze.open?(animal.near_column, animal.near_row, true)
    out[animal.kind] = true if animal.mood == :hunting
  end
  next unless world.event == :caught

  caught += 1
  world.gather
end
puts "hunt: in_trees=#{in_trees} out=#{out.inspect} beat=#{beat} caught=#{caught} score=#{world.score} left=#{world.maze.left}"

# The whole game, played from the title until he is eaten: every screen, and the same pictures everywhere.
game = Kolobok::Game.new
play = SpinTop::Loop.new(game, Kolobok::Game::WIDTH, Kolobok::Game::HEIGHT)
scenes = []
pictures = 7
12_000.times do |frame|
  held = [SpinTop::Input::LEFT, SpinTop::Input::UP, SpinTop::Input::RIGHT, SpinTop::Input::DOWN][frame / 45 % 4]
  play.frame(1, held, frame == 90 ? SpinTop::Input::START : 0)
  SpinTop::Sound.queue.clear
  pictures = (pictures * 31 + play.screen.checksum) & 0xFFFFFF if frame % 10 == 0
  scenes << game.scene.to_s if scenes.empty? || scenes.last != game.scene.to_s
  break if game.scene == :lost
end
puts "scenes=#{scenes.join(" ")}"
puts "score=#{game.world.score} pictures=#{pictures}"
