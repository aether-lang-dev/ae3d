### A camera that rolls (#1272)

- **`core.camera_set_roll(c, radians)`** turns the view about its direction,
  its top toward its right; **`camera_set_up(c, up)`** builds the view from
  an up of its own; `camera_roll` and `camera_level_right` read them back.
  The view matrix, culling, temporal reprojection and the shadow cascades
  take the rolled view; free-look and the fly camera's keys strafe level.
  The Camera component, scene files and the agent's camera carry `roll`.
- A roll of 0 is the view as it was, to the bit. On Vulkan a 0.2 rad roll
  draws a level ground's horizon within 0.52 px of the projection's line;
  at a 90 degree roll every slice of the view stays inside its cascade
  (the farthest corner at 0.96 of the map's half width).
