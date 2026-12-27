# frozen_string_literal: true

module SpinTop
  # A short tone, which can slide from one pitch to another.
  class Sound
    FIELDS = 6

    @queue = []

    # What was asked for since the last frame: wave, from, to, ms, volume, delay for each tone.
    def self.queue = @queue

    # wave is :square, :triangle or :noise. Pitches are in hertz, volume from 0 to 100.
    def initialize(wave, from:, ms:, to: 0, volume: 30)
      @wave = number(wave)
      @from = from
      @to = to == 0 ? from : to
      @ms = ms
      @volume = volume
    end

    # Plays the tone, after a delay in milliseconds.
    def play(delay: 0)
      queue = Sound.queue
      queue << @wave
      queue << @from
      queue << @to
      queue << @ms
      queue << @volume
      queue << delay
    end

    private

    def number(wave)
      case wave
      when :square then 0
      when :triangle then 1
      when :noise then 2
      else raise ArgumentError, "No such wave: #{wave}"
      end
    end
  end
end
