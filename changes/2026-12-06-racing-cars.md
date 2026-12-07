### Racing cars on Pacejka tyres (`ae3d.tyre`, `ae3d.vehicle`, `ae3d.car`, #1231)

- **Tyres**: the Magic Formula 5.2 with combined slip, load sensitivity,
  a relaxation length scaled by the force curve's slope, and a tread that
  heats, grips best in its window and wears.
- **The car**: raycast struts with two-rate dampers, bump stops, anti-roll
  bars and roll centres; Ackermann steering; brakes with bias; downforce
  and drag; an engine on a torque curve through a gearbox, clutch and
  open, locked or limited-slip differential, solved by sequential
  impulses; traction control and a clutch that bites by revs or road
  speed. `save`/`restore` for rewinds. Two specs: `spec_formula` and
  `spec_gt`.
- **In the engine**: `ae3d.car` steps a car from the physics's new step
  hooks (`physics_add_step_hook`), places its wheel objects, and adds skid
  marks (instanced, `core.model_set_instance_transform`), tyre smoke, and
  engine, squeal and wind sound made at start-up.
- **`loader.cylinder`** for wheels, and **`examples/race_track.ae`**: an
  oval the GT drives itself round, with a sprung chase camera.
