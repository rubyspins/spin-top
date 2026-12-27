# frozen_string_literal: true

require_relative "font"

module SpinTop
  # Collects what a frame draws as one flat array of integers, which native/render.c reads.
  # Later things cover earlier ones. Meshes only hide each other.
  class Screen
    # Each command, and the numbers that follow it.
    CLEAR = 1  # color
    RECT = 2   # x, y, width, height, color
    SPRITE = 3 # id, x, y, flip, tint, scale
    CAMERA = 4 # x, y, z, target x, y, z in thousandths, and the angle of view in degrees
    MESH = 5   # id, x, y, z, turns about x, y, z, and scale, all in thousandths

    FLIP_X = 1
    FLIP_Y = 2
    WHITE = 0xFFFFFF

    attr_reader :width, :height, :list, :size

    def initialize(width, height)
      @width = width
      @height = height
      @list = Array.new(1024, 0)
      @size = 0
    end

    # Forgets the last frame.
    def start
      @size = 0
    end

    def clear(color)
      add(CLEAR)
      add(color)
    end

    # Places and sizes are whole pixels: a fraction is dropped.
    def rect(x, y, width, height, color)
      add(RECT)
      add(x.floor)
      add(y.floor)
      add(width.floor)
      add(height.floor)
      add(color)
    end

    def pixel(x, y, color) = rect(x, y, 1, 1, color)

    # tint multiplies the colors of the sprite, so white leaves them as they are.
    def sprite(sprite, x, y, flip_x: false, flip_y: false, tint: WHITE, scale: 1)
      add(SPRITE)
      add(sprite.id)
      add(x.floor)
      add(y.floor)
      add((flip_x ? FLIP_X : 0) + (flip_y ? FLIP_Y : 0))
      add(tint)
      add(scale)
    end

    def text(text, x, y, color = WHITE, scale: 1)
      index = 0
      while index < text.bytesize
        glyph = Font.sprite(text.getbyte(index).to_i)
        sprite(glyph, x + index * Font::WIDTH * scale, y, tint: color, scale: scale) unless glyph.id == Font::BLANK.id
        index += 1
      end
    end

    def centered(text, y, color = WHITE, scale: 1)
      text(text, (@width - text.bytesize * Font::WIDTH * scale + scale) / 2, y, color, scale: scale)
    end

    # Where the meshes after it are seen from. Experimental, as mesh is.
    def camera(x, y, z, target_x, target_y, target_z, angle: 50)
      add(CAMERA)
      place(x, y, z)
      place(target_x, target_y, target_z)
      add(angle)
    end

    # Turns are in radians, about x, then y, then z.
    def mesh(mesh, x, y, z, turn_x: 0.0, turn_y: 0.0, turn_z: 0.0, scale: 1.0)
      add(MESH)
      add(mesh.id)
      place(x, y, z)
      place(turn_x, turn_y, turn_z)
      add((scale * 1000).round)
    end

    # One number for the whole frame, the same on every platform.
    def checksum
      sum = 7
      index = 0
      while index < @size
        sum = (sum * 31 + @list[index]) & 0xFFFFFF
        index += 1
      end
      sum
    end

    private

    def place(x, y, z)
      add((x * 1000).round)
      add((y * 1000).round)
      add((z * 1000).round)
    end

    def add(number)
      if @size < @list.length
        @list[@size] = number
      else
        @list << number
      end
      @size += 1
    end
  end
end
