# frozen_string_literal: true

require_relative "sprite"

module SpinTop
  # The built-in font: capitals, digits and some marks. Small letters are shown as capitals.
  module Font
    WIDTH = 6
    HEIGHT = 8
    FIRST = 33
    LAST = 90

    # Seven rows of five pixels for each character, two hexadecimal digits a row.
    GLYPHS = {
      "!" => "04040404040004", "%" => "18190204081303", "'" => "0C040800000000",
      "(" => "02040808080402", ")" => "08040202020408", "+" => "0004041F040400",
      "," => "000000000C0408", "-" => "0000001F000000", "." => "00000000000C0C",
      "/" => "00010204081000", ":" => "000C0C000C0C00", "?" => "0E110102040004",
      "0" => "0E11131519110E", "1" => "040C040404040E", "2" => "0E11010204081F",
      "3" => "1F02040201110E", "4" => "02060A121F0202", "5" => "1F101E0101110E",
      "6" => "0608101E11110E", "7" => "1F010204080808", "8" => "0E11110E11110E",
      "9" => "0E11110F01020C", "A" => "0E11111F111111", "B" => "1E11111E11111E",
      "C" => "0E11101010110E", "D" => "1E11111111111E", "E" => "1F10101E10101F",
      "F" => "1F10101E101010", "G" => "0E11101711110F", "H" => "1111111F111111",
      "I" => "0E04040404040E", "J" => "0702020202120C", "K" => "11121418141211",
      "L" => "1010101010101F", "M" => "111B1515111111", "N" => "11111915131111",
      "O" => "0E11111111110E", "P" => "1E11111E101010", "Q" => "0E11111115120D",
      "R" => "1E11111E141211", "S" => "0F10100E01011E", "T" => "1F040404040404",
      "U" => "1111111111110E", "V" => "11111111110A04", "W" => "1111111515150A",
      "X" => "11110A040A1111", "Y" => "1111110A040404", "Z" => "1F01020408101F"
    }.freeze

    def self.art(rows)
      lines = []
      7.times do |row|
        bits = rows[row * 2, 2].to_s.to_i(16)
        lines << (0..4).map { |x| bits[4 - x] == 1 ? "#" : "." }.join
      end
      lines.join("\n")
    end

    BLANK = Sprite.new(".", { "#" => 0xFFFFFF })
    SPRITES = (FIRST..LAST).map do |code|
      rows = GLYPHS[code.chr]
      rows ? Sprite.new(art(rows), { "#" => 0xFFFFFF }) : BLANK
    end

    # The sprite of a character, from its byte.
    def self.sprite(byte)
      byte -= 32 if byte >= 97 && byte <= 122
      byte >= FIRST && byte <= LAST ? SPRITES[byte - FIRST] : BLANK
    end
  end
end
