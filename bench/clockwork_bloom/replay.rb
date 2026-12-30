require "spin_top"
require_relative "../../examples/clockwork_bloom/game"

module ClockworkBloom
  # Versioned winning replay and verifier for headless benchmarking.
  module Replay
    VERSION = 1
    SAMPLE_INTERVAL = 30
    MUTATION_FRAME = 180

    EXPECTED_FRAMES = 4196
    EXPECTED_VICTORY_FRAME = 4195
    EXPECTED_SCORE = 20_175
    EXPECTED_GRAZE = 203
    EXPECTED_CHECKSUM = 10_349_964
    EXPECTED_PHASE_FRAMES = [[2, 564], [3, 1825], [4, 2909]].freeze

    # Run-length encoded [count, held_mask, pressed_mask] triples for a full victory.
    INPUTS = <<~RLE
      1 0 64 166 0 0 1 38 0 1 34 0 23 2 0 11 37 0 7 9 0 2 5 0 2 9 0 2 5 0
      2 9 0 2 5 0 2 9 0 2 4 0 1 8 0 27 2 0 10 37 0 7 9 0 2 4 0 3 9 0
      2 4 0 2 9 0 2 5 0 2 9 0 3 5 0 1 8 0 3 1 0 38 2 0 44 1 0 138 2 0
      1 5 0 3 9 0 3 5 0 3 9 0 3 5 0 3 9 0 3 5 0 3 9 0 3 5 0 2 10 0
      4 1 0 29 2 0 4 8 0 2 5 0 4 8 0 2 5 0 4 9 0 2 5 0 4 9 0 4 5 0
      1 9 0 1 40 0 1 0 0 11 2 0 4 5 0 1 9 0 12 1 0 18 6 0 13 1 0 3 4 0
      3 10 0 2 4 0 1 9 0 9 0 0 4 8 0 5 0 0 3 8 0 2 36 0 1 5 0 2 10 0
      2 5 0 9 8 0 2 6 0 3 8 0 2 5 0 1 8 0 1 10 0 4 38 0 1 9 0 2 33 0
      2 6 0 4 1 0 4 8 0 3 6 0 2 10 0 2 5 0 6 2 0 7 5 0 3 9 0 4 4 0
      4 1 0 5 4 0 2 10 0 3 4 0 3 10 0 2 6 0 1 38 0 1 34 0 20 2 0 2 1 0
      8 2 0 1 9 0 2 8 0 2 5 0 3 8 0 2 5 0 4 8 0 1 36 0 3 2 0 4 10 0
      2 1 0 3 8 0 4 37 0 6 9 0 2 5 0 3 9 0 1 5 0 10 1 0 4 6 0 2 10 0
      3 6 0 4 1 0 1 6 0 2 4 0 3 10 0 1 5 0 3 0 0 3 1 0 10 4 0 2 10 0
      2 4 0 5 2 0 1 4 0 1 38 0 19 2 0 1 1 0 9 2 0 5 8 0 18 1 0 8 8 0
      17 2 0 1 9 0 1 2 0 2 36 0 1 9 0 4 37 0 2 4 0 5 9 0 6 5 0 2 9 0
      1 4 0 2 5 0 23 2 0 10 1 0 5 4 0 2 8 0 8 5 0 3 8 0 2 5 0 4 8 0
      2 4 0 1 8 0 2 42 0 6 2 0 4 6 0 10 1 0 6 8 0 2 9 0 2 10 0 1 2 0
      3 38 0 2 4 0 14 41 0 1 8 0 9 2 0 1 4 0 11 6 0 6 1 0 2 8 0 8 4 0
      2 9 0 1 5 0 1 34 0 1 6 0 11 2 0 1 8 0 2 5 0 2 10 0 1 1 0 16 2 0
      10 8 0 18 1 0 1 10 0 1 34 0 11 2 0 1 41 0 6 2 0 5 5 0 7 9 0 3 4 0
      2 9 0 2 4 0 1 5 0 7 1 0 3 4 0 3 10 0 9 37 0 2 5 0 1 6 0 8 2 0
      2 40 0 3 9 0 6 4 0 4 9 0 2 5 0 4 10 0 2 5 0 1 9 0 1 34 0 6 36 0
      3 1 0 14 8 0 9 2 0 3 8 0 8 1 0 6 2 0 1 4 0 2 38 0 22 34 0 5 40 0
      15 1 0 20 5 0 1 1 0 15 2 0 8 9 0 5 2 0 3 9 0 7 34 0 5 9 0 3 2 0
      3 37 0 2 4 0 10 40 0 2 4 0 1 8 0 2 4 0 1 8 0 10 36 0 1 5 0 2 8 0
      2 4 0 3 10 0 3 1 0 10 4 0 2 10 0 6 4 0 1 8 0 2 41 0 29 2 0 14 1 0
      5 8 0 3 5 0 11 8 0 2 1 0 16 2 0 1 9 0 3 38 0 3 5 0 3 8 0 11 1 0
      15 5 0 11 2 0 4 4 0 7 1 0 3 10 0 3 6 0 5 10 0 1 5 0 1 41 0 6 9 0
      2 6 0 3 42 0 7 37 0 11 8 0 2 6 0 3 8 0 4 6 0 1 40 0 1 34 0 17 2 0
      17 1 0 1 9 0 6 4 0 2 1 0 3 4 0 5 2 0 4 4 0 3 9 0 1 4 0 1 36 0
      19 2 0 2 40 0 5 1 0 11 8 0 2 5 0 3 8 0 2 5 0 2 8 0 1 1 0 2 5 0
      1 8 0 7 1 0 2 8 0 2 4 0 2 8 0 2 6 0 3 40 0 1 5 0 5 40 0 1 9 0
      1 6 0 3 0 0 14 4 0 2 40 0 4 6 0 4 1 0 3 4 0 2 10 0 3 5 0 17 2 0
      19 1 0 13 10 0 7 1 0 2 10 0 3 8 0 1 42 0 6 2 0 1 41 0 1 2 0 1 34 0
      11 38 0 2 9 0 1 0 0 1 34 0 2 2 0 1 42 0 1 36 0 6 5 0 4 8 0 2 1 0
      1 38 0 8 2 0 1 5 0 1 34 0 1 2 0 1 34 0 1 2 0 3 8 0 14 1 0 6 4 0
      5 6 0 1 34 0 6 9 0 1 5 0 1 36 0 2 4 0 2 1 0 3 4 0 1 40 0 10 41 0
      8 9 0 11 2 0 2 8 0 29 34 0 3 6 0 5 5 0 2 9 0 1 34 0 1 2 0 1 6 0
      3 2 0 1 40 0 1 4 0 1 37 0 6 4 0 1 9 0 1 41 0 1 1 0 1 4 0 1 34 0
      2 2 0 1 8 0 1 5 0 1 36 0 2 6 0 3 4 0 2 10 0 5 5 0 1 9 0 1 40 0
      10 38 0 2 8 0 16 1 0 3 8 0 17 9 0 2 10 0 23 2 0 1 9 0 4 36 0 1 8 0
      1 40 0 7 2 0 3 4 0 1 9 0 1 1 0 1 4 0 1 34 0 4 6 0 3 5 0 1 6 0
      1 9 0 3 37 0 1 9 0 6 2 0 1 1 0 1 6 0 8 10 0 7 1 0 4 4 0 2 40 0
      8 1 0 4 5 0 1 10 0 6 33 0 6 10 0 4 8 0 6 1 0 3 10 0 11 2 0 1 8 0
      10 38 0 2 9 0 1 5 0 8 1 0 2 8 0 5 1 0 3 6 0 6 5 0 13 34 0 4 4 0
      2 38 0 6 2 0 1 36 0 11 42 0 2 5 0 1 0 0 1 34 0 6 9 0 4 4 0 3 1 0
      1 10 0 25 2 0 19 1 0 1 10 0 6 8 0 1 1 0 3 8 0 3 6 0 2 10 0 1 5 0
      7 33 0 6 6 0 4 4 0 28 2 0 16 1 0 3 4 0 9 9 0 7 2 0 1 9 0 7 33 0
      1 10 0 3 8 0 10 2 0 1 9 0 21 34 0 2 38 0 1 4 0 6 5 0 2 8 0 1 38 0
      2 2 0 4 6 0 1 4 0 6 5 0 2 8 0 1 38 0 2 2 0 4 6 0 1 4 0 7 5 0
      2 8 0 13 1 0 3 10 0 1 1 0 5 8 0 10 0 0 7 8 0 3 6 0 7 9 0 1 10 0
      6 2 0 1 40 0 1 34 0 11 38 0 2 9 0 1 0 0 1 36 0 8 1 0 3 8 0 3 6 0
      5 40 0 2 4 0 2 1 0 6 4 0 10 2 0 2 4 0 9 42 0 8 5 0 2 9 0 2 40 0
      7 1 0 4 5 0 6 2 0 1 8 0 4 1 0 6 8 0 11 2 0 2 9 0 16 34 0 2 5 0
      7 9 0 4 6 0 1 9 0 1 34 0 6 5 0 4 8 0 8 1 0 2 6 0 2 8 0 2 36 0
      3 8 0 1 4 0 2 8 0 1 4 0 2 8 0 2 4 0 1 8 0 1 34 0 5 2 0 2 8 0
      17 2 0 1 1 0 5 4 0 2 9 0 6 5 0 8 9 0 4 4 0 2 1 0 11 4 0 2 9 0
      2 4 0 5 1 0 10 2 0 3 9 0 1 5 0 7 40 0 1 5 0 4 1 0 4 8 0 2 6 0
      4 8 0 2 36 0 3 8 0 2 37 0 3 10 0 2 5 0 11 40 0 2 4 0 2 8 0 3 36 0
      2 8 0 2 4 0 1 8 0 9 0 0 4 4 0 7 0 0 4 4 0 3 41 0 4 6 0 3 9 0
      7 4 0 1 5 0 4 2 0 2 5 0 8 33 0 1 6 0 12 34 0 4 9 0 2 5 0 2 8 0
      1 42 0 2 6 0 2 41 0 3 37 0 4 8 0 4 41 0 3 4 0 12 8 0 2 6 0 2 8 0
      2 36 0 2 8 0 2 4 0 3 8 0 1 4 0 1 1 0 1 6 0 2 42 0 2 38 0 15 34 0
      1 10 0 14 2 0 17 4 0 7 1 0 1 9 0 3 4 0 9 1 0 3 8 0 2 36 0 2 8 0
      8 0 0 1 1 0 9 10 0 2 8 0 2 5 0 6 9 0 2 36 0 1 8 0 6 42 0 4 1 0
      3 10 0 1 4 0 18 0 0 4 4 0 1 8 0 3 36 0 23 34 0 15 5 0 3 4 0 2 9 0
      1 4 0 7 0 0 3 8 0 1 4 0 6 0 0 5 8 0 1 4 0 2 8 0 2 36 0 3 8 0
      4 0 0 3 8 0 6 0 0 4 8 0 1 4 0 8 0 0 3 8 0 2 4 0 2 8 0 3 36 0
      1 1 0 8 2 0 1 4 0 1 37 0 2 34 0 2 2 0 2 34 0 12 42 0 5 9 0 1 4 0
      9 0 0 21 5 0 2 40 0 9 6 0 4 9 0 1 4 0 16 0 0 11 8 0 5 0 0 1 8 0
      3 1 0 3 10 0 5 38 0 2 9 0 4 2 0 4 5 0 2 8 0 3 4 0 1 8 0 2 4 0
      1 8 0 2 4 0 2 40 0 3 4 0 4 0 0 3 4 0 1 9 0 7 38 0 4 2 0 4 40 0
      5 41 0 6 5 0 3 4 0 5 5 0 8 42 0 4 1 0 8 10 0 1 9 0 1 4 0 8 40 0
      5 0 0 2 8 0 3 9 0 4 2 0 2 8 0 8 1 0 3 10 0 3 6 0 3 10 0 2 4 0
      2 33 0 1 5 0 2 10 0 2 4 0 5 40 0 4 4 0 1 36 0 2 9 0 8 2 0 2 5 0
      3 10 0 2 4 0 3 10 0 14 5 0 4 2 0 1 4 0 7 6 0 9 1 0 4 8 0 7 0 0
      5 8 0 1 4 0 3 8 0 1 4 0 2 8 0 2 36 0 2 8 0 2 1 0 2 10 0 10 2 0
      2 8 0 4 2 0 1 8 0 3 34 0 3 2 0 2 4 0 1 9 0 1 41 0 10 38 0 1 8 0
      18 1 0 7 4 0 23 2 0 2 9 0 7 4 0 8 1 0 4 8 0 11 1 0 10 8 0 2 6 0
      4 8 0 2 4 0 3 10 0 2 4 0 2 8 0 13 0 0 3 4 0 2 8 0 3 4 0 3 40 0
      3 4 0 2 9 0 5 4 0 3 2 0 5 5 0 5 2 0 5 5 0 2 40 0 2 4 0 2 10 0
      2 5 0 2 8 0 3 4 0 11 1 0 4 10 0 1 9 0 3 6 0 4 10 0 4 33 0 2 1 0
      6 8 0 2 6 0 4 8 0 2 6 0 3 8 0 2 6 0 3 10 0 2 1 0 17 2 0 1 41 0
      10 33 0 8 1 0 6 4 0 2 10 0 5 5 0 3 2 0 2 4 0 1 5 0 1 37 0 1 2 0
      2 34 0 2 2 0 2 34 0 2 2 0 2 34 0 2 2 0 1 41 0 4 2 0 1 38 0 2 2 0
      2 34 0 3 40 0 1 6 0 1 38 0 2 8 0 2 4 0 2 37 0 3 4 0 2 41 0 14 1 0
      7 8 0
    RLE

    def self.expand(raw = INPUTS)
      tokens = raw.split
      frames = []
      index = 0
      while index < tokens.length
        append_run(frames, tokens[index].to_i, tokens[index + 1].to_i, tokens[index + 2].to_i)
        index += 3
      end
      frames
    end

    def self.append_run(frames, count, held, pressed)
      step = 0
      while step < count
        frames << held
        frames << pressed
        step += 1
      end
    end

    def self.mutate(frames)
      mutated = frames.dup
      step = 0
      while step < 12
        offset = (MUTATION_FRAME + step) * 2
        mutated[offset] = mutated[offset] ^ SpinTop::Input::LEFT
        step += 1
      end
      mutated
    end

    # Runs one full fight without checksum work, returning completed frames.
    def self.run_timed(game, play, frames)
      game.reset
      index = 0
      total = frames.length
      while index < total
        play.frame(1, frames[index], frames[index + 1])
        SpinTop::Sound.queue.clear
        index += 2
      end
      total / 2
    end

    # Runs one full fight and computes the sampled draw-command checksum.
    def self.verify(game, play, frames)
      game.reset
      checksum = 7
      total = frames.length / 2
      frame = 0
      while frame < total
        play.frame(1, frames[frame * 2], frames[frame * 2 + 1])
        SpinTop::Sound.queue.clear
        checksum = (checksum * 31 + play.screen.checksum) & 0xFFFFFF if frame % SAMPLE_INTERVAL == 0 || frame == total - 1
        frame += 1
      end
      summary(game, total, checksum)
    end

    def self.summary(game, total, checksum)
      world = game.world
      {
        scene: game.scene,
        frames: total,
        victory_frame: world.victory_frame,
        phase_frames: world.phase_frames,
        score: world.score,
        graze: world.graze,
        checksum:
      }
    end

    def self.mismatches(result)
      diffs = []
      check_field(diffs, "scene", :won, result[:scene])
      check_field(diffs, "frames", EXPECTED_FRAMES, result[:frames])
      check_field(diffs, "victory_frame", EXPECTED_VICTORY_FRAME, result[:victory_frame])
      check_field(diffs, "phase_frames", EXPECTED_PHASE_FRAMES, result[:phase_frames])
      check_field(diffs, "score", EXPECTED_SCORE, result[:score])
      check_field(diffs, "graze", EXPECTED_GRAZE, result[:graze])
      check_field(diffs, "checksum", EXPECTED_CHECKSUM, result[:checksum])
      diffs
    end

    def self.check_field(diffs, name, expected, actual)
      diffs << "#{name}: expected #{expected.inspect}, got #{actual.inspect}" unless actual == expected
    end

    private_class_method :append_run, :summary, :check_field
  end
end
