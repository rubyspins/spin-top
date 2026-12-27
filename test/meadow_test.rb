# frozen_string_literal: true

# Plays examples/meadow.rb to its end without a window.
require "spin_top"
require_relative "../examples/meadow/game"

game = Meadow::Game.new
play = SpinTop::Loop.new(game, 320, 240)
puts "hare=#{HARE.poses.length} poses, #{HARE.poses[0].vertices.length / SpinTop::Mesh::VERTEX / 3} triangles, #{HARE.clips.map { |clip| clip.name }.join(" ")}"

30.times { play.frame(1, 0, 0) }
puts "stands=#{((game.hare.y - Meadow::Game::TALL / 2 - Meadow::Land::GROUND.height_at(0, 0).to_f).abs < 0.001)}"

play.frame(1, 0, SpinTop::Input::A)
top = 0.0
60.times do
  play.frame(1, 0, 0)
  top = [top, game.hare.y].max
end
puts "jumped=#{top.round(1)} landed=#{game.hare.y.round(1)}"

# Holds the arrows towards a place, and jumps when asked to. Answers whether it got there.
reach = lambda do |x, z, jumps|
  400.times do |step|
    dx = x - game.hare.x
    dz = z - game.hare.z
    return true if dx.abs < 0.15 && dz.abs < 0.15

    held = 0
    held += dx > 0 ? SpinTop::Input::RIGHT : SpinTop::Input::LEFT if dx.abs > 0.1
    held += dz > 0 ? SpinTop::Input::DOWN : SpinTop::Input::UP if dz.abs > 0.1
    play.frame(1, held, jumps && step % 5 == 0 ? SpinTop::Input::A : 0)
  end
  false
end

got = [[-2, -6, false], [0, -3, false], [3, -3, true], [5, -3, true], [7, -3, true], [9, 6, false], [0, 5, false],
       [-3, -4, false], [-9, -8, false], [-8, 2, false]].map { |x, z, jumps| reach.call(x, z, jumps) }
puts "reached=#{got.all?} found=#{game.found}"

# The wall of stone stops it.
reach.call(-7, 2, false)
60.times { play.frame(1, SpinTop::Input::RIGHT, 0) }
puts "wall=#{game.hare.x.round(3)}"
400.times { play.frame(1, SpinTop::Input::LEFT, 0) }
puts "edge=#{game.hare.x.round(3)} checksum=#{play.screen.checksum}"
