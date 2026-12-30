### A ground says how much a tyre smokes on it, and how dark a mark it takes

`vehicle.set_surface_smoke(v, material, share)` and
`vehicle.set_surface_marks(v, material, share)` state a ground's share of what
a sliding tyre does on a road, as `set_surface_grip` and `set_surface_drag` do
for its grip and drag (#2175). A wheel locked in a gravel bed smoked as one on
asphalt does; give the gravel 0 and it throws none. A ground nothing is said
of is a road.
