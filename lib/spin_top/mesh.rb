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

    # The height of the surface over or under the point x, z: the highest that is not above `below`, or nil for none.
    # It is where a thing stands on this mesh, when the mesh is drawn at 0, 0, 0 and not turned.
    def height_at(x, z, below: 1_000_000.0)
      found = nil
      px = x * 1000.0
      pz = z * 1000.0
      index = 0
      while index < @vertices.length
        height = height_in(index, px, pz)
        found = height if height && height <= below && (found.nil? || height > found)
        index += VERTEX * 3
      end
      found
    end

    # One corner, in thousandths.
    def corner(x, y, z, color)
      @vertices << x
      @vertices << y
      @vertices << z
      @vertices << color
    end

    private

    # The height of the triangle at this index over the point, or nil when the point is beside it.
    def height_in(index, px, pz)
      ax = @vertices[index] - px
      az = @vertices[index + 2] - pz
      bx = @vertices[index + 4] - px
      bz = @vertices[index + 6] - pz
      cx = @vertices[index + 8] - px
      cz = @vertices[index + 10] - pz
      a = bx * cz - bz * cx
      b = cx * az - cz * ax
      c = ax * bz - az * bx
      whole = a + b + c
      return nil if whole == 0 || a * whole < 0 || b * whole < 0 || c * whole < 0

      (a * @vertices[index + 1] + b * @vertices[index + 5] + c * @vertices[index + 9]) / whole / 1000.0
    end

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
      corner((x * 1000).round.to_i, (y * 1000).round.to_i, (z * 1000).round.to_i, color)
    end
  end
end
