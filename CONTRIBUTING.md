# Contributing

You need Ruby 3.4 or newer, the `rbs` gem, and the Spinel in `.spinel-version`.

```sh
bin/verify --spinel-root /path/to/spinel   # the library on CRuby and Spinel, the gem, the signatures
ruby tool_test/all.rb                      # the spin-top command
ruby -Ilib test/kolobok_test.rb | diff - test/kolobok_test.expected
ruby -Ilib test/meadow_test.rb | diff - test/meadow_test.expected
ruby -Ilib test/clockwork_bloom_test.rb | diff - test/clockwork_bloom_test.expected
```

- `lib/` is Ruby that both CRuby and Spinel run. A game fills one list of numbers for each frame, and `native/render.c` draws it.
- `native/` is the window, sound and OpenGL. The `spin-top` command compiles it, so the tests need no SDL.
- `SPIN_TOP_FRAMES`, `SPIN_TOP_SHOT` and `SPIN_TOP_STATS` end a game after some frames, save the last one as a BMP file, and print frame times.
