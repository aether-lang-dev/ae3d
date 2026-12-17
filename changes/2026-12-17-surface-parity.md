### Stable glitter and procedural surfaces

- Low and Medium hold local ray reflections off by default. High and Ultra respect the scene setting. The separate quality override retains the requested distance and roughness.
- Glitter uses integer cell coordinates and blends between footprint levels. OpenGL and Vulkan on a Windows RTX 4070 Ti lit the same 196 pixels in the 320 by 180 wall test, previously 30 and 87 (#1280). Sweeping grain frequency from 0.02% below to 0.02% above the one-cell pixel footprint changed 14 pixels on each backend, previously 429 and 419.
- Ember cells compare squared distances and take square roots only for the two nearest sites. Tile offsets use the same integer hash as the facets.
- Shader payloads live in constant arrays. Pipeline creation still receives an independent, writable copy. In the Windows GCC -O0 tile test, the ray-query fragment loader now reserves 48 bytes of stack instead of 287,728 (objdump on the two objects).
- Vulkan ignores truncated and header-only pipeline caches. Drivers with reusable data must still reload the complete payload and accelerate startup in the cache test.
- The optimized environment-image suite took 17.6 and 17.8 seconds locally on Windows, down from 62.2 and 61.1 seconds at -O0, with identical output for all 191 checks. The macOS leak tier runs this suite twice.
