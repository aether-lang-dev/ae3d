### The sun's shadow meets what casts it, on a scene of any size (`ae3d.cascades`)

- **A bias in world lengths**: a cascade's shadow test reads the receiver
  off its surface by its cascade's texels (along the normal, as before,
  and toward the light by the filter's reach) instead of subtracting a
  fixed share of the map's depth. That depth runs back as far as the
  scene, so on a large scene the share was most of a metre and a car's
  shadow left its wheels.
- **Splits for large scenes**: the logarithmic split runs from a metre out,
  95% of the split; on a 1130 m track the near cascade is 19.6 m deep with
  1.9 cm texels, where it was 71 m with about 7 cm. A scene needs no
  shadow distance of its own for sharp contact shadows;
  `examples/race_track.ae` sets none.
