### Graphics options and Vulkan lighting

- The options example saves Auto, render scale, shadow mode and separate budgets for lamp maps and ray shadows. Reset restores the selected preset.
- Vulkan ranks visible clustered lamps once per view for a finite ray budget. Lamps outside it retain direct light and any assigned shadow map. Fill lamps respect their shadow opt-out. All presets keep unlimited ray lamps by default (#810).
- GPU timings split lamp faces and lighting setup out from cascades and camera depth (#1366). Existing stage indices stay the same.
- Quality comparisons use steady sky illumination while checking automatic probe restoration separately. On an RTX 4070 Ti the original six failures reproduced before the change and all 74 checks passed after it (#1508, #1522).
- `tools/measure_lamp_rays.ae` measures a fixed ten-lamp scene. At 1440p on a 4070 Ti the opaque median fell from 2.545 to 1.918 ms with four lamp rays and no maps, over 1,800 samples per setting.
- CI shares the 58 examples between both app runners and spreads 21 benchmarks over five Linux suite runners. Each job restores only its own compiler cache. A workload check compares every partition with an unsplit run, including the macOS leak tier.
