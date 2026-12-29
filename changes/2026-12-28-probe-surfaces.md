### A crowd's materials are summed once for the probes (#1647)

- A crowd in the rays has a record for the probes at every frame of its pose bank. The model's material groups were walked and summed again for each of them, every frame, though all are the one mesh in the one set of materials: they are now summed once a mesh.
- `vulkan.probe_surfaces_summed` counts the sums, and tests/test_ray_shadows checks that a crowd of eight poses gives eight records from one.
