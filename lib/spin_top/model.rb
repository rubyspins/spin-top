# frozen_string_literal: true

require_relative "mesh"

module SpinTop
  # A shape from a model file, with its movements. `spin-top model hare.glb` writes one as Ruby. Experimental.
  # It is kept as poses, each a mesh of the same triangles, and drawing blends one into the next.
  class Model
    # A movement: the poses from first to first + steps, shown over so many milliseconds.
    class Clip
      attr_reader :name, :first, :steps, :ms

      def initialize(name, first, steps, ms)
        @name = name
        @first = first
        @steps = steps
        @ms = ms
      end

      # How far into the poses it is after so many seconds, in thousandths of a pose.
      def at(seconds, once)
        return 0 if @steps == 0

        length = @steps * 1000
        now = (seconds * 1_000_000.0 * @steps / @ms).floor
        return now % length unless once

        now.clamp(0, length)
      end
    end

    attr_reader :poses, :clips

    # The text has a line for each thing: "color RRGGBB", "face" with the points of the triangles of that color,
    # "pose" with x, y, z of each point in thousandths, and "clip" with its name, first pose, steps and milliseconds.
    def initialize(text)
      @poses = []
      @clips = []
      @points = []
      @colors = []
      color = 0
      text.each_line do |line|
        words = line.split(" ")
        case words[0]
        when "color" then color = words[1].to_i(16)
        when "face" then face(words, color)
        when "pose" then pose(words)
        when "clip" then @clips << Clip.new(words[1], words[2].to_i, words[3].to_i, words[4].to_i)
        end
      end
      raise ArgumentError, "A model needs at least one pose" if @poses.empty?
    end

    # The movement of this name.
    def clip(name)
      wanted = name.to_s
      @clips.each { |clip| return clip if clip.name == wanted }
      raise ArgumentError, "No such clip: #{wanted}"
    end

    private

    def face(words, color)
      index = 1
      while index < words.length
        @points << words[index].to_i
        @colors << color
        index += 1
      end
    end

    def pose(words)
      places = words.drop(1).map { |word| word.to_i }
      mesh = Mesh.new
      @points.each_with_index { |point, index| mesh.corner(places[point * 3], places[point * 3 + 1], places[point * 3 + 2], @colors[index]) }
      @poses << mesh
    end
  end
end
