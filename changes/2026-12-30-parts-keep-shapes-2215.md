### Parts that come off keep their colliders

- `physics.colliders_to(from, shapes, count, to)` moves some of an object's
  colliders to another object as they are: the same ids, hulls, surfaces and
  contacts with other bodies, on a body in the first one's aggregate that goes
  as fast as the first did at the part's centre of mass. The caller chooses
  whether the masses follow. All or nothing (#2215).
- `ae3d.breakoff` uses it. No hull is baked in the step a part breaks in, and a
  part mounted on a part that is itself mounted on another goes along with
  them: it stayed on the car before. A dented part's hull is made from its mesh
  in a later step, one part a step in the whole process. Until then it collides
  by the hull it had on the body.
- A part let go free meets its body again once their colliders are clear of
  each other, not once the spheres round their models are. Only what is deep in
  the rest of the body is set apart: a part whose own pieces overlap no longer
  counts as that.
- The body of a part that broke off has the frame of the body it left, not its
  object's. Code that asks aephysics by `physics.rigidbody_body` for a place, a
  turning, a local point or a mass centre reads that frame: use
  `physics.rigidbody_position`, `rigidbody_rotation`, `rigidbody_world_point`,
  `rigidbody_local_point` and `rigidbody_mass_data`, which go by the object's.
- A part that breaks off is on the layer of the body it left, unless the game
  gave its object one (`physics.set_layer`). It was on layer 0 before.
- A part's speed as it leaves is right for a model whose origin is not its
  centre of mass. The speed at the origin was given to the centre.
- A body made while a step begins is drawn at that step's place. It was drawn
  one step behind for a step. A model taken off its parent in a step is drawn,
  between that step and the last, from where it was in the world. It was drawn
  from its place under the parent, read as a place in the world.
- `physics.rigidbody_enable_hit_events` reaches every collider of a body. It
  stopped at 64.
- New: `physics.leave_when_clear`, `physics.collider_refit`,
  `physics.rigidbody_rotation`, `breakoff.hulls_made`,
  `benchmarks/bench_parts.ae`. aephysics 982b9d4e.
