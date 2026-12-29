# SpinTop

A toy box for making games in Ruby. Write a game, compile it with [Spinel](https://github.com/matz/spinel), and play it on the desktop, the web, phones and Nintendo Switch homebrew.

```ruby
require "spin_top"

class Hello < SpinTop::Game
  FACE = SpinTop::Sprite.new(<<~ART, { "Y" => 0xFFCC44, "K" => 0x331100 })
    .YYYY.
    YKYYKY
    YYYYYY
    YKKKKY
    .YYYY.
  ART

  def initialize
    @x = 77
  end

  def update(input)
    @x -= 1 if input.down?(:left)
    @x += 1 if input.down?(:right)
  end

  def draw(screen)
    screen.clear(0x101830)
    screen.sprite(FACE, @x, 60)
  end
end

SpinTop.run(Hello.new, title: "Hello", width: 160, height: 120)
```

`update` runs 60 times a second, `draw` once for each frame.

## Build

```sh
gem install spin-top
spin-top run hello.rb
```

Set `SPINEL_ROOT` to a built Spinel checkout, or have `spinel` on `PATH`.

| Command | Makes | Also needs |
| --- | --- | --- |
| `spin-top run game.rb` | a program, and plays it | SDL3, `pkg-config` |
| `spin-top build game.rb` | a program | SDL3, `pkg-config` |
| `spin-top web game.rb` | a web page | Emscripten, and `make emscripten-rt` in Spinel |
| `spin-top switch game.rb` | a homebrew `.nro` | Podman |
| `spin-top ios game.rb` | an app for the iOS simulator | Xcode, CMake, `SDL3_SOURCE` |
| `spin-top android game.rb` | an APK for 64-bit ARM phones | Android SDK and NDK, JDK, CMake, `SDL3_SOURCE` |

Builds go to `build/spin-top/`. `SDL3_SOURCE` is an unpacked [SDL3 source release](https://github.com/libsdl-org/SDL/releases).

## What is in the box

- `Input`: `down?` and `pressed?` for `:up`, `:down`, `:left`, `:right`, `:a`, `:b` and `:start`. Arrows or WASD, Z or Space, X, Enter; a gamepad; swipes, with a tap as `:a` and `:start`.
- `Screen`: `clear`, `pixel`, `rect`, `sprite`, `text`, `centered`.
- `Sprite`: pixel art written as text.
- `Sound`: square, triangle and noise tones.
- `Mesh`, `Model` and `Screen#camera`: colored low-poly 3D under one light. Experimental.
- `Box`: collisions. `move` slides along the walls and never passes through one; `touches?` is for coins and the like. `Mesh#height_at` is the ground of a slope.
- `Loop`: plays a game without a window, for tests on CRuby or Spinel.

[sig/spin_top.rbs](sig/spin_top.rbs) has every method.

Not yet: image and music files, physics, scenes, saved games.

## Models

`spin-top model hare.glb` writes the model as Ruby, `hare.rb`, so a game carries it inside on every platform.

```ruby
require_relative "hare"

screen.camera(0, 2, 5, 0, 0.5, 0)
screen.model(HARE, 0, 0, 0, clip: :run, time: seconds)
```

It reads `.obj`, `.gltf` and `.glb`: triangles, plain colors, and animations of parts and skins. Animations become 12 poses a second, blended as they play. Pictures and morph targets are left out.

## Examples

[examples/kolobok.rb](examples/kolobok.rb) is a maze chase. Kolobok, the round bun of the fairy tale, eats the crumbs while Hare, Wolf, Bear and Fox hunt him.

```sh
spin-top run examples/kolobok.rb
```

[examples/meadow.rb](examples/meadow.rb) is 3D: a hare runs over hills, climbs and collects carrots.

[examples/clockwork_bloom.rb](examples/clockwork_bloom.rb) is a four-phase bullet hell boss fight with focus movement, automatic fire and bullet grazing, also used for headless Ruby runtime benchmarking.

## Speed

A frame that moves 1,000 objects and writes them to the draw list takes 0.034 ms of Ruby compiled by Spinel, next to 0.031 ms in Go, 0.013 in Rust, 0.057 in LuaJIT and 1.3 in Python. [bench](bench/README.md) also includes the Clockwork Bloom replay benchmark comparing CRuby, CRuby with YJIT, `rubyspins/spinel` and upstream `matz/spinel`.

## Limits

- `Integer` has 32 bits on the web and 64 elsewhere.
- The Switch build has not run on a console yet, and the Android build only in an emulator. Both need a Spinel newer than 2026.12.22.1, whose runtime does not compile for them.
- A real iPhone needs an app signed with Apple's tools, which `spin-top ios` does not do.
- On a Mac, keep the window of the Android emulator in front. Behind others, macOS slows it to a few frames a second.
- The iOS simulator loses triangles that reach far outside the screen. Make a floor of tiles.
- On CRuby a game runs only without a window.

## License

MIT
