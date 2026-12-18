### Vulkan backface culling (#1252)

- With both a Vulkan 1.3 loader and device, change cull mode dynamically
  on opaque geometry, including depth replays and lit hooks. Preserve
  draw order and the fixed variants for earlier devices. Set
  `AE3D_STATIC_CULL=1` to compare the fixed path on the same device.
- On RTX 4070 Ti at frame 90 of zombie_city with 20,000 walkers,
  pipeline binds with a prepass went from 144 to 18 with shadow maps
  and 141 to 15 with shadow rays. Both 12 m and 28 m near bands gave
  the same counts. No prepass gave 75 to 11 and 72 to 8 respectively.
  This measures bind commands. The draw counts still exceed the recorded
  budgets, which remain unchanged.
- Across eight fixed versus dynamic comparisons at 1280 by 720, mean
  absolute RGB differences ranged from 0.010 to 0.020 levels out of
  255. Repeating the same mode gave 0.011 to 0.019 (#794).
