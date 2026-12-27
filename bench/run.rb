# frozen_string_literal: true

# Builds and runs the same work in each language that is installed, and prints a table.
# Usage: ruby bench/run.rb [times]
require "fileutils"
require_relative "../tool/spin_top_tool/spinel"

ROOT = File.expand_path("..", __dir__)
Dir.chdir(ROOT)
BUILD = "build/bench"
FileUtils.mkdir_p(BUILD)

spinel = SpinTopTool::Spinel.new.binary
BUILDS = {
  "Ruby, Spinel" => [spinel, "--strict-require", "-I", "lib", "bench/frame.rb", "-o", "#{BUILD}/spinel"],
  "Go" => ["go", "build", "-o", "#{BUILD}/go", "bench/frame.go"],
  "Rust" => ["rustc", "-O", "-o", "#{BUILD}/rust", "bench/frame.rs"]
}.freeze
COMMANDS = {
  "Rust" => ["#{BUILD}/rust"],
  "Go" => ["#{BUILD}/go"],
  "Ruby, Spinel" => ["#{BUILD}/spinel"],
  "Lua, LuaJIT" => ["luajit", "bench/frame.lua"],
  "Ruby, CRuby with YJIT" => ["ruby", "--yjit", "-Ilib", "bench/frame.rb"],
  "Python" => [ENV.fetch("PYTHON", "python3"), "bench/frame.py"],
  "Ruby, CRuby" => ["ruby", "-Ilib", "bench/frame.rb"]
}.freeze

def read(command)
  output, status = Open3.capture2(*command)
  raise "#{command.join(" ")} failed" unless status.success?

  output.lines.to_h { |line| [line.split.first, line.split.drop(1).map(&:to_f)] }
end

commands = COMMANDS.select do |name, _|
  SpinTopTool::Shell.run(*BUILDS[name]) if BUILDS[name]
  read(COMMANDS[name])
rescue SpinTopTool::Error, Errno::ENOENT
  warn "#{name}: not installed"
end
runs = Hash.new { |hash, name| hash[name] = [] }
# In turns, so that a busy moment of the computer does not hit one language only.
(ARGV.first || 5).to_i.times { commands.each { |name, command| runs[name] << read(command) } }

%w[models paths].each do |work|
  sums = runs.values.flatten.map { |run| run[work].last }.uniq
  raise "#{work}: the sums differ" if sums.length > 1

  puts "", "| #{work} | average ms | worst ms |", "| --- | --- | --- |"
  runs.each do |name, all|
    average, worst = [0, 1].map { |field| all.map { |run| run[work][field] }.min }
    puts format("| %s | %.3f | %.3f |", name, average, worst)
  end
end
