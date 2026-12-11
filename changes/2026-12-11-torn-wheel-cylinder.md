### A torn wheel rolls on a round tread (#1415)

- **The defect:** a wheel torn off at speed keeps its spin (148 rad/s at
  200 km/h). Its collider was a hull of 16 sides, and spun that fast each
  corner struck the road at about 10 m/s. Rolled 40 m into a wall in
  `test_car_tear`, its wheels gained 14.3 m/s in their first 0.1 s free,
  7 m/s of it straight up in one 2.5 ms step, and flew 8.3 m high.
  Paddock's 200 km/h crashes threw torn wheels 5 to 12 m high.
- **The fix:** a torn wheel is now a cylinder (aephysics#305) at the tyre's
  radius, as wide as the wheel's mesh across its axle. On the same run it
  gains 0.06 m/s and rises 0.63 m/s in its first 0.1 s.
- **`physics.cylinder_collider`:** a round cylinder between its caps'
  centres. Scene files name it `cylinder`.
- **`physics.shape_deep_in(shape, other)`:** whether a shape of one body
  starts deep in another's, where the world has both. `tear_wheel` asked
  `shape_overlaps_body`, which reads both shapes in one body's own frame,
  so for a wheel it always answered yes.
- **Pin:** aephysics 91b28a1. It brings the cylinder, round contacts as
  opt-in, and fixed tendons. Snapshots go to version 21 and body sets to
  6, so physics state saved before this pin won't load.
