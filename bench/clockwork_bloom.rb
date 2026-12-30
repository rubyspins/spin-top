#!/usr/bin/env ruby
require "optparse"
require_relative "clockwork_bloom/runner"

options = {
  ruby_bin: ENV["RUBY_BIN"],
  fork_root: ENV["SPINEL_FORK_ROOT"] || ENV["SPINEL_ROOT"],
  upstream_root: ENV["SPINEL_UPSTREAM_ROOT"],
  warmup: 1,
  runs: 5,
  mode: :bench
}

OptionParser.new do |opts|
  opts.banner = "Usage: ruby bench/clockwork_bloom.rb [options]"
  opts.on("--ruby PATH", "CRuby binary to compare with JIT off, YJIT and ZJIT") { |v| options[:ruby_bin] = v }
  opts.on("--fork-root DIR", "rubyspins/spinel checkout (default: SPINEL_FORK_ROOT or SPINEL_ROOT)") { |v| options[:fork_root] = v }
  opts.on("--upstream-root DIR", "Upstream matz/spinel checkout (default: SPINEL_UPSTREAM_ROOT)") { |v| options[:upstream_root] = v }
  opts.on("--warmup N", Integer, "Warmup replays per runtime (default: 1)") { |v| options[:warmup] = v }
  opts.on("--runs N", Integer, "Timed replays per runtime for median FPS (default: 5)") { |v| options[:runs] = v }
  opts.on("--verify-only", "Verify replay correctness without timing") { options[:mode] = :verify_only }
end.parse!(ARGV)

FAILURE_STATUSES = %w[mismatch invalid failed].freeze
rows = ClockworkBloom::Runner.new(options).run
failed = rows.any? { |row| FAILURE_STATUSES.include?(row[:status]) }
exit 1 if failed
