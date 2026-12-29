# frozen_string_literal: true

require "spin_top"
require_relative "clockwork_bloom/game"

SpinTop.run(
  ClockworkBloom::Game.new,
  title: "Clockwork Bloom",
  width: ClockworkBloom::Game::WIDTH,
  height: ClockworkBloom::Game::HEIGHT
)
