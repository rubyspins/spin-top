# frozen_string_literal: true

module SpinTop
  # A box that things bump into, around the point x, y, z. In 2D, leave z at 0 and depth at 1.
  class Box
    # Boxes that only touch do not overlap, whatever the last digits say.
    SKIN = 0.000001

    attr_accessor :x, :y, :z
    attr_reader :width, :height, :depth

    # What stopped the last move: 1 or -1 for something on that side, or 0.
    attr_reader :hit_x, :hit_y, :hit_z

    def initialize(x, y, z, width, height, depth)
      @x = x.to_f
      @y = y.to_f
      @z = z.to_f
      @width = width.to_f
      @height = height.to_f
      @depth = depth.to_f
      @hit_x = 0
      @hit_y = 0
      @hit_z = 0
    end

    def touches?(other) = beside_x?(other) && beside_y?(other) && beside_z?(other)

    # Goes as far as the walls let it, one direction after the other, so it slides along them.
    # However fast it is, it does not pass through one.
    def move(dx, dy, dz, walls)
      way = dx.to_f
      walls.each { |wall| way = short(way, wall.x - @x, (wall.width + @width) / 2) if beside_y?(wall) && beside_z?(wall) }
      @hit_x = side(way, dx.to_f)
      @x += way

      way = dy.to_f
      walls.each { |wall| way = short(way, wall.y - @y, (wall.height + @height) / 2) if beside_x?(wall) && beside_z?(wall) }
      @hit_y = side(way, dy.to_f)
      @y += way

      way = dz.to_f
      walls.each { |wall| way = short(way, wall.z - @z, (wall.depth + @depth) / 2) if beside_x?(wall) && beside_y?(wall) }
      @hit_z = side(way, dz.to_f)
      @z += way
    end

    private

    def beside_x?(other) = (other.x - @x).abs < (other.width + @width) / 2 - SKIN
    def beside_y?(other) = (other.y - @y).abs < (other.height + @height) / 2 - SKIN
    def beside_z?(other) = (other.z - @z).abs < (other.depth + @depth) / 2 - SKIN

    # The way that is left before a wall at this distance, when the two may come no nearer than room.
    # A wall it is already inside of does not hold it.
    def short(way, distance, room)
      return way if way == 0.0 || distance * way < 0

      gap = distance.abs - room
      return way if gap < -SKIN || gap >= way.abs

      gap = 0.0 if gap < 0
      way > 0 ? gap : -gap
    end

    def side(way, wanted)
      return 0 if way == wanted

      wanted > 0 ? 1 : -1
    end
  end
end
