# frozen_string_literal: true

require_relative "../error"
require_relative "shape"

module SpinTopTool
  # Reads a Wavefront OBJ file, with the colors of its MTL file.
  class Obj
    WHITE = 0xFFFFFF

    def initialize(path)
      @path = path
      @shape = Shape.new
      @points = []
      @materials = {}
      @color = WHITE
    end

    def read
      lines(@path) { |word, rest| take(word, rest) }
      @shape.poses << @points
      @shape
    end

    private

    def lines(path)
      File.foreach(path, encoding: "UTF-8") do |line|
        word, rest = line.sub(/#.*/, "").strip.split(/\s+/, 2)
        yield word, rest.to_s if word
      end
    end

    def take(word, rest)
      case word
      when "v" then @points << rest.split.first(3).map { |number| Float(number) }
      when "f" then face(rest.split.map { |corner| point(corner.to_i) })
      when "usemtl" then @color = @materials.fetch(rest, WHITE)
      when "mtllib" then materials(File.join(File.dirname(@path), rest))
      end
    end

    # They count from 1, or back from the last.
    def point(number)
      index = number.positive? ? number - 1 : @points.length + number
      raise Error, "#{@path} has a face with no such point: #{number}" if number.zero? || !index.between?(0, @points.length - 1)

      index
    end

    def face(corners)
      corners.each_cons(2).drop(1).each do |pair|
        @shape.triangles << [corners.first, *pair]
        @shape.colors << @color
      end
    end

    def materials(path)
      return @shape.warnings << "No #{File.basename(path)}, so its colors are white" unless File.file?(path)

      name = nil
      lines(path) do |word, rest|
        case word
        when "newmtl" then name = rest
        when "Kd" then @materials[name] = rest.split.first(3).inject(0) { |sum, part| sum * 256 + (Float(part).clamp(0, 1) * 255).round }
        when "map_Kd" then @shape.warnings << "Pictures are left out: #{rest}"
        end
      end
    end
  end
end
