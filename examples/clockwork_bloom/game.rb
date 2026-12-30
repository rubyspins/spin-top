# frozen_string_literal: true

require "spin_top"
require_relative "art"
require_relative "renderer"
require_relative "world"

module ClockworkBloom
  # Playable SpinTop game driving ClockworkBloom::World and Renderer.
  class Game < SpinTop::Game
    WIDTH = World::WIDTH
    HEIGHT = World::HEIGHT
    RESTART_DELAY = 20

    attr_reader :world, :scene

    def initialize
      @world = World.new
      @renderer = Renderer.new(WIDTH, HEIGHT)
      @best = 0
      reset
    end

    def reset
      @world.reset
      @scene = :title
      @scene_time = 0
    end

    def start_fight
      @world.reset
      @scene = :play
      @scene_time = 0
    end

    def update(input)
      @scene_time += 1
      case @scene
      when :title then start_fight if start_pressed?(input)
      when :play then step_play(input)
      else start_fight if @scene_time > RESTART_DELAY && start_pressed?(input)
      end
    end

    def draw(screen) = @renderer.draw(screen, @world, @scene, @best)

    private

    def start_pressed?(input) = input.pressed?(:start) || input.pressed?(:a)

    def step_play(input)
      prev_graze = @world.graze
      prev_hits = @world.hits
      prev_phase = @world.boss.phase
      @world.step(input)
      play_cues(prev_graze, prev_hits, prev_phase)
      finish(:won) if @world.won?
      finish(:lost) if @world.lost?
    end

    def play_cues(prev_graze, prev_hits, prev_phase)
      Art::SOUND_GRAZE.play if @world.graze > prev_graze
      Art::SOUND_HIT.play if @world.hits > prev_hits
      Art::SOUND_PHASE.play if @world.boss.phase > prev_phase
    end

    def finish(next_scene)
      Art::SOUND_WIN.each_with_index { |sound, idx| sound.play(delay: idx * 90) } if next_scene == :won
      @best = @world.score if @world.score > @best
      @scene = next_scene
      @scene_time = 0
    end
  end
end
