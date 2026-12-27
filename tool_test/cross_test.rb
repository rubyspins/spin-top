# frozen_string_literal: true

require_relative "helper"

class CrossTest < Minitest::Test
  include FakeSpinel

  # Another machine whose compiler only makes empty files.
  class Toaster < SpinTopTool::Cross
    def output = File.join(directory, "toast")

    private

    def cc = [File.join(@spinel.root, "bin/cc")]
    def flags = ["-DTOASTER", "-DNAME=\"two words\""]
    def link(made) = "toast: #{made.values.join(" ")}\n\tcat $^ > $@\n"
  end

  def with_toaster
    with_spinel do |root|
      FileUtils.mkdir_p(File.join(root, "lib"))
      File.write(File.join(root, "lib/sp_gc.c"), "")
      File.write(File.join(root, "bin/cc"), "#!/bin/sh\nprintf '%s|' \"$@\" >> '#{root}/compiled'\nfor last; do :; done\n: > \"$last\"\n")
      File.chmod(0o755, File.join(root, "bin/cc"))
      game = File.expand_path("../examples/hello.rb", __dir__)
      toaster = -> { Toaster.new(game, spinel: SpinTopTool::Spinel.new(root: root), build: File.join(root, "build")) }
      FileUtils.mkdir_p(File.join(root, "build/toaster/hello"))
      FileUtils.touch(File.join(root, "build/toaster/hello/game.c"))
      yield root, toaster
    end
  end

  def test_compiles_the_game_the_gem_and_the_runtime
    with_toaster do |root, toaster|
      assert_path_exists toaster.call.build
      compiled = File.read(File.join(root, "compiled"))
      %w[game.c native/host.c native/render.c native/audio.c lib/sp_gc.c].each { |file| assert_includes compiled, file }
      assert_includes compiled, "-DTOASTER|-DNAME=\"two words\"|"
    end
  end

  def test_keeps_the_runtime_until_its_source_changes
    with_toaster do |root, toaster|
      count = -> { File.read(File.join(root, "compiled")).scan("lib/sp_gc.c|").length }
      2.times { toaster.call.build }
      assert_equal 1, count.call
      File.write(File.join(root, "lib/sp_gc.c"), "int changed;")
      toaster.call.build
      assert_equal 2, count.call
    end
  end

  # A link rule may have a second step, such as signing.
  class Signed < Toaster
    def link(made) = "toast: #{made.values.join(" ")}\n\tcat $^ > $@\n\ttest -f #{File.join(@spinel.root, "signature")}\n"
  end

  def test_leaves_nothing_behind_when_the_last_step_fails
    with_toaster do |root, _|
      game = File.expand_path("../examples/hello.rb", __dir__)
      folder = File.join(root, "build/signed/hello")
      FileUtils.mkdir_p(folder)
      FileUtils.touch(File.join(folder, "game.c"))
      signed = -> { Signed.new(game, spinel: SpinTopTool::Spinel.new(root: root), build: File.join(root, "build")).build }
      2.times { assert_raises(SpinTopTool::Error) { signed.call } }
      FileUtils.touch(File.join(root, "signature"))
      assert_path_exists signed.call
    end
  end

  def test_refuses_a_path_with_a_space
    with_spinel do |root|
      game = File.expand_path("../examples/hello.rb", __dir__)
      toaster = Toaster.new(game, spinel: SpinTopTool::Spinel.new(root: root), build: File.join(root, "my games"))
      error = assert_raises(SpinTopTool::Error) { toaster.build }
      assert_includes error.message, "path with a space"
    end
  end
end
