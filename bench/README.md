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
