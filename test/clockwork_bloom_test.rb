require "spin_top"
require_relative "../examples/clockwork_bloom/game"

# Milestone 1: prove integer geometry and one spiral attack match across all runtimes.
trig = ClockworkBloom::Trig
angles = [0, 32, 64, 96, 128, 160, 192, 224].map { |angle| [trig.cos_at(angle), trig.sin_at(angle)] }
aims = [[100, 0], [100, 100], [0, 100], [-100, 100], [-100, 0], [-100, -100], [0, -100], [100, -100]].map do |dx, dy|
  trig.angle_to(dx, dy)
end
puts "trig=#{angles.inspect}"
puts "angle_to=#{aims.inspect}"

game = ClockworkBloom::Game.new
play = SpinTop::Loop.new(game, ClockworkBloom::Game::WIDTH, ClockworkBloom::Game::HEIGHT)
checksum = 7
240.times do |frame|
  held = case frame / 60 % 4
         when 0 then SpinTop::Input::LEFT
         when 1 then SpinTop::Input::RIGHT | SpinTop::Input::B
         when 2 then SpinTop::Input::UP
         else SpinTop::Input::DOWN
         end
  play.frame(1, held, 0)
  checksum = (checksum * 31 + play.screen.checksum) & 0xFFFFFF if frame % 10 == 0
end

world = game.world
sample = world.bullets.first(4).map { |bullet| [bullet.pos_x, bullet.pos_y, bullet.vel_x, bullet.vel_y] }
puts "player=#{world.player.pos_x},#{world.player.pos_y} lives=#{world.player.lives} hits=#{world.hits}"
puts "bullets=#{world.bullets.length} sample=#{sample.inspect}"
puts "checksum=#{checksum}"
