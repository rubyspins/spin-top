# frozen_string_literal: true

require_relative "helper"

class ShellTest < Minitest::Test
  def test_run_answers_the_output
    assert_equal "hello\n", SpinTopTool::Shell.run("echo", "hello")
  end

  def test_run_raises_with_the_output_of_what_failed
    error = assert_raises(SpinTopTool::Error) { SpinTopTool::Shell.run("sh", "-c", "echo broken; exit 3") }
    assert_includes error.message, "broken"
  end

  def test_run_names_a_missing_command
    error = assert_raises(SpinTopTool::Error) { SpinTopTool::Shell.run("no-such-command-here") }
    assert_equal "No no-such-command-here on PATH", error.message
  end

  def test_read_leaves_warnings_out
    assert_equal "good\n", SpinTopTool::Shell.read("sh", "-c", "echo bad >&2; echo good")
  end

  def test_parallel_keeps_the_order
    assert_equal [2, 4, 6], SpinTopTool::Shell.parallel([1, 2, 3], workers: 2) { |number| number * 2 }
  end

  def test_parallel_raises_what_the_block_raised
    assert_raises(SpinTopTool::Error) { SpinTopTool::Shell.parallel([1]) { raise SpinTopTool::Error, "no" } }
  end
end
