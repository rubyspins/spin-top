# Benchmarks

What a game's code costs in a frame, written the same way in Ruby, Python, Lua, Go and Rust. A game at 60 frames a second has 16.7 ms for all of it.

- **models**: 1,000 objects move, and each goes into the draw list with nine numbers. In Ruby this is `SpinTop::Screen`.
- **paths**: 20 searches through Kolobok's maze, with new arrays for each.

Every language has to reach the same checksums, or `run.rb` stops. Windows and OpenGL are left out.

| ms in a frame | models, average | models, worst | paths, average | paths, worst |
| --- | --- | --- | --- | --- |
| Rust 1.100 | 0.013 | 0.014 | 0.055 | 0.066 |
| Go 1.27 | 0.031 | 0.033 | 0.132 | 0.380 |
| **Ruby, Spinel 2026.12.22.1** | **0.034** | **0.036** | **0.327** | **0.365** |
| Lua, LuaJIT 2.1 | 0.057 | 0.165 | 0.514 | 0.673 |
| Ruby 4.0 with YJIT | 0.335 | 0.529 | 2.039 | 2.680 |
| Python 3.15 | 1.315 | 1.814 | 3.707 | 4.191 |
| Ruby 4.0 | 1.555 | 1.726 | 6.757 | 7.936 |

The best of 8 to 15 runs of 300 frames each, on 2026-12-27, on an Apple M1 Max that was busy with other work. Run it on a quiet computer before you compare closely.

```sh
ruby bench/run.rb      # needs SPINEL_ROOT; leaves out languages that are not installed
```

## Clockwork Bloom (Ruby runtime comparison)

[examples/clockwork_bloom.rb](../examples/clockwork_bloom.rb) is a playable four-phase bullet hell boss fight used as a deterministic Ruby runtime benchmark (similar in method to Optcarrot). Every runtime replays the same 4,196-frame victory through `SpinTop::Loop`, running gameplay `update` and `Screen` draw-command building without window display, GPU rendering or audio playback.

Controls when playing (`spin-top run examples/clockwork_bloom.rb`): arrows or WASD to move, hold `X` (`:b`) for precise focus speed, automatic fire during combat, `Enter` or `Z` (`:start` / `:a`) to start or retry.

### Local command and runtime selection

```sh
ruby bench/clockwork_bloom.rb \
  --fork-root /path/to/rubyspins-spinel \
  --upstream-root /path/to/matz-spinel
```

- `--ruby PATH` (or `RUBY_BIN`): CRuby binary compared with `--disable-yjit`, `--yjit` and `--zjit` (default: current Ruby; ZJIT is reported as `unavailable` on older Rubies without `--zjit`).
- `--fork-root DIR` (or `SPINEL_FORK_ROOT`, falling back to `SPINEL_ROOT`): `rubyspins/spinel` checkout.
- `--upstream-root DIR` (or `SPINEL_UPSTREAM_ROOT`): upstream `matz/spinel` checkout.
- `--warmup N` (default `1`), `--runs N` (default `5`), `--verify-only` (check replay parity without timing).

### Interpreting results

- Spinel binaries compile outside the timer. Each runtime warms up in the same process that is timed, resets game state between fights, and reports the median FPS across five full replays.
- Replay verification (phase transition frames, victory frame, score, graze count and sampled draw-command checksum) runs separately so checksum work does not inflate timed frames.
- Speedup is relative to CRuby with JIT off (`1.00x`). Build failures, missing checkouts, invalid JIT states and replay mismatches are reported explicitly without a speed score.
- Provenance prints Ruby version, JIT state and each Spinel checkout's repository, commit SHA and version string.

Sample local run on 2026-12-30 (Apple Silicon, macOS, Ruby 4.1.0, `warmup=1`, `runs=5`):

| Runtime | Status | JIT | Median FPS | Speedup |
| --- | --- | --- | --- | --- |
| CRuby (JIT off) | ok | off | 5476.21 | 1.00x |
| CRuby (YJIT) | ok | yjit | 36219.87 | 6.61x |
| CRuby (ZJIT) | ok | zjit | 62749.56 | 11.46x |
| Spinel (`rubyspins/spinel` `d0ddee02ac`) | ok | n/a | 160889.57 | 29.38x |
| Spinel (`matz/spinel` `3789bc7b0d`) | ok | n/a | 161857.74 | 29.56x |
