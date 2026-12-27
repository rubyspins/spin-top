# frozen_string_literal: true

module SpinTop
  # A 3D shape made of colored triangles. Experimental.
  # The vertices are x, y, z in thousandths, and a color, in one flat array.
  class Mesh
    VERTEX = 4

    @all = []

    # Every mesh made so far, in the order of their ids.
    def self.all = @all

    attr_reader :id, :vertices

    def initialize
      @vertices = []
      @id = Mesh.all.length
      Mesh.all << self
    end

    # Corners go counterclockwise as seen from outside. Add them before the mesh is first drawn.
    def triangle(ax, ay, az, bx, by, bz, cx, cy, cz, color)
      vertex(ax, ay, az, color)
      vertex(bx, by, bz, color)
      vertex(cx, cy, cz, color)
      self
    end

    def quad(ax, ay, az, bx, by, bz, cx, cy, cz, dx, dy, dz, color)
      triangle(ax, ay, az, bx, by, bz, cx, cy, cz, color)
      triangle(ax, ay, az, cx, cy, cz, dx, dy, dz, color)
    end

    # A box around the point x, y, z.
    def box(x, y, z, width, height, depth, color)
      l = x - width / 2.0
      r = x + width / 2.0
      b = y - height / 2.0
      t = y + height / 2.0
      n = z - depth / 2.0
      f = z + depth / 2.0
      quad(l, b, f, r, b, f, r, t, f, l, t, f, color)
      quad(r, b, n, l, b, n, l, t, n, r, t, n, color)
      quad(l, b, n, l, b, f, l, t, f, l, t, n, color)
      quad(r, b, f, r, b, n, r, t, n, r, t, f, color)
      quad(l, t, f, r, t, f, r, t, n, l, t, n, color)
      quad(l, b, n, r, b, n, r, b, f, l, b, f, color)
    end

    # A ball around the point x, y, z, in 2 * rings slices.
    def ball(x, y, z, radius, color, rings: 8)
      slices = rings * 2
      rings.times do |ring|
        top = Math::PI * ring / rings
        bottom = Math::PI * (ring + 1) / rings
        slices.times do |slice|
          left = Math::PI * 2 * slice / slices
          right = Math::PI * 2 * (slice + 1) / slices
          patch(x, y, z, radius, top, bottom, left, right, color)
        end
      end
      self
    end

    private

    def patch(x, y, z, radius, top, bottom, left, right, color)
      ty = y + radius * Math.cos(top)
      by = y + radius * Math.cos(bottom)
      tr = radius * Math.sin(top)
      br = radius * Math.sin(bottom)
      quad(x + tr * Math.sin(left), ty, z + tr * Math.cos(left),
           x + br * Math.sin(left), by, z + br * Math.cos(left),
           x + br * Math.sin(right), by, z + br * Math.cos(right),
           x + tr * Math.sin(right), ty, z + tr * Math.cos(right), color)
    end

    def vertex(x, y, z, color)
      @vertices << (x * 1000).round
      @vertices << (y * 1000).round
      @vertices << (z * 1000).round
      @vertices << color
    end
  end
end
