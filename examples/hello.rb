# frozen_string_literal: true

require "spin_top"

# A square to push around, a box that turns, and a beep.
class Hello < SpinTop::Game
  FACE = SpinTop::Sprite.new(<<~ART, { "Y" => 0xFFCC44, "K" => 0x331100 })
    ..YYYY..
    .YYYYYY.
    YYKYYKYY
    YYYYYYYY
    YKYYYYKY
    YYKKKKYY
    .YYYYYY.
    ..YYYY..
  ART
  BOX = SpinTop::Mesh.new.box(0, 0, 0, 1, 1, 1, 0xCC2233)
  BEEP = SpinTop::Sound.new(:square, from: 440, to: 880, ms: 80)

  def initialize
    @x = 76
    @y = 100
    @turn = 0.0
  end

  def update(input)
    @x -= 1 if input.down?(:left)
    @x += 1 if input.down?(:right)
    @y -= 1 if input.down?(:up)
    @y += 1 if input.down?(:down)
    @turn += 0.02
    BEEP.play if input.pressed?(:a)
  end

  def draw(screen)
    screen.clear(0x101830)
    screen.camera(0, 1.2, 4, 0, 0, 0)
    screen.mesh(BOX, 0, 0.3, 0, turn_x: @turn / 2, turn_y: @turn)
    screen.sprite(FACE, @x, @y)
    screen.centered("Hello, SpinTop!", 8)
  end
end

SpinTop.run(Hello.new, title: "Hello", width: 160, height: 120)
