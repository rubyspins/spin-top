# frozen_string_literal: true

require "spin_top"
require_relative "../examples/kolobok/maze"

# Two kinds of work a game does in a frame. The other files here do the same, and have to reach the same sums.
FRAMES = 300
WARM = 60
MODELS = 1000
SEARCHES = 20

class Model
  attr_reader :x, :y, :z, :turn

  def initialize(index)
    @x = index % 32 - 16.0
    @y = index / 32 % 4 * 1.0
    @z = index / 128 * 2 - 8.0
    @speed_x = (index * 7 % 13 - 6) * 0.01
    @speed_z = (index * 5 % 11 - 5) * 0.01
    @turn = index * 0.1
  end

  def step
    @x += @speed_x
    @z += @speed_z
    @speed_x = -@speed_x if @x < -16 || @x > 16
    @speed_z = -@speed_z if @z < -16 || @z > 16
    @turn += 0.02
  end
end

# Moves the models, and writes the draw list.
class Models
  def initialize
    @mesh = SpinTop::Mesh.new
    @models = Array.new(MODELS) { |index| Model.new(index) }
    @screen = SpinTop::Screen.new(224, 288)
  end

  def frame(_number)
    @screen.start
    @screen.clear(0x101830)
    @models.each do |model|
      model.step
      @screen.mesh(@mesh, model.x, model.y, model.z, turn_x: model.turn, turn_y: model.turn)
    end
    @screen.checksum
  end
end

# Finds the way through Kolobok's maze from several places.
class Paths
  def initialize
    @maze = Kolobok::Maze.new
    @places = (0...19 * 21).select { |index| @maze.open?(index % 19, index / 19, false) }
  end

  def frame(number)
    sum = 0
    SEARCHES.times do |search|
      place = @places[(number * SEARCHES + search) % @places.length]
      @maze.distances(place % 19, place / 19, false).each { |steps| sum = (sum * 31 + steps) & 0xFFFFFF }
    end
    sum
  end
end

def now = Process.clock_gettime(Process::CLOCK_MONOTONIC, :float_millisecond)

def report(name, total, worst, sum)
  puts "#{name} #{total / FRAMES} #{worst} #{sum}"
end

models = Models.new
paths = Paths.new
total = 0.0
worst = 0.0
sum = 7
(WARM + FRAMES).times do |number|
  start = now
  sum = (sum * 31 + models.frame(number)) & 0xFFFFFF
  took = now - start
  next if number < WARM

  total += took
  worst = took if took > worst
end
report("models", total, worst, sum)

total = 0.0
worst = 0.0
sum = 7
(WARM + FRAMES).times do |number|
  start = now
  sum = (sum * 31 + paths.frame(number)) & 0xFFFFFF
  took = now - start
  next if number < WARM

  total += took
  worst = took if took > worst
end
report("paths", total, worst, sum)
