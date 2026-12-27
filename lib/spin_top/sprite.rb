# frozen_string_literal: true

module SpinTop
  # A small picture written as text: one character for each pixel, named in a palette.
  # "." and " " are transparent.
  class Sprite
    CLEAR = -1

    @all = []

    # Every sprite made so far, in the order of their ids.
    def self.all = @all

    attr_reader :id, :width, :height, :pixels

    def initialize(art, palette)
      rows = art.split("\n")
      @height = rows.length
      @width = rows.map { |row| row.length }.max || 0
      raise ArgumentError, "A sprite needs at least one pixel" if @width == 0

      @pixels = Array.new(@width * @height, CLEAR)
      rows.each_with_index { |row, y| read(row, y, palette) }
      @id = Sprite.all.length
      Sprite.all << self
    end

    private

    def read(row, y, palette)
      row.each_char.with_index do |char, x|
        next if char == "." || char == " "

        color = palette[char]
        raise ArgumentError, "No color for #{char.inspect} in the palette" if color.nil?

        @pixels[y * @width + x] = color
      end
    end
  end
end
