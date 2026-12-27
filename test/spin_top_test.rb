# frozen_string_literal: true

require "spin_top"

puts "version=#{SpinTop::VERSION}"
puts "init_count=#{SpinTop.init_count}"

# Input
input = SpinTop::Input.new
input.feed(SpinTop::Input::LEFT, SpinTop::Input::A)
puts "left=#{input.down?(:left)} right=#{input.down?(:right)} a=#{input.pressed?(:a)} left_pressed=#{input.pressed?(:left)}"
begin
  input.down?(:select)
rescue ArgumentError => e
  puts "button_error=#{e.message}"
end

# Sprites
hero = SpinTop::Sprite.new("R.\nRB\n.B", { "R" => 0xFF0000, "B" => 0x0000FF })
puts "sprite=#{hero.width}x#{hero.height} #{hero.pixels.inspect}"
puts "registered=#{SpinTop::Sprite.all[hero.id].id == hero.id}"
begin
  SpinTop::Sprite.new("RX", { "R" => 1 })
rescue ArgumentError => e
  puts "palette_error=#{e.message}"
end
begin
  SpinTop::Sprite.new("", { "R" => 1 })
rescue ArgumentError => e
  puts "empty_error=#{e.message}"
end

# Font
puts "glyph=#{SpinTop::Font.sprite(65).pixels.count(0xFFFFFF)} small=#{SpinTop::Font.sprite(97).id == SpinTop::Font.sprite(65).id}"
puts "no_glyph=#{SpinTop::Font.sprite(32).id == SpinTop::Font::BLANK.id} #{SpinTop::Font.sprite(200).id == SpinTop::Font::BLANK.id}"

# Screen
screen = SpinTop::Screen.new(224, 288)
screen.rect(1.5, -1.5, 3.9, 4, 5)
screen.sprite(hero, 7.25, 8.75)
puts "whole=#{screen.list[0, 13].inspect}"
screen.start
screen.clear(0x102030)
screen.rect(1, -2, 3, 4, 5)
screen.sprite(hero, 7, 8, flip_x: true, scale: 2)
puts "list=#{(screen.list[0, 9] + screen.list[10, 5]).inspect} size=#{screen.size}"
screen.start
screen.text("A b", 10, 20, 0x00FF00)
puts "text=#{screen.size} x=#{screen.list[2]} next_x=#{screen.list[9]}"
screen.start
screen.centered("ABCD", 0)
puts "centered=#{screen.list[2]}"
screen.start
screen.camera(0, 1.5, 4, 0, 0, 0)
puts "camera=#{screen.list[0, screen.size].inspect}"
screen.start
2000.times { |i| screen.pixel(i, i, 0xFFFFFF) }
puts "grown=#{screen.size} checksum=#{screen.checksum}"

# Meshes
box = SpinTop::Mesh.new.box(0, 0, 0, 1, 2, 3, 0xFFFFFF)
puts "box=#{box.vertices.length / SpinTop::Mesh::VERTEX} first=#{box.vertices[0, 4].inspect}"
ball = SpinTop::Mesh.new.ball(0, 0, 0, 1.0, 0xFFCC00, rings: 4)
puts "ball=#{ball.vertices.length / SpinTop::Mesh::VERTEX} sum=#{ball.vertices.reduce(7) { |sum, number| (sum * 31 + number) & 0xFFFFFF }}"

# The height of a mesh: a slope from 0 to 1, with a roof over it
slope = SpinTop::Mesh.new.quad(0, 0, 1, 2, 1, 1, 2, 1, 0, 0, 0, 0, 0xFFFFFF).quad(0, 5, 1, 2, 5, 1, 2, 5, 0, 0, 5, 0, 0xFFFFFF)
puts "height=#{slope.height_at(0.5, 0.25, below: 3)} roof=#{slope.height_at(0.5, 0.25)} beside=#{slope.height_at(3, 0).nil?}"

