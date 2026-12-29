### Lamps' shadows go to the lamps that light the eye, and fade when they pass (#2095)

- **The lamps with a shadow map are those that give the camera the most
  light, of lamps alike the nearest.** They were ranked by how far their
  light's end is from the camera, so in a hall every lamp tied and the first
  added had the maps. Along a row of 24 lamps with four maps, the nearest
  lamp had none in 600 frames of 600; now in none of them, and the farthest
  lamp with a map is 4.8 m off where it was 12.
- **A lamp gives its map up only when its shadow has faded**, over eight
  frames, where it went out whole in one. A lamp needs 1.108 times the light
  to take another's map, so an eye swaying between two does not pass one back
  and forth. `ae3d.lampbudget` keeps the places for the maps and for the rays
  under `engine.set_ray_lamp_limit`, which had the same edge.
- A camera cut starts the choice afresh. A lamp turned on where every map is
  taken now waits those eight frames for one.
- `tests/test_lamp_budget.ae`, arithmetic alone: the walk, a swaying eye and
  a cut, for maps and for rays.
