# frozen_string_literal: true

require "spin_top"

module ClockworkBloom
  # Original pixel art sprites and synthesized sound cues for Clockwork Bloom.
  module Art
    PALETTE = {
      "B" => 0xC89844, # antique brass
      "L" => 0xF2D17B, # bright gold
      "D" => 0x6E4A1C, # dark bronze
      "N" => 0x3D2812, # shadow bronze
      "C" => 0xE83B52, # crimson petal
      "M" => 0x991C36, # deep ruby
      "P" => 0xFF8FA3, # rose highlight
      "W" => 0xFFFFFF, # pure white core
      "S" => 0x5AD2FF, # cyan player / sapphire wave
      "A" => 0x2084C6, # azure trim
      "T" => 0x164A78, # deep teal shadow
      "O" => 0xFF9F38, # tangerine gear wave
      "Y" => 0xFFE866, # bright amber
      "V" => 0xB86BFF  # violet charge tint
    }.freeze

    # Closed mechanical bud (18x18)
    BUD = SpinTop::Sprite.new(<<~ART, PALETTE)
      ......DDDDDD......
      ....DDBLLLLBDD....
      ...DBLLBBBBLLBD...
      ..DBLBBCCCCBBLBD..
      .DBBBCCMMMMCCBBBD.
      .DBBCMMPWWPMMCBBD.
      DBBBCMPWWWWPMCBBD.
      DBLBCMWWWWWWMCBLBD
      DBLBCMWWWWWWMCBLBD
      DBBBCMPWWWWPMCBBD.
      .DBBCMMPWWPMMCBBD.
      .DBBBCCMMMMCCBBBD.
      ..DBLBBCCCCBBLBD..
      ...DBLLBBBBLLBD...
      ....DDBLLLLBDD....
      ......DDDDDD......
    ART

    # Cracked calyx in phases 2-3 (16x16)
    CALYX = SpinTop::Sprite.new(<<~ART, PALETTE)
      .....DDLLDD.....
      ...DDBBBBBBBDD..
      ..DBBMMCCCCMMBBD
      .DBBMCCPPPPCCMBD
      .DBMCPWLLLLWPCMD
      DBBMCPWLWWLWPCMB
      DLBMCPWWWWWWPCML
      DLBMCPWWWWWWPCML
      DBBMCPWLWWLWPCMB
      .DBMCPWLLLLWPCMD
      .DBBMCCPPPPCCMBD
      ..DBBMMCCCCMMBBD
      ...DDBBBBBBBDD..
      .....DDLLDD.....
    ART

    # Exposed clockwork core in phase 4 (idle vs pulsing)
    CORE_IDLE = SpinTop::Sprite.new(<<~ART, PALETTE)
      ....DDDDDD....
      ..DDBBBBBBD...
      .DBBMMCCMMBBD.
      .DBMCPPPPCMBD.
      DBMCPWWWWPCMBD
      DBMPWWWWWWPMBD
      DBMPWWWWWWPMBD
      DBMCPWWWWPCMBD
      .DBMCPPPPCMBD.
      .DBBMMCCMMBBD.
      ..DDBBBBBBD...
      ....DDDDDD....
    ART

    CORE_PULSE = SpinTop::Sprite.new(<<~ART, PALETTE)
      ....LLLLLL....
      ..LLPPPPPPPL..
      .LPWWWWWWWWPL.
      .LPWWWWWWWWPL.
      LPWWWWWWWWWWPL
      LPWWWWWWWWWWPL
      LPWWWWWWWWWWPL
      LPWWWWWWWWWWPL
      .LPWWWWWWWWPL.
      .LPWWWWWWWWPL.
      ..LLPPPPPPPL..
      ....LLLLLL....
    ART

    # Articulated brass-and-crimson mechanical petal (10x10)
    PETAL = SpinTop::Sprite.new(<<~ART, PALETTE)
      ...DDDD...
      ..DBLLBD..
      .DBLCCBLD.
      DBLCWWCLBD
      DBLCWWCLBD
      DBLMCCMLBD
      .DBMMMMBD.
      ..DBBBBD..
      ...DDDD...
    ART

    # Telegraphing petal highlighted right before firing aimed volleys
    PETAL_CHARGED = SpinTop::Sprite.new(<<~ART, PALETTE)
      ...LLLL...
      ..LPPPPL..
      .LPWWWWPL.
      LPWWWWWWPL
      LPWWWWWWPL
      LPPWWWWPPL
      .LPPPPPPL.
      ..LLLLLL..
      ...LLLL...
    ART

    # Clockwork cog tooth for dual rotating rings (no white core so bullets stay distinct)
    COG_OUTER = SpinTop::Sprite.new(<<~ART, PALETTE)
      ..TT..
      .TAAT.
      TASSAT
      TASSAT
      .TAAT.
      ..TT..
    ART

    COG_INNER = SpinTop::Sprite.new(<<~ART, PALETTE)
      ..NN..
      .NDDB.
      NDBBBN
      NDBBBN
      .NDDB.
      ..NN..
    ART

    # Player clockwork interceptor craft (13x13)
    PLAYER = SpinTop::Sprite.new(<<~ART, PALETTE)
      ......W......
      .....WSW.....
      .....WSW.....
      ....WSSSW....
      ...ASSSSSA...
      ..AASWWWSAA..
      .TAASWWWSAA.T
      TTAAASSSAAATT
      TT.TASSAST.TT
      T..T.ASA.T..T
      .....T.T.....
    ART

    # Always-visible high-contrast player hitbox core (5x5)
    HITBOX = SpinTop::Sprite.new(<<~ART, PALETTE)
      ..C..
      .CWC.
      CWWWC
      .CWC.
      ..C..
    ART

    # Distinct enemy bullets per pattern
    BULLET_SPIRAL = SpinTop::Sprite.new(<<~ART, PALETTE)
      ..BB..
      .BYYB.
      BYWWYB
      BYWWYB
      .BYYB.
      ..BB..
    ART

    BULLET_AIMED = SpinTop::Sprite.new(<<~ART, PALETTE)
      ..CC..
      .CPPC.
      CPWWPC
      CPWWPC
      .CPPC.
      ..CC..
    ART

    BULLET_WAVE_CW = SpinTop::Sprite.new(<<~ART, PALETTE)
      ..AA..
      .ASSA.
      ASWWSA
      ASWWSA
      .ASSA.
      ..AA..
    ART

    BULLET_WAVE_CCW = SpinTop::Sprite.new(<<~ART, PALETTE)
      ..OO..
      .OYYO.
      OYWWYO
      OYWWYO
      .OYYO.
      ..OO..
    ART

    BULLET_CORE = SpinTop::Sprite.new(<<~ART, PALETTE)
      ..CCCC..
      .CPPPPC.
      CPWWWWPC
      CPWWWWPC
      CPWWWWPC
      CPWWWWPC
      .CPPPPC.
      ..CCCC..
    ART

    BULLETS = {
      spiral: BULLET_SPIRAL,
      aimed: BULLET_AIMED,
      wave_cw: BULLET_WAVE_CW,
      wave_ccw: BULLET_WAVE_CCW,
      core: BULLET_CORE
    }.freeze

    SOUND_GRAZE = SpinTop::Sound.new(:triangle, from: 980, to: 1320, ms: 25, volume: 18)
    SOUND_PHASE = SpinTop::Sound.new(:square, from: 260, to: 680, ms: 180, volume: 24)
    SOUND_HIT = SpinTop::Sound.new(:noise, from: 1800, to: 260, ms: 160, volume: 28)
    SOUND_WIN = [440, 554, 659, 880].map { |hz| SpinTop::Sound.new(:triangle, from: hz, ms: 110, volume: 28) }.freeze
  end
end
