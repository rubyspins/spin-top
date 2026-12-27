# frozen_string_literal: true

require_relative "helper"

class BuildLinesTest < Minitest::Test
  def test_reads_what_a_program_needs
    lines = SpinTopTool::BuildLines.new("cflag -include a.h\ndefine -DX=1\ninclude /lib\nlink /json.o\nlib -lm\nsource game.c\n")
    assert_equal ["-include", "a.h", "-DX=1"], lines.flags
    assert_equal ["/lib"], lines.includes
    assert_equal ["/json.o"], lines.objects
  end

  def test_refuses_a_library
    error = assert_raises(SpinTopTool::Error) { SpinTopTool::BuildLines.new("lib -lssl") }
    assert_includes error.message, "-lssl"
  end

  def test_refuses_a_line_it_does_not_know
    assert_raises(SpinTopTool::Error) { SpinTopTool::BuildLines.new("magic 1") }
  end
end
