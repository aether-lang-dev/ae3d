### The pinned glslang on a Mac too

- `scripts/glslang.sh` fetches Khronos' macOS (universal) build of glslang
  16.6.0, by its archive's and binary's sha256, as it already did on Linux
  and Windows. `./ci.sh` on a Mac checked the SPIR-V with whatever glslang
  was on PATH, and Homebrew's moved to 16.7.0, so `generate_shaders --check`
  failed there where CI passed. With the pinned build, all 88 shaders'
  SPIR-V is byte for byte what is checked in. Nothing changes on Linux,
  Windows or in CI.
