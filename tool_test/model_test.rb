# frozen_string_literal: true

require_relative "helper"
$LOAD_PATH.unshift(File.expand_path("../lib", __dir__))
require "spin_top"

class ModelTest < Minitest::Test
  def in_folder(files)
    Dir.mktmpdir do |dir|
      files.each { |name, text| File.binwrite(File.join(dir, name), text) }
      yield dir
    end
  end

  def shape(files)
    in_folder(files) { |dir| (files.keys.first.end_with?(".obj") ? SpinTopTool::Obj : SpinTopTool::Gltf).new(File.join(dir, files.keys.first)).read }
  end

  def model(shape) = SpinTop::Model.new(shape.to_s)
  def places(mesh) = mesh.vertices.each_slice(4).map { |vertex| vertex.first(3) }

  # A glTF with one triangle, whose arrays are packed here.
  def gltf(arrays, **parts)
    data = "".b
    views = []
    accessors = arrays.map do |rows, letter, component, type|
      views << { buffer: 0, byteOffset: data.bytesize, byteLength: 0 }
      data << rows.flatten.pack("#{letter}*") << "\0" * (-data.bytesize % 4)
      { bufferView: views.length - 1, componentType: component, count: rows.length, type: type }
    end
    JSON.generate({ asset: { version: "2.0" }, buffers: [{ uri: "data:application/octet-stream;base64,#{[data].pack("m0")}" }],
                    bufferViews: views, accessors: accessors, scenes: [{ nodes: [0] }], nodes: [{ mesh: 0 }],
                    meshes: [{ primitives: [{ attributes: { POSITION: 0 } }] }] }.merge(parts))
  end

  TRIANGLE = [[[0.0, 0.0, 0.0], [1.0, 0.0, 0.0], [0.0, 1.0, 0.0]], "e", 5126, "VEC3"].freeze
  QUARTER = Math.sqrt(0.5)

  def test_reads_obj_with_its_colors
    made = shape("a.obj" => "mtllib a.mtl\nv 0 0 0\nv 1 0 0\nv 1 1 0\nv 0 1 0\nusemtl red paint\nf 1/1/1 2/2/2 3/3/3 4/4/4 # a square\nf -4 -3 -2\n",
                 "a.mtl" => "newmtl red paint\nKd 1.0 0.5 0\n")
    assert_equal [[0, 1, 2], [0, 2, 3], [0, 1, 2]], made.triangles
    assert_equal [0xFF8000], made.colors.uniq
    assert_equal [[0, 0, 0], [1000, 0, 0], [1000, 1000, 0]], places(model(made).poses[0]).first(3)
  end

  def test_says_what_an_obj_lacks
    assert_includes shape("a.obj" => "mtllib b.mtl\nv 0 0 0\nv 1 0 0\nv 1 1 0\nf 1 2 3\n").warnings.first, "No b.mtl"
    error = assert_raises(SpinTopTool::Error) { shape("a.obj" => "v 0 0 0\nf 1 2 3\n") }
    assert_includes error.message, "no such point: 2"
  end

  def test_places_the_parts_of_a_gltf
    file = gltf([TRIANGLE], nodes: [{ children: [1], translation: [0, 0, 5] }, { mesh: 0, scale: [2, 2, 2], rotation: [0, 0, QUARTER, QUARTER] }],
                            materials: [{ pbrMetallicRoughness: { baseColorFactor: [1, 0.2158605, 0, 1], baseColorTexture: { index: 0 } } }],
                            meshes: [{ primitives: [{ attributes: { POSITION: 0 }, material: 0 }] }])
    made = shape("a.gltf" => file)
    assert_equal [[0, 0, 5000], [0, 2000, 5000], [-2000, 0, 5000]], places(model(made).poses[0])
    assert_equal [0xFF8000], made.colors
    assert_includes made.warnings.first, "Pictures are left out"
  end

  def test_moves_a_part
    file = gltf([TRIANGLE, [[[0.0], [1.0]], "e", 5126, "SCALAR"], [[[0.0, 0.0, 0.0], [12.0, 0.0, 0.0]], "e", 5126, "VEC3"]],
                animations: [{ name: "Walk Fast", samplers: [{ input: 1, output: 2 }], channels: [{ sampler: 0, target: { node: 0, path: "translation" } }] }])
    made = model(shape("a.gltf" => file))
    assert_equal ["walk_fast", 0, 12, 1000], made.clips.map { |clip| [clip.name, clip.first, clip.steps, clip.ms] }.first
    assert_equal (0..12).map { |step| step * 1000 }, made.poses.map { |pose| places(pose).first.first }
  end

  # Two bones: the first point follows one, the second the other, and the third both.
  def test_bends_a_skin
    weights = [[[1.0, 0.0, 0.0, 0.0], [0.0, 1.0, 0.0, 0.0], [0.5, 0.5, 0.0, 0.0]], "e", 5126, "VEC4"]
    file = gltf([TRIANGLE, [[[0, 1, 0, 0]] * 3, "C", 5121, "VEC4"], weights, [[[0.0], [1.0]], "e", 5126, "SCALAR"],
                 [[[0.0, 0.0, 0.0], [0.0, 0.0, 4.0]], "e", 5126, "VEC3"]],
                scenes: [{ nodes: [0, 1, 2] }], nodes: [{ mesh: 0, skin: 0, translation: [9, 9, 9] }, {}, {}], skins: [{ joints: [1, 2] }],
                meshes: [{ primitives: [{ attributes: { POSITION: 0, JOINTS_0: 1, WEIGHTS_0: 2 } }] }],
                animations: [{ samplers: [{ input: 3, output: 4 }], channels: [{ sampler: 0, target: { node: 2, path: "translation" } }] }])
    made = model(shape("a.gltf" => file))
    assert_equal [[0, 0, 0], [1000, 0, 4000], [0, 1000, 2000]], places(made.poses.last)
  end

  def test_refuses_what_it_does_not_read
    in_folder("a.fbx" => "", "b.glb" => "nonsense", "c.gltf" => gltf([TRIANGLE], extensionsRequired: ["KHR_draco_mesh_compression"])) do |dir|
      { "a.fbx" => "reads .obj", "b.glb" => "not a glTF", "c.gltf" => "KHR_draco_mesh_compression", "d.obj" => "No such model" }.each do |file, message|
        error = assert_raises(SpinTopTool::Error) { SpinTopTool::Model.new(File.join(dir, file)).build }
        assert_includes error.message, message
      end
    end
  end

  def test_writes_ruby_beside_the_model
    in_folder("Red-Car.obj" => "v 0 0 0\nv 1 0 0\nv 1 1 0\nf 1 2 3\n", "game.obj" => "v 0 0 0\n", "game.rb" => "puts 1") do |dir|
      out = StringIO.new
      2.times { assert_equal 0, SpinTopTool::Command.new(out: out).run(["model", File.join(dir, "Red-Car.obj")]) }
      assert_equal "#{dir}/red_car.rb\n" * 2, out.string
      load "#{dir}/red_car.rb"
      assert_equal 1, RED_CAR.poses.length
      error = assert_raises(SpinTopTool::Error) { SpinTopTool::Model.new(File.join(dir, "game.obj")).build }
      assert_includes error.message, "stays as it is"
    end
  end
end