# Models
flag = SpinTop::Model.new(<<~MODEL)
  color ff0000
  face 0 1 2
  color 00ff00
  face 0 2 3
  clip wave 0 2 1000
  clip still 2 0 1
  pose 0 0 0 1000 0 0 1000 1000 0 0 1000 0
  pose 0 0 0 1000 0 500 1000 1000 500 0 1000 0
  pose 0 0 0 1000 0 0 1000 1000 0 0 1000 0
MODEL
puts "model=#{flag.poses.length} poses, #{flag.poses[1].vertices.inspect}"
shown = lambda do |clip, time, once|
  screen.start
  screen.model(flag, 1, 0, 0, clip: clip, time: time, once: once)
  first = flag.poses[0].id
  screen.list[0] == SpinTop::Screen::BLEND ? "#{screen.list[1] - first}>#{screen.list[2] - first} #{screen.list[3]} x=#{screen.list[4]}" : "#{screen.list[1] - first} x=#{screen.list[2]}"
end
puts "blend=#{shown.call(:wave, 0.25, false)} / #{shown.call(:wave, 1.75, false)} / #{shown.call(:wave, 1.75, true)} / #{shown.call(:still, 9.0, false)} / #{shown.call(nil, 1.0, false)}"
begin
  flag.clip(:fly)
rescue ArgumentError => e
  puts "clip_error=#{e.message}"
end
begin
  SpinTop::Model.new("color ffffff")
rescue ArgumentError => e
  puts "model_error=#{e.message}"
end

# Boxes
walls = [SpinTop::Box.new(0, -1, 0, 20, 1, 20), SpinTop::Box.new(3, 0, 0, 0.1, 4, 4)]
hero_box = SpinTop::Box.new(0, 0, 0, 1, 1, 1)
places = [[0, -0.5, 0], [1, -0.5, 1], [50, 0, 0.5], [-1, 1, 0]].map do |dx, dy, dz|
  hero_box.move(dx, dy, dz, walls)
  [hero_box.x.round(3), hero_box.y.round(3), hero_box.z.round(3), hero_box.hit_x, hero_box.hit_y, hero_box.hit_z]
end
puts "moves=#{places.inspect}"
puts "touches=#{hero_box.touches?(SpinTop::Box.new(1.45, 1, 1.5, 1, 1, 1))} #{hero_box.touches?(SpinTop::Box.new(hero_box.x + 1, 1, 1.5, 1, 1, 1))}"
stuck = SpinTop::Box.new(3, 0, 0, 1, 1, 1)
stuck.move(-2, 0, 0, walls)
puts "out=#{stuck.x}"

# Sounds
SpinTop::Sound.new(:square, from: 440, ms: 60).play
SpinTop::Sound.new(:noise, from: 100, to: 50, ms: 30, volume: 10).play(delay: 5)
puts "sounds=#{SpinTop::Sound.queue.inspect}"
begin
  SpinTop::Sound.new(:sine, from: 1, ms: 1)
rescue ArgumentError => e
  puts "wave_error=#{e.message}"
end

# Loop
class Walker < SpinTop::Game
  attr_reader :x, :jumps

  def initialize
    @x = 0
    @jumps = 0
  end

  def update(input)
    @x += 1 if input.down?(:right)
    @jumps += 1 if input.pressed?(:a)
  end

  def draw(screen)
    screen.clear(0)
    screen.pixel(@x, 0, 0xFFFFFF)
  end
end

walker = Walker.new
play = SpinTop::Loop.new(walker, 64, 64)
play.frame(3, SpinTop::Input::RIGHT, SpinTop::Input::A)
play.frame(0, SpinTop::Input::RIGHT, SpinTop::Input::A)
puts "walker=#{walker.x} jumps=#{walker.jumps} drawn_at=#{play.screen.list[3]} size=#{play.screen.size}"

begin
  SpinTop.run(walker)
rescue RuntimeError => e
  puts "run_error=#{e.message}"
end
