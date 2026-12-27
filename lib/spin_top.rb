# frozen_string_literal: true

require_relative "spin_top/version"
require_relative "spin_top/input"
require_relative "spin_top/sprite"
require_relative "spin_top/font"
require_relative "spin_top/mesh"
require_relative "spin_top/model"
require_relative "spin_top/box"
require_relative "spin_top/sound"
require_relative "spin_top/screen"
require_relative "spin_top/game"
require_relative "spin_top/loop"
# The spin-top command defines SPIN_TOP_NATIVE. Without it there is no window, and no need for SDL.
if defined?(SPIN_TOP_NATIVE)
  require_relative "spin_top/native_host"
else
  require_relative "spin_top/no_host"
end

# A toy box for making games in Ruby.
module SpinTop
  @init_count = (@init_count || 0) + 1

  def self.init_count
    @init_count
  end

  # Opens a window and plays the game until the window closes. In a browser it returns at once,
  # and the page goes on calling the game.
  def self.run(game, title: "SpinTop", width: 224, height: 288)
    Host.run(Loop.new(game, width, height), title)
  end
end
