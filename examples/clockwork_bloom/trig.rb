# frozen_string_literal: true

module ClockworkBloom
  # Fixed-point integer geometry for exact cross-runtime parity.
  module Trig
    # Subpixel units per screen pixel. Keeps squared distances within 32-bit integers.
    SCALE = 64
    STEPS = 256
    MASK = 255
    UNIT = 256

    QUARTER_SIN = [
      0, 6, 13, 19, 25, 31, 38, 44, 50, 56, 62, 68, 74, 80, 86, 92, 98,
      104, 109, 115, 121, 126, 132, 137, 142, 147, 152, 157, 162, 167, 172, 177, 181,
      185, 190, 194, 198, 202, 206, 209, 213, 216, 220, 223, 226, 229, 231, 234, 237,
      239, 241, 243, 245, 247, 248, 250, 251, 252, 253, 254, 255, 255, 256, 256, 256
    ].freeze

    OCTANT_TAN = [
      0, 6, 13, 19, 25, 32, 38, 44, 51, 57, 64, 71, 78, 85, 92, 99, 106,
      113, 121, 129, 137, 145, 153, 162, 171, 180, 190, 200, 210, 221, 232, 244, 256
    ].freeze

    def self.sin_at(angle)
      step = angle & MASK
      return QUARTER_SIN[step] if step <= 64
      return QUARTER_SIN[128 - step] if step <= 128
      return -QUARTER_SIN[step - 128] if step <= 192

      -QUARTER_SIN[256 - step]
    end

    def self.cos_at(angle) = sin_at(angle + 64)

    # Returns an angle in 0..255 where 0 is right (+x) and 64 is down (+y).
    def self.angle_to(diff_x, diff_y)
      return 64 if diff_x == 0 && diff_y == 0

      abs_x = diff_x.abs
      abs_y = diff_y.abs
      base = abs_x >= abs_y ? octant_angle(abs_y, abs_x) : 64 - octant_angle(abs_x, abs_y)
      quadrant_angle(diff_x, diff_y, base) & MASK
    end

    def self.within?(diff_x, diff_y, radius)
      return false if diff_x.abs > radius || diff_y.abs > radius

      diff_x * diff_x + diff_y * diff_y <= radius * radius
    end

    def self.octant_angle(small, large)
      ratio = small * UNIT / large
      low = 0
      high = 32
      while low < high
        mid = (low + high + 1) / 2
        if OCTANT_TAN[mid] <= ratio
          low = mid
        else
          high = mid - 1
        end
      end
      low
    end

    def self.quadrant_angle(diff_x, diff_y, base)
      return diff_y >= 0 ? base : 256 - base if diff_x >= 0

      diff_y >= 0 ? 128 - base : 128 + base
    end

    private_class_method :octant_angle, :quadrant_angle
  end
end
