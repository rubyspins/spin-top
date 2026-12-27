# frozen_string_literal: true

require "spin_top"

module Kolobok
  # Every picture, sound and shape of the game.
  module Art
    PALETTE = {
      "Y" => 0xF2B544, "O" => 0xC77F2A, "R" => 0xE8743B, "W" => 0xFFFFFF, "K" => 0x2A1608,
      "S" => 0xD9DCE3, "P" => 0xF0A0A8, "G" => 0x8C97A8, "D" => 0x566070, "E" => 0xF7D84A,
      "B" => 0x8A5A32, "L" => 0xC99560, "F" => 0xE86F2A, "N" => 0x17452A, "M" => 0x23663A,
      "H" => 0x3E8F4C, "A" => 0xF6A821, "C" => 0x9A5A24
    }.freeze

    # The same picture, a quarter turned to the right.
    def self.turned(art)
      rows = art.split("\n")
      (0...rows.length).map { |x| rows.reverse.map { |row| row[x, 1].to_s }.join }.join("\n")
    end

    BUN = <<~ART
      ...YYYYYY...
      ..YYYYYYYY..
      .YYYYYYYYYY.
      YYYWWYYWWYYY
      YYYWKYYWKYYY
      YYYYYYYYYYYY
      YRRYYYYYYRRY
      YYYKYYYYKYYY
      OYYYKKKKYYYO
      .OYYYYYYYYO.
      ..OOYYYYOO..
      ...OOOOOO...
    ART
    ROLL = [
      SpinTop::Sprite.new(BUN, PALETTE),
      SpinTop::Sprite.new(turned(BUN), PALETTE),
      SpinTop::Sprite.new(turned(turned(BUN)), PALETTE),
      SpinTop::Sprite.new(turned(turned(turned(BUN))), PALETTE)
    ].freeze

    HARE = SpinTop::Sprite.new(<<~ART, PALETTE)
      ..SS....SS..
      ..SP....PS..
      ..SP....PS..
      ..SSS..SSS..
      ..SSSSSSSS..
      .SSSSSSSSSS.
      .SSKSSSSKSS.
      .SSSSSSSSSS.
      .SPSSPPSSPS.
      ..SSSKKSSS..
      ...SSWWSS...
      ...SS..SS...
    ART
    WOLF = SpinTop::Sprite.new(<<~ART, PALETTE)
      .D........D.
      .DD......DD.
      .DGD....DGD.
      .GGGGGGGGGG.
      GGGGGGGGGGGG
      GGEEGGGGEEGG
      GGEKGGGGKEGG
      GGGGWWWWGGGG
      .GGWWKKWWGG.
      ..GWWWWWWG..
      ..GGWKKWGG..
      ....GGGG....
    ART
    BEAR = SpinTop::Sprite.new(<<~ART, PALETTE)
      .BB......BB.
      BLLB....BLLB
      BLBBBBBBBBLB
      .BBBBBBBBBB.
      BBBBBBBBBBBB
      BBWKBBBBKWBB
      BBBBBBBBBBBB
      BBBLLLLLLBBB
      BBBLLKKLLBBB
      .BBLLLLLLBB.
      ..BBLKKLBB..
      ...BBBBBB...
    ART
    FOX = SpinTop::Sprite.new(<<~ART, PALETTE)
      F..........F
      FF........FF
      FKF......FKF
      FFFFFFFFFFFF
      FFFFFFFFFFFF
      FFKFFFFFFKFF
      FWWFFFFFFWWF
      FWWWFFFFWWWF
      .WWWWFFWWWW.
      ..WWWWWWWW..
      ...WWKKWW...
      ....WWWW....
    ART
    # In the order of Animal's kinds.
    ANIMALS = [HARE, WOLF, BEAR, FOX].freeze
    NAMES = ["HARE", "WOLF", "BEAR", "FOX"].freeze

    EYES = SpinTop::Sprite.new(<<~ART, PALETTE)
      ............
      ............
      ............
      ............
      ..WWW..WWW..
      ..WKW..WKW..
      ..WWW..WWW..
    ART
    TREE = SpinTop::Sprite.new(<<~ART, PALETTE)
      NNNNNNNNNNNN
      NNNMMNNNNNMN
      NNMMMMNNNMMN
      NMMHMMMNNNNN
      NMMMMMMNNNNN
      NNMMMMNNMMNN
      NNNNNNNMMMMN
      NMNNNNMMHMMM
      MMMNNNMMMMMM
      NMNNNNNMMMMN
      NNNNMNNNNNNN
      NNNMMMNNNNNN
    ART
    HONEY = SpinTop::Sprite.new(<<~ART, PALETTE)
      .CCCCCC.
      ..AAAA..
      .CAAAAC.
      CCAEECCC
      CCCAECCC
      CCCACCCC
      .CCCCCC.
      ..CCCC..
    ART

    CRUMBS = [
      SpinTop::Sound.new(:triangle, from: 520, to: 620, ms: 45, volume: 35),
      SpinTop::Sound.new(:triangle, from: 390, to: 470, ms: 45, volume: 35)
    ].freeze
    SWEET = SpinTop::Sound.new(:square, from: 220, to: 660, ms: 300, volume: 20)
    BEAT = SpinTop::Sound.new(:square, from: 300, to: 1200, ms: 220, volume: 25)
    CAUGHT = SpinTop::Sound.new(:square, from: 600, to: 80, ms: 800, volume: 25)
    CRUNCH = SpinTop::Sound.new(:noise, from: 6000, to: 900, ms: 250, volume: 25)
    TUNE = [392, 440, 494, 587, 494, 587, 784].map { |pitch| SpinTop::Sound.new(:triangle, from: pitch, ms: 120, volume: 35) }.freeze

    # Kolobok in three dimensions, for the title.
    BALL = SpinTop::Mesh.new
                        .ball(0, 0, 0, 1.0, 0xF2B544, rings: 14)
                        .ball(-0.34, 0.25, 0.86, 0.17, 0xFFFFFF, rings: 6)
                        .ball(0.34, 0.25, 0.86, 0.17, 0xFFFFFF, rings: 6)
                        .ball(-0.32, 0.24, 0.99, 0.08, 0x2A1608, rings: 5)
                        .ball(0.32, 0.24, 0.99, 0.08, 0x2A1608, rings: 5)
                        .ball(-0.58, -0.12, 0.76, 0.14, 0xE8743B, rings: 5)
                        .ball(0.58, -0.12, 0.76, 0.14, 0xE8743B, rings: 5)
                        .ball(0, 0.03, 1.0, 0.09, 0xC77F2A, rings: 5)
                        .box(0, -0.34, 0.93, 0.44, 0.07, 0.1, 0x2A1608)
                        .box(-0.24, -0.29, 0.92, 0.07, 0.12, 0.1, 0x2A1608)
                        .box(0.24, -0.29, 0.92, 0.07, 0.12, 0.1, 0x2A1608)

    # Flat land in tiles: the iOS simulator loses triangles that reach far outside the screen.
    def self.land(height, front, depth, rows, color)
      mesh = SpinTop::Mesh.new
      rows.times do |row|
        z = front - row * depth
        10.times do |column|
          x = column * 6 - 30
          mesh.quad(x, height, z, x + 6, height, z, x + 6, height, z - depth, x, height, z - depth, color)
        end
      end
      mesh
    end

    GROUND = land(0, 6, 6, 6, 0x3E8F4C)
    PATH = land(0.01, 1.4, 2.6, 1, 0xB98B56)

    # A fir: three pyramids on a trunk.
    def self.fir
      mesh = SpinTop::Mesh.new.box(0, 0.25, 0, 0.3, 0.5, 0.3, 0x6B4423)
      3.times do |layer|
        wide = 1.0 - layer * 0.25
        low = 0.5 + layer * 0.7
        top = low + 1.1
        color = [0x17452A, 0x1D5734, 0x23663A][layer]
        mesh.triangle(-wide, low, wide, wide, low, wide, 0, top, 0, color)
        mesh.triangle(wide, low, wide, wide, low, -wide, 0, top, 0, color)
        mesh.triangle(wide, low, -wide, -wide, low, -wide, 0, top, 0, color)
        mesh.triangle(-wide, low, -wide, -wide, low, wide, 0, top, 0, color)
      end
      mesh
    end
    FIR = fir
  end
end
