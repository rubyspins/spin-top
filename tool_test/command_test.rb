# frozen_string_literal: true

require_relative "helper"

class CommandTest < Minitest::Test
  include FakeSpinel

  def run_command(*arguments)
    out = StringIO.new
    err = StringIO.new
    [SpinTopTool::Command.new(out: out, err: err).run(arguments), out.string, err.string]
  end

  def test_shows_how_to_use_it
    [[], ["web"], ["paint", "game.rb"]].each do |arguments|
      status, _, error = run_command(*arguments)
      assert_equal 2, status
      assert_includes error, "Usage: spin-top"
    end
  end

  def test_says_what_is_wrong
    status, _, error = run_command("web", "--colour", "game.rb")
    assert_equal 1, status
    assert_includes error, "--colour"
  end

  def test_names_a_missing_program
    with_spinel do |root|
      error = assert_raises(SpinTopTool::Error) { SpinTopTool::Web.new("missing.rb", spinel: SpinTopTool::Spinel.new(root: root)) }
      assert_equal "No such program: missing.rb", error.message
    end
  end
end

class SpinelTest < Minitest::Test
  include FakeSpinel

  def test_finds_the_compiler_on_the_path
    with_spinel { |root| assert_equal root, SpinTopTool::Spinel.new(root: nil, path: "/nowhere:#{root}/bin").root }
  end

  def test_says_when_there_is_no_compiler
    assert_raises(SpinTopTool::Error) { SpinTopTool::Spinel.new(root: nil, path: "/nowhere") }
    assert_raises(SpinTopTool::Error) { SpinTopTool::Spinel.new(root: "/nowhere") }
  end

  def test_gives_each_link_word_by_itself
    with_spinel do |root|
      SpinTopTool::Spinel.new(root: root).compile("game.rb", "game", ["a.o", "-lSDL3"])
      called = File.readlines(File.join(root, "called"), chomp: true)
      assert_equal ["game.rb", "-o", "game", "--link", "a.o", "--link", "-lSDL3"], called.last(7)
      assert_includes called, "SPIN_TOP_NATIVE"
    end
  end

  def test_the_web_needs_its_runtime
    with_spinel do |root|
      game = File.expand_path("../examples/hello.rb", __dir__)
      web = SpinTopTool::Web.new(game, spinel: SpinTopTool::Spinel.new(root: root), build: root)
      error = assert_raises(SpinTopTool::Error) { web.build }
      assert_includes error.message, "make emscripten-rt"
    end
  end
end
