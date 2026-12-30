### A thin thing near the lens no longer shades like a wall (#2149)

- The occlusion found from the depth (`engine.set_ssao`) took every sample's
  thing to be twice the reach deep, so the road seen past a car's suspension
  arms was all but black. It is now as deep as it is wide in the picture, and
  half a metre at the most (a sixth of the reach where that is more). The
  ground between three bars 2 to 4 cm thick, a metre from the eye, keeps 0.89
  of the sky's light; rays leave it 0.92, and it had 0.39.
- Seen from above a thing shows its top alone, so there it is taken to go down
  to what it stands on: cars and barriers keep their shade in an aerial view.
