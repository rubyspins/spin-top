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
