### Gravel beds, tyre walls, a stand step that keeps up, a toe lock on the bent tip, kinds kept across a clear, textures taken up together, cluster graphs cached

- **Gravel drag (#1439):** `vehicle.set_surface_drag(car, material, share)`
  pushes a share of each wheel's load against its travel on that ground,
  on top of the tyre's rolling resistance. A 0.5 m bed of 16 to 32 mm
  gravel slows a coasting car at 0.205 to 0.294 g (Ambroz, Trajkovski and
  Kunc, Sustainability 2020): with the road's rolling and the air taken
  off, a drag of 0.17 to 0.26. The drag slows the wheels' spin too, so the
  car slows by its mass over its mass and the wheels' I / r^2: in
  `test_vehicle_damage` a drag of 0.17 adds 0.1586 g against the 0.1584 g
  that gives. `surface_grip` and `surface_drag` read a ground's values.
- **Compliant contacts (#1440):** `physics.compliant(material, stiffness,
  ratio, mass)` makes a surface give like a spring of `stiffness` N/m
  damped at `ratio`, for a body of `mass` against it (two moving bodies:
  their reduced mass). aephysics 07b1240 (aephysics#321) makes a
  compliant contact one spring on the bodies' mass and stops it braking a
  body before it touches. In `test_contacts` a 600 kg car at 10 m/s into
  a tyre wall of 140 kN/m damped at 0.7 goes 0.281 m in at 20.1 g; the
  spring and damper give 0.30 m and 21.8 g. Rigid, it stops in a step at
  61.6 g.
- **Kinds kept across a clear (#1441):** `component.kinds_clear()` freed
  the kinds engine (Environment, Rendering) and components (Transform,
  Renderer, Light and the rest) keep, and an engine made after it used
  them freed: `test_contacts` crashed 17 of 20 runs. `component.clears()`
  counts the clears, and both register their kinds again when it moves.
- **A stand step keeps up with its clip (#1171, part):** a stand step
  chasing where the clip has the foot went no faster than its toe's
  `TURN_TOE_SPEED` (1.4 m/s) over the ground, so a foot the clip carried
  faster fell behind and caught up in a pop. It now goes as fast as the
  clip's own foot plus that. Over 602 knockdown landings (library off),
  get-ups whose fastest joint passes the clip's own went 30 to 19, the
  walk-on's worst 38.0 to 35.3 rad/s; seed 76's foot 31.0 to 19.3.
- **A toe lock on the bent tip (#1436):** as a lock went from the heel to
  the toe's tip, it took the tip where the take had it, straight. With the
  toes bent up by `toes_flat`, the drawn tip lies back from there by
  h (1 - cos b) + v sin b. The lock is now set on the drawn tip, and walk
  16 of `test_feet_edges` slides its toe 0.62 mm.
- **A slab's side seen in time (#1051, part):** a swing read the faces
  ahead of its toe at 2 and 8 cm over it, both under the plaza slab's 8 cm
  gap, so it met the side 0.2 m out and was carried up 18 cm over the last
  frames, a calf at 31.5 rad/s. It now reads every 6 cm up to a step's
  height, and a solid whose underside is over the foot's top (its ankle
  over its toe) is one the foot goes under, not a step: onto the slab
  18.8 rad/s (the open floor's 17.4), `test_feet_edges` walk 17 onto the
  ramp from its side 28.4 to 13.5, and the walk beside the ramp's raised
  side unchanged at 24.0. The slab test's walk onto the slab now runs by
  default.
- **Textures taken up together (#1443, part):** each texture was staged,
  submitted and waited for on its own; Paddock's 20-car race spent 2.4 s
  on its textures before its first frame. Their copies and mips now go
  into the upload batch meshes use, run once before the next frame (a
  one-off submit runs the batch first; a texture freed runs it before it
  goes). `test_start_uploads`: 48 textures of 1024 texels, 387 to 316 ms
  and 49 waits to 1, the rest being the PNGs' decoding (5.4 ms each,
  which Paddock does ahead in parallel). A cutout's mips, made on the
  CPU, encode each byte through a 4,096-cell table instead of a `pow` a
  channel, and the cover search reads a 256-bin alpha count instead of
  the level 20 times: 13.2 to 4 ms for a 1024-texel card, every byte the
  same (0 of 786,432 differ).
- **Cluster graphs kept on disk (#1443, part):** a mesh's cluster LOD
  graph was built on the CPU as the model was added: 1.56 s for one mesh
  the size of Paddock's armco, 1.22 s of it simplifying, while its upload
  took 3.6 ms. The graph depends only on the mesh's bytes and material
  ranges, so it is now kept in `ae3d_clusters` beside the executable
  (`AE3D_CLUSTER_CACHE`), keyed by their hash and the builder's
  fingerprint (its graph of a fixed grid, hashed), as UE's derived data
  cache keeps Nanite builds. Read back: 13 to 20 ms, the same clusters,
  triangles and references.
- **Ways up scored 20 times a second (#1171, part):** two people rising
  side by side were scored against each other's ways 10 times a second,
  the other's time rounded to its nearest sample, so a knee going about
  1 m/s past the other's could cross between samples. With the stand step
  keeping up with its take, two 0.3 m apart turned a quarter drew a knee
  5.6 mm into the other's for 0.05 s (`test_get_up_pair`). At 20 a
  second that layout is clear, the longest wait past the plan goes 1.29
  to 0.78 s, and a knockdown's planning 2.98 to 3.22 ms on average.
- **A peeled toe lock let go once, not twice:** a toe lock the leg could
  not reach was let go from the ankle as drawn, which carried its peel,
  and the peel's ease-out turned it again about the tip. A walker turning
  on the spot with crossed legs, peeled 1.05 rad, had its ankle put 21 cm
  on in a frame (the plaza's seed 3 person 12, toe thrown 8.4 m/s). It is
  let go from the ankle asked for before the peel, as a slip is (#1388):
  0.6 m/s in that frame.
- **A slip step lifted by its clip is not set down by a touch:** stepping
  down off the kerb, a trailing foot's slip step touched the kerb's top
  0.23 m up, was locked there, let go the next frame and held four frames
  as the clip swung on, then caught up at 8.6 m/s (seed 8 person 13). A
  touch sets a slip down only where the clip has the foot down. Over the
  plaza's seeds 3 to 8 the worst toe thrown goes 8.41 / 3.67 / 2.20 / 4.87
  / 5.44 / 8.60 to 4.15 / 3.67 / 2.95 / 4.87 / 3.51 / 4.39 m/s (main
  4.12 / 5.22 / 3.60 / 4.14 / 6.02 / 4.39).
- **Hold cost (#1198, part):** the hands' keep-out reads each torso
  joint's world balls and flesh points once a pose, not once a call
  (`arm_depth` ran 37 to 151 times a step). An aimed hold's step 165 to
  139 us, ready 164 to 137 us; `test_hold_pistol` prints the same, line
  for line.
- **aephysics** 4063540 (bit-identical to 07b1240 for ae3d; #325 shares a tree link's response among its contacts, #326 takes coupled contacts' responses once a pose, #327 factors a floating root's 6x6 solve once a pose: ragdolls 4 to 6% faster a step).
