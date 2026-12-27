# frozen_string_literal: true

require_relative "helper"

class SdlTest < Minitest::Test
  def test_asks_for_the_source
    error = assert_raises(SpinTopTool::Error) { SpinTopTool::Sdl.new("sdl", source: nil) }
    assert_includes error.message, "SDL3_SOURCE"
    assert_raises(SpinTopTool::Error) { SpinTopTool::Sdl.new("sdl", source: __dir__) }
  end

  def test_keeps_a_library_it_has_built
    Dir.mktmpdir do |dir|
      FileUtils.mkdir_p(File.join(dir, "include/SDL3"))
      FileUtils.touch([File.join(dir, "include/SDL3/SDL.h"), File.join(dir, "libSDL3.a")])
      assert_equal File.join(dir, "libSDL3.a"), SpinTopTool::Sdl.new(dir, source: dir).library("libSDL3.a")
    end
  end
end
