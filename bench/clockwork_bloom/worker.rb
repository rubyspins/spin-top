require_relative "replay"

module ClockworkBloom
  # Single-runtime headless verifier and timer compiled by Spinel or run on CRuby.
  module Worker
    DEFAULT_WARMUP = 1
    DEFAULT_RUNS = 5

    def self.run(argv)
      mode = argv[0] || "verify"
      case mode
      when "verify" then run_verify(Replay.expand)
      when "verify-mutate" then run_mutate(Replay.expand)
      when "bench" then run_bench(parse_positive(argv[1], DEFAULT_WARMUP), parse_positive(argv[2], DEFAULT_RUNS))
      else
        warn "Unknown mode: #{mode} (expected verify, verify-mutate, or bench)"
        exit 2
      end
    end

    def self.run_verify(frames)
      game = Game.new
      play = SpinTop::Loop.new(game, Game::WIDTH, Game::HEIGHT)
      result = Replay.verify(game, play, frames)
      diffs = Replay.mismatches(result)
      print_runtime("verify")
      print_result(result)
      puts "status=#{diffs.empty? ? "ok" : "mismatch"}"
      diffs.each { |diff| puts "mismatch=#{diff}" }
      exit 1 unless diffs.empty?
    end

    def self.run_mutate(frames)
      game = Game.new
      play = SpinTop::Loop.new(game, Game::WIDTH, Game::HEIGHT)
      result = Replay.verify(game, play, Replay.mutate(frames))
      diffs = Replay.mismatches(result)
      print_runtime("verify-mutate")
      print_result(result)
      puts "status=#{diffs.empty? ? "unexpected_match" : "diverged"}"
      puts "mismatch_count=#{diffs.length}"
      exit 1 if diffs.empty?
    end

    def self.run_bench(warmup, runs)
      frames = Replay.expand
      game = Game.new
      play = SpinTop::Loop.new(game, Game::WIDTH, Game::HEIGHT)
      warmup.times { Replay.run_timed(game, play, frames) }
      samples = measure_runs(game, play, frames, runs)
      print_runtime("bench")
      puts "frames=#{frames.length / 2}"
      puts "warmup=#{warmup}"
      puts "runs=#{runs}"
      puts "fps=#{samples.map { |value| format("%.2f", value) }.join(",")}"
      puts format("median_fps=%.2f", median(samples))
    end

    def self.measure_runs(game, play, frames, runs)
      samples = []
      run_index = 0
      while run_index < runs
        started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
        completed = Replay.run_timed(game, play, frames)
        elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC) - started
        samples << completed / elapsed
        run_index += 1
      end
      samples
    end

    def self.median(values)
      sorted = values.sort
      mid = sorted.length / 2
      return sorted[mid] if sorted.length.odd?

      (sorted[mid - 1] + sorted[mid]) / 2.0
    end

    def self.yjit_state
      return "unavailable" unless defined?(RubyVM::YJIT)

      RubyVM::YJIT.enabled? ? "enabled" : "disabled"
    end

    def self.zjit_state
      return "unavailable" unless defined?(RubyVM::ZJIT)

      RubyVM::ZJIT.enabled? ? "enabled" : "disabled"
    end

    def self.runtime_description
      return RUBY_DESCRIPTION if defined?(RUBY_DESCRIPTION)

      RUBY_ENGINE.to_s
    end

    def self.print_runtime(mode)
      puts "mode=#{mode}"
      puts "ruby_engine=#{RUBY_ENGINE}"
      puts "ruby_description=#{runtime_description}"
      puts "yjit=#{yjit_state}"
      puts "zjit=#{zjit_state}"
      puts "replay_version=#{Replay::VERSION}"
    end

    def self.print_result(result)
      puts "scene=#{result[:scene]}"
      puts "frames=#{result[:frames]}"
      puts "victory_frame=#{result[:victory_frame]}"
      puts "phase_frames=#{result[:phase_frames].inspect}"
      puts "score=#{result[:score]}"
      puts "graze=#{result[:graze]}"
      puts "checksum=#{result[:checksum]}"
    end

    def self.parse_positive(raw, fallback)
      return fallback if raw.nil? || raw.empty?

      value = raw.to_i
      value > 0 ? value : fallback
    end

    private_class_method :measure_runs, :median, :yjit_state, :zjit_state, :runtime_description, :print_runtime, :print_result, :parse_positive
  end
end

ClockworkBloom::Worker.run(ARGV)
