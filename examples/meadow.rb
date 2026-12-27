# frozen_string_literal: true

# A hare in a meadow, in 3D: arrows run, Z or a tap jumps. Collect the carrots.
require_relative "meadow/game"

SpinTop.run(Meadow::Game.new, title: "Meadow", width: 320, height: 240)
