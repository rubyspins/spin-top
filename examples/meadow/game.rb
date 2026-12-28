# frozen_string_literal: true

require_relative "hare"
require_relative "land"

module Meadow
  class Game < SpinTop::Game
    SPEED = 0.085
    JUMP = 0.19
    FALL = 0.009
    TALL = 0.9
    PICKED = SpinTop::Sound.new(:square, from: 660, to: 990, ms: 90)
    HOP = SpinTop::Sound.new(:triangle, from: 220, to: 420, ms: 90)

    attr_reader :hare, :found, :time

    def initialize
      @hare = SpinTop::Box.new(0, 3, 0, 0.5, TALL, 0.5)
      @left = Land::CARROTS.dup
      @found = 0
      @time = 0
      @fall = 0.0
      @turn = 0.0
      @doing = :idle
      @since = 0
      @stands = false
    end

    def update(input)
      @time += 1
      dx = (input.down?(:right) ? 1 : 0) - (input.down?(:left) ? 1 : 0)
      dz = (input.down?(:down) ? 1 : 0) - (input.down?(:up) ? 1 : 0)
      jump if input.pressed?(:a) && @stands
      go(dx, dz)
      act(if !@stands
            :jump
          elsif dx == 0 && dz == 0
            :idle
          else
            :run
          end)
      pick
    end

    def draw(screen)
      screen.clear(0x9AD6F0)
      screen.camera(@hare.x, @hare.y + 3.2, @hare.z + 6.5, @hare.x, @hare.y + 0.4, @hare.z)
      screen.mesh(Land::GROUND, 0, 0, 0)
      Land::BLOCKS.each_with_index { |box, index| screen.mesh(Land::STONES[index], box.x, box.y, box.z) }
      @left.each { |box| screen.mesh(Land::CARROT, box.x, box.y, box.z, turn_y: @time * 0.05) }
      screen.model(HARE, @hare.x, @hare.y - TALL / 2, @hare.z, clip: @doing, time: (@time - @since) / 60.0, once: @doing == :jump, turn_y: @turn)
      screen.text("CARROTS #{@found}/#{Land::CARROTS.length}", 8, 8)
      screen.centered("ALL FOUND!", 60, 0xFFE27A, scale: 3) if @left.empty?
    end

    private

    def jump
      @fall = JUMP
      @stands = false
      HOP.play
    end

    def go(dx, dz)
      pace = dx != 0 && dz != 0 ? SPEED * 0.7071 : SPEED
      @fall -= FALL
      @hare.move(dx * pace, @fall, dz * pace, Land::WALLS)
      @stands = @hare.hit_y < 0
      @fall = 0.0 if @hare.hit_y != 0
      land
      return if dx == 0 && dz == 0

      wanted = Math.atan2(dx, dz)
      @turn += Math.atan2(Math.sin(wanted - @turn), Math.cos(wanted - @turn)) * 0.25
    end

    # The hills are not boxes: ask the mesh how high it is here. Going downhill, the hare keeps its feet on it.
    def land
      ground = (Land::GROUND.height_at(@hare.x, @hare.z) || 0.0) + TALL / 2
      return if @hare.y > ground + (@fall <= 0 && @fall > -FALL * 3 ? 0.08 : 0.0)

      @hare.y = ground
      @fall = 0.0
      @stands = true
    end

    def act(what)
      return if what == @doing

      @doing = what
      @since = @time
    end

    def pick
      near = @left.find { |carrot| carrot.touches?(@hare) }
      return unless near

      @left.delete(near)
      @found += 1
      PICKED.play
    end
  end
end
