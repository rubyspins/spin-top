require "spin_top"
require_relative "../examples/clockwork_bloom/game"
require_relative "../bench/clockwork_bloom/replay"

# 1. Integer geometry
trig = ClockworkBloom::Trig
angles = [0, 32, 64, 96, 128, 160, 192, 224].map { |angle| [trig.cos_at(angle), trig.sin_at(angle)] }
aims = [[100, 0], [100, 100], [0, 100], [-100, 100], [-100, 0], [-100, -100], [0, -100], [100, -100]].map do |dx, dy|
  trig.angle_to(dx, dy)
end
puts "trig=#{angles.inspect}"
puts "angle_to=#{aims.inspect}"

# 2. Each projectile awards at most one graze bonus
world = ClockworkBloom::World.new
input = SpinTop::Input.new
world.bullets << ClockworkBloom::Bullet.new(
  world.player.pos_x + 8 * ClockworkBloom::Trig::SCALE,
  world.player.pos_y,
  0,
  0,
  :spiral
)
5.times { world.step(input) }
puts "graze_once=#{world.graze} score=#{world.score}"

# 3. Each phase threshold triggers once and never repeats
boss = ClockworkBloom::Boss.new(ClockworkBloom::World::WIDTH)
entered = []
entered.concat(boss.take_damage(359))
entered.concat(boss.take_damage(1))
entered.concat(boss.take_damage(10))
entered.concat(boss.take_damage(350))
entered.concat(boss.take_damage(360))
entered.concat(boss.take_damage(360))
entered.concat(boss.take_damage(100))
puts "thresholds=#{entered.inspect} phase=#{boss.phase} hp=#{boss.health} defeated=#{boss.defeated?}"

# 4. Defeat when standing still, then restart resets the fight
game = ClockworkBloom::Game.new
play = SpinTop::Loop.new(game, ClockworkBloom::Game::WIDTH, ClockworkBloom::Game::HEIGHT)
play.frame(1, 0, SpinTop::Input::START)
defeat_frame = 0
2000.times do |step|
  play.frame(1, 0, 0)
  if game.scene == :lost
    defeat_frame = step + 1
    break
  end
end
puts "defeat: scene=#{game.scene} frame=#{defeat_frame} lives=#{game.world.player.lives} hp=#{game.world.boss.health}"

30.times { play.frame(1, 0, 0) }
play.frame(1, 0, SpinTop::Input::START)
reset_world = game.world
puts "restarted: scene=#{game.scene} frame=#{reset_world.frame} hp=#{reset_world.boss.health} lives=#{reset_world.player.lives} bullets=#{reset_world.bullets.length} score=#{reset_world.score} graze=#{reset_world.graze} phases=#{reset_world.phase_frames.inspect}"

# 5. Victory clears bullets, records victory_frame, and advances scene to :won
win_game = ClockworkBloom::Game.new
win_play = SpinTop::Loop.new(win_game, ClockworkBloom::Game::WIDTH, ClockworkBloom::Game::HEIGHT)
win_play.frame(1, 0, SpinTop::Input::START)
win_game.world.boss.take_damage(ClockworkBloom::Boss::MAX_HEALTH - 6)
win_game.world.bullets << ClockworkBloom::Bullet.new(0, 0, 0, 0, :core)
120.times do
  win_play.frame(1, 0, 0)
  break if win_game.scene == :won
end
puts "victory: scene=#{win_game.scene} frame=#{win_game.world.victory_frame} bullets=#{win_game.world.bullets.length} score=#{win_game.world.score}"

# 6. Four-phase progression with auto-fire and movement (short deterministic showcase)
game.reset
play.frame(1, 0, SpinTop::Input::START)
checksum = 7
600.times do |frame|
  held = case frame / 60 % 4
         when 0 then SpinTop::Input::LEFT
         when 1 then SpinTop::Input::RIGHT | SpinTop::Input::B
         when 2 then SpinTop::Input::RIGHT
         else SpinTop::Input::LEFT | SpinTop::Input::B
         end
  play.frame(1, held, 0)
  SpinTop::Sound.queue.clear
  checksum = (checksum * 31 + play.screen.checksum) & 0xFFFFFF if frame % 20 == 0
  break unless game.scene == :play
end
puts "fight: scene=#{game.scene} frame=#{game.world.frame} phase=#{game.world.boss.phase} hp=#{game.world.boss.health} graze=#{game.world.graze} score=#{game.world.score} checksum=#{checksum}"

# 7. Versioned winning replay matches across repeat runs and catches input divergence
replay_frames = ClockworkBloom::Replay.expand
first_run = ClockworkBloom::Replay.verify(game, play, replay_frames)
second_run = ClockworkBloom::Replay.verify(game, play, replay_frames)
mutated_run = ClockworkBloom::Replay.verify(game, play, ClockworkBloom::Replay.mutate(replay_frames))
puts "replay: v=#{ClockworkBloom::Replay::VERSION} ok=#{ClockworkBloom::Replay.mismatches(first_run).empty?} repeat=#{first_run == second_run}"
puts "replay_result: scene=#{first_run[:scene]} frames=#{first_run[:frames]} victory=#{first_run[:victory_frame]} phases=#{first_run[:phase_frames].inspect} score=#{first_run[:score]} graze=#{first_run[:graze]} checksum=#{first_run[:checksum]}"
puts "divergence_caught=#{!ClockworkBloom::Replay.mismatches(mutated_run).empty?}"
