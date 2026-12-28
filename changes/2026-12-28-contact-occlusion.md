### The screen's occlusion darkens the ground under a body held close over it (#1466)

- `engine.set_ssao` found almost nothing under a body that does not touch the
  ground: at the edge of a car's floor 50 mm up it took 8 % of the shown
  light where rays take 79 %. It now takes 67 %, and a post, a box and a
  wall's foot have their contact too. Over the whole of that frame it is off
  from the rays by 1.6 of 255, where no occlusion is off by 5.1.
- The pass counts the share of the sky that is hidden, by horizon slices and
  a visibility bitmask, and the scene reads it through a small filter that
  keeps to the surface, so it is smooth without the temporal pass and settles
  further with it. The radius and the intensity mean what they did.
