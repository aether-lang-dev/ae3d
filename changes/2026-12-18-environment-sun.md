### Use an HDR panorama as the scene key (#884)

- Call `engine.set_environment_sun(e, path, gain, threshold, radius)` on
  OpenGL or Vulkan. The camera shows the original map. A directional key
  takes the excess radiance in the selected disc, leaving the remainder
  for indirect lighting and reflections. Gain and yaw update both.
- In the material studio, press 5 for the outdoor panorama, 6 for the
  workshop and O to orbit. The workshop remains the default.
- The same test pixel read 217 before and after extraction on both
  renderers. In the synthetic map, irradiance toward the source dropped
  from 4.428 to 0.00014 once the key took over.
- Read only the supplied PIZ bitmap bytes and size the Huffman work
  arrays to the encoded range. Across three optimized Windows x64 runs,
  median environment suite time fell from 18.31 s to 15.35 s with
  identical output. Keep every truncation and mutation. The image
  and backend parity suites now share the optimized engine in CI.
