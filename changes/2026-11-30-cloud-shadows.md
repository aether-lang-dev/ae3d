### Cloud shadows at the ground's scale (#1127)

- **`engine_set_cloud_shadows(e, scale_m, coverage, softness, strength)`**:
  the cloud shadow's cells set in metres (20 to 80 for a top-down view, where
  the sky's own pattern is one tint over 200 m), its cover, its edge and how
  much sun it takes, carried down the wind (#1142) at its speed and projected
  along the sun; a noise lookup in the lit pixel shader on both renderers,
  with or without clouds drawn in the sky. 0 metres is the sky's own pattern
  as before. Kept as the scene's Environment fields and set by the agent's
  `render.set` (`cloud_shadows`). `tests/test_cloud_shadows.ae`: the shaded
  share 0.49 at a cover of 0.5, the darkening the strength, the pattern moved
  by the wind's drift, and the two renderers shading the same patches (65468
  of 65536 pixels agree).
