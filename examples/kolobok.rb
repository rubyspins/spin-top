# frozen_string_literal: true

require "spin_top"
require_relative "kolobok/game"

SpinTop.run(Kolobok::Game.new, title: "Kolobok", width: Kolobok::Game::WIDTH, height: Kolobok::Game::HEIGHT)
