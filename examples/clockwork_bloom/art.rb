# frozen_string_literal: true

require "spin_top"

module ClockworkBloom
  # Pixel art sprites for Clockwork Bloom.
  module Art
    PALETTE = {
      "B" => 0xC89844,
      "D" => 0x7A5420,
      "G" => 0xFFE28A,
      "C" => 0xE84855,
      "R" => 0x9E2030,
      "W" => 0xFFFFFF,
      "S" => 0x5CC8FF,
      "T" => 0x1E6CA8,
      "K" => 0x181425
    }.freeze

    BUD = SpinTop::Sprite.new(<<~ART, PALETTE)
      ....DDDD....
      ..DDBBBBDD..
      .DBBGGGGBBD.
      .DBBCCCCBBD.
      DBBCRWWRCBBD
      DBBCWWWWCBBD
      DBBCWWWWCBBD
      DBBCRWWRCBBD
      .DBBCCCCBBD.
      .DBBGGGGBBD.
      ..DDBBBBDD..
      ....DDDD....
    ART

    PLAYER = SpinTop::Sprite.new(<<~ART, PALETTE)
      ....WW....
      ...WSSW...
      ...WSSW...
      ..WSWWSW..
      .TSSWWSST.
      TTSSSSSSTT
      T.TTWWTT.T
      ..T....T..
    ART

    HITBOX = SpinTop::Sprite.new(<<~ART, PALETTE)
      .CC.
      CWWC
      CWWC
      .CC.
    ART

    BULLET_SPIRAL = SpinTop::Sprite.new(<<~ART, PALETTE)
      .GG.
      GWWG
      GWWG
      .GG.
    ART
  end
end
