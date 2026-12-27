# frozen_string_literal: true

module SpinTopTool
  # Matrices of 4 by 4 numbers in columns, as glTF has them.
  module Matrix
    SAME = [1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0].freeze

    module_function

    def multiply(a, b)
      Array.new(16) { |index| (0..3).sum { |i| a[i * 4 + index % 4] * b[index / 4 * 4 + i] } }
    end

    def move(matrix, point)
      x, y, z = point
      (0..2).map { |row| matrix[row] * x + matrix[row + 4] * y + matrix[row + 8] * z + matrix[row + 12] }
    end

    # The place of a node, with what an animation changes of it.
    def of(node, moved)
      return node["matrix"] if node["matrix"] && moved.empty?

      x, y, z, w = moved["rotation"] || node["rotation"] || [0.0, 0.0, 0.0, 1.0]
      length = Math.sqrt(x * x + y * y + z * z + w * w)
      x, y, z, w = [x, y, z, w].map { |part| part / length }
      a, b, c = moved["scale"] || node["scale"] || [1.0, 1.0, 1.0]
      [(1 - 2 * (y * y + z * z)) * a, 2 * (x * y + z * w) * a, 2 * (x * z - y * w) * a, 0.0,
       2 * (x * y - z * w) * b, (1 - 2 * (x * x + z * z)) * b, 2 * (y * z + x * w) * b, 0.0,
       2 * (x * z + y * w) * c, 2 * (y * z - x * w) * c, (1 - 2 * (x * x + y * y)) * c, 0.0,
       *(moved["translation"] || node["translation"] || [0.0, 0.0, 0.0]), 1.0]
    end
  end
end
