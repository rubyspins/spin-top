# frozen_string_literal: true

require "spin_top"

module Meadow
  # The ground, the blocks on it, and where the carrots are.
  module Land
    HALF = 12
    GREENS = [0x5DAA4C, 0x67B556].freeze

    def self.hill(x, z) = Math.sin(x * 0.45) * 0.5 + Math.cos(z * 0.38) * 0.6

    def self.ground
      mesh = SpinTop::Mesh.new
      (-HALF...HALF).each do |x|
        (-HALF...HALF).each do |z|
          mesh.quad(x, hill(x, z + 1), z + 1, x + 1, hill(x + 1, z + 1), z + 1, x + 1, hill(x + 1, z), z, x, hill(x, z), z, GREENS[(x + z) % 2])
        end
      end
      mesh
    end

    GROUND = ground

    # Steps up to a tower, and a wall.
    BLOCKS = [[3, 0.7, -3, 2, 2, 2], [5, 1.2, -3, 2, 3, 2], [7, 1.7, -3, 2, 4, 2], [-5, 0.8, 2, 1, 3, 6]].map do |x, y, z, width, height, depth|
      SpinTop::Box.new(x, y, z, width, height, depth)
    end
    # Nobody walks off the edge.
    EDGES = [[-HALF, 0], [HALF, 0], [0, -HALF], [0, HALF]].map do |x, z|
      SpinTop::Box.new(x, 0, z, x == 0 ? HALF * 2 : 1, 40, z == 0 ? HALF * 2 : 1)
    end
    WALLS = BLOCKS + EDGES

    STONES = BLOCKS.each_with_index.map { |box, index| SpinTop::Mesh.new.box(0, 0, 0, box.width, box.height, box.depth, index == 3 ? 0x9A8F86 : 0xB9A98F) }

    CARROT = SpinTop::Mesh.new.tap do |mesh|
      6.times do |side|
        a = Math::PI * side / 3
        b = a + Math::PI / 3
        mesh.triangle(Math.sin(a) * 0.16, 0.25, Math.cos(a) * 0.16, 0, -0.35, 0, Math.sin(b) * 0.16, 0.25, Math.cos(b) * 0.16, 0xF08A24)
        mesh.triangle(0, 0.32, 0, Math.sin(a) * 0.16, 0.25, Math.cos(a) * 0.16, Math.sin(b) * 0.16, 0.25, Math.cos(b) * 0.16, 0xE07814)
      end
      mesh.box(0, 0.42, 0, 0.08, 0.24, 0.08, 0x3E8F3A)
    end

    CARROTS = [[-2, -6], [7, -3], [9, 6], [-8, 2], [0, 5], [-9, -8]].map do |x, z|
      stand = BLOCKS.select { |box| (box.x - x).abs < box.width / 2 && (box.z - z).abs < box.depth / 2 }.map { |box| box.y + box.height / 2 }.max
      SpinTop::Box.new(x, (stand || GROUND.height_at(x, z) || 0.0) + 0.6, z, 0.6, 0.8, 0.6)
    end
  end
end
