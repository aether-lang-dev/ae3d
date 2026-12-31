### Prepare scene textures in parallel

Vulkan prepares the texture data for a scene's models across the job pool
before uploading it in model order. Both the first start and later scene
loads use this path. Models still handle layered materials, anisotropy,
specular maps, mismatched map sizes and oversized images individually.

The renderer targets 256 MiB of source pixels per batch. With a loading
screen it targets 32 MiB and serves the window after each batch. A single
larger texture runs by itself. Temporary maps and mip levels also need space.

`tests/test_texture_lay.ae` compares the rendered pixels with serial
uploads in both storage modes and checks reference cleanup on cancellation.
`benchmarks/bench_texture_start.ae` times both upload paths (#2169).
