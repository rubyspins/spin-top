# frozen_string_literal: true

require "json"
require_relative "../error"
require_relative "matrix"
require_relative "shape"

module SpinTopTool
  # Reads a glTF 2.0 file, .gltf or .glb: its triangles, plain colors, and animations of parts and of skins.
  class Gltf
    RATE = 12 # poses a second; drawing blends them
    NUMBERS = { 5120 => ["c", 1, 127.0], 5121 => ["C", 1, 255.0], 5122 => ["s<", 2, 32_767.0], 5123 => ["S<", 2, 65_535.0],
                5125 => ["L<", 4, 1.0], 5126 => ["e", 4, 1.0] }.freeze
    SIZES = { "SCALAR" => 1, "VEC2" => 2, "VEC3" => 3, "VEC4" => 4, "MAT4" => 16 }.freeze
    TRIANGLES = 4
    KNOWN = %w[KHR_materials_unlit KHR_materials_specular KHR_materials_ior KHR_mesh_quantization KHR_texture_transform].freeze

    # Some points of a mesh, and the node that carries it.
    Part = Struct.new(:node, :points, :skin, :joints, :weights)

    def initialize(path)
      @path = path
      @shape = Shape.new
      @parts = []
      @accessors = {}
    end

    def read
      open
      unknown = @file.fetch("extensionsRequired", []) - KNOWN
      raise Error, "#{@path} needs #{unknown.join(", ")}, which spin-top does not read" unless unknown.empty?

      nodes.each_with_index { |node, index| part(node, index) if node["mesh"] && standing.include?(index) }
      raise Error, "#{@path} has no triangles" if @shape.triangles.empty?

      list("animations").each_with_index { |animation, index| clip(animation, index) }
      @shape.poses << pose({}) if @shape.poses.empty?
      @shape
    end

    private

    def list(name) = @file.fetch(name, [])
    def nodes = list("nodes")
    def warn_once(text) = @shape.warnings.include?(text) || @shape.warnings.push(text)

    def open
      bytes = File.binread(@path)
      if bytes.start_with?("glTF")
        length = bytes.unpack1("@12L<")
        @file = JSON.parse(bytes.byteslice(20, length).force_encoding("UTF-8"))
        rest = 20 + length
        @inside = bytes.byteslice(rest + 8, bytes.unpack1("@#{rest}L<")) if bytes.bytesize > rest + 8
      else
        @file = JSON.parse(bytes.force_encoding("UTF-8"))
      end
    rescue JSON::ParserError, TypeError
      raise Error, "#{@path} is not a glTF file"
    end

    def buffer(index)
      @buffers ||= {}
      @buffers[index] ||= begin
        uri = list("buffers").fetch(index)["uri"]
        if uri.nil? then @inside || raise(Error, "#{@path} has lost its data")
        elsif uri.start_with?("data:") then uri.split(",", 2).last.unpack1("m")
        else beside(uri)
        end
      end
    end

    def beside(uri)
      name = uri.gsub(/%(\h\h)/) { ::Regexp.last_match(1).hex.chr }.force_encoding("UTF-8")
      path = File.join(File.dirname(@path), name)
      File.file?(path) ? File.binread(path) : raise(Error, "#{@path} needs #{name}, which is not beside it")
    end

    # The items of an accessor, each an array of numbers.
    def items(index)
      @accessors[index] ||= begin
        accessor = list("accessors").fetch(index)
        raise Error, "#{@path} has sparse data, which spin-top does not read" if accessor["sparse"]

        size = SIZES.fetch(accessor["type"])
        letter, bytes, most = NUMBERS.fetch(accessor["componentType"])
        view = list("bufferViews").fetch(accessor.fetch("bufferView"))
        data = buffer(view.fetch("buffer"))
        start = view.fetch("byteOffset", 0) + accessor.fetch("byteOffset", 0)
        stride = view["byteStride"] || size * bytes
        Array.new(accessor.fetch("count")) do |item|
          numbers = data.byteslice(start + item * stride, size * bytes).unpack("#{letter}#{size}")
          accessor["normalized"] ? numbers.map { |number| [number / most, -1.0].max } : numbers
        end
      end
    end

    # The nodes of the scene that is shown. A file can hold others.
    def standing
      @standing ||= begin
        scene = list("scenes")[@file.fetch("scene", 0)]
        waiting = scene ? scene.fetch("nodes", []).dup : nodes.each_index.to_a
        found = []
        while (node = waiting.shift)
          found << node
          waiting.concat(nodes[node].fetch("children", []))
        end
        found.uniq
      end
    end

    def part(node, index)
      list("meshes").fetch(node["mesh"]).fetch("primitives").each do |piece|
        next warn_once("Lines and points are left out") unless piece.fetch("mode", TRIANGLES) == TRIANGLES

        warn_once("Morph targets are left out") if piece["targets"]
        names = piece.fetch("attributes")
        points = items(names.fetch("POSITION"))
        first = @parts.sum { |other| other.points.length }
        skin = node["skin"] if names["JOINTS_0"] && names["WEIGHTS_0"]
        @parts << Part.new(index, points, skin, skin && items(names["JOINTS_0"]), skin && items(names["WEIGHTS_0"]))
        triangles(piece, points, names["COLOR_0"] && items(names["COLOR_0"]), first)
      end
    end

    def triangles(piece, points, tints, first)
      base = material(piece["material"])
      corners = piece["indices"] ? items(piece["indices"]).flatten : points.each_index.to_a
      corners.each_slice(3) do |corner|
        next if corner.length < 3

        tint = tints ? tints[corner.first] : [1.0, 1.0, 1.0]
        @shape.triangles << corner.map { |point| point + first }
        @shape.colors << base.zip(tint).inject(0) { |sum, (a, b)| sum * 256 + screen(a * b) }
      end
    end

    def material(index)
      plain = index ? list("materials").fetch(index).fetch("pbrMetallicRoughness", {}) : {}
      warn_once("Pictures are left out, so what they cover has a plain color") if plain["baseColorTexture"]
      plain.fetch("baseColorFactor", [1.0, 1.0, 1.0]).first(3)
    end

    # From an amount of light to what a screen shows for it.
    def screen(light)
      light = light.clamp(0.0, 1.0)
      ((light <= 0.0031308 ? light * 12.92 : 1.055 * light**(1 / 2.4) - 0.055) * 255).round
    end

    def clip(animation, index)
      tracks = animation.fetch("channels").filter_map { |channel| track(channel, animation.fetch("samplers")) }
      return if tracks.empty?

      start = tracks.map { |track| track[:times].first }.min
      long = tracks.map { |track| track[:times].last }.max - start
      steps = (long * RATE).round.clamp(long > 0 ? 1 : 0, nil)
      name = (animation["name"] || "clip#{index}").gsub(/[^A-Za-z0-9]+/, "_").downcase
      name = "#{name}_#{index}" if @shape.clips.any? { |clip| clip.first == name }
      @shape.clips << [name, @shape.poses.length, steps, [(long * 1000).round, 1].max]
      (0..steps).each do |step|
        time = start + (steps.zero? ? 0 : long * step / steps)
        moved = Hash.new { |all, node| all[node] = {} }
        tracks.each { |track| moved[track[:node]][track[:path]] = value(track, time) }
        @shape.poses << pose(moved)
      end
    end

    def track(channel, samplers)
      target = channel.fetch("target")
      return unless target["node"] && %w[translation rotation scale].include?(target["path"])

      sampler = samplers.fetch(channel.fetch("sampler"))
      values = items(sampler.fetch("output"))
      way = sampler.fetch("interpolation", "LINEAR")
      values = values.each_slice(3).map { |_, middle, _| middle } if way == "CUBICSPLINE"
      { node: target["node"], path: target["path"], times: items(sampler.fetch("input")).flatten, values:, step: way == "STEP" }
    end

    def value(track, time)
      times = track[:times]
      after = times.index { |other| other > time } || times.length
      before = [after - 1, 0].max
      return track[:values][before] if track[:step] || after == times.length || after.zero?

      part = (time - times[before]) / (times[after] - times[before])
      a = track[:values][before]
      b = track[:values][after]
      return a.zip(b).map { |from, to| from + (to - from) * part } unless track[:path] == "rotation"

      b = b.map(&:-@) if a.zip(b).sum { |from, to| from * to }.negative?
      a.zip(b).map { |from, to| from + (to - from) * part }
    end

    # Where every point is when some nodes are moved.
    def pose(moved)
      places = {}
      place = lambda do |node, over|
        places[node] = Matrix.multiply(over, Matrix.of(nodes[node], moved.fetch(node, {})))
        nodes[node].fetch("children", []).each { |child| place.call(child, places[node]) }
      end
      children = nodes.flat_map { |node| node.fetch("children", []) }
      (nodes.each_index.to_a - children).each { |root| place.call(root, Matrix::SAME) }
      @parts.flat_map { |part| part.skin ? skinned(part, places) : part.points.map { |point| Matrix.move(places[part.node], point) } }
    end

    def skinned(part, places)
      skin = list("skins").fetch(part.skin)
      rest = skin["inverseBindMatrices"] && items(skin["inverseBindMatrices"])
      bones = skin.fetch("joints").each_with_index.map { |node, index| rest ? Matrix.multiply(places[node], rest[index]) : places[node] }
      part.points.each_with_index.map do |point, index|
        weights = part.weights[index]
        whole = weights.sum
        whole = 1.0 if whole.zero?
        part.joints[index].zip(weights).inject([0.0, 0.0, 0.0]) do |sum, (bone, weight)|
          next sum if weight.zero?

          sum.zip(Matrix.move(bones[bone], point)).map { |a, b| a + b * weight / whole }
        end
      end
    end
  end
end
