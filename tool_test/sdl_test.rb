# frozen_string_literal: true

require_relative "helper"

class SdlTest < Minitest::Test
  def test_asks_for_the_source
    error = assert_raises(SpinTopTool::Error) { SpinTopTool::Sdl.new("sdl", source: nil) }
    assert_includes error.message, "SDL3_SOURCE"
    assert_raises(SpinTopTool::Error) { SpinTopTool::Sdl.new("sdl", source: __dir__) }
  end

  def test_keeps_a_library_for_each_source
    Dir.mktmpdir do |dir|
      sources = %w[old new].map { |name| File.join(dir, name) }
      old, new = sources.map do |source|
        FileUtils.mkdir_p(File.join(source, "include/SDL3"))
        FileUtils.touch(File.join(source, "include/SDL3/SDL.h"))
        SpinTopTool::Sdl.new(dir, source: source)
      end
      refute_equal old.directory, new.directory
      FileUtils.mkdir_p(old.directory)
      FileUtils.touch(File.join(old.directory, "libSDL3.a"))
      assert_equal File.join(old.directory, "libSDL3.a"), old.library("libSDL3.a")
    end
  end
end
