# Changelog

## [0.2.1] - 2026-12-31

- The gem's files have no `# frozen_string_literal: true`: run Ruby with `--enable-frozen-string-literal` to freeze string literals, as Spinel does. Neither do the models that `spin-top model` writes.

## [0.2.0] - 2026-12-30

- Needs Ruby 3.4 or later. Ruby 3.2 has reached the end of its life, and 3.3 does in March 2027.
- Added the `clockwork_bloom.rb` bullet hell boss fight example and its headless Ruby runtime replay benchmark (CRuby, YJIT, ZJIT, and Spinel) under `bench/`.

## [0.1.1] - 2026-12-28

- The code is formatted with [spin-lint](https://github.com/rubyspins/spin-lint). The gem's behavior does not change.

## [0.1.0] - 2026-12-27

First version.

- `SpinTop::Game`, with `update` 60 times a second and `draw` for each frame
- Rectangles, sprites and text in 2D, and colored meshes in 3D (experimental)
- `spin-top model`, which turns an `.obj`, `.gltf` or `.glb` file into Ruby, with its animations
- `Box` for collisions, and `Mesh#height_at` for slopes
- Keyboard, gamepad and swipes as one set of buttons
- Square, triangle and noise tones
- `spin-top run`, `build`, `web`, `switch`, `ios` and `android`
- The examples `hello.rb`, `kolobok.rb` and `meadow.rb`
- `bench/`, which compares a frame with Python, Lua, Go and Rust
