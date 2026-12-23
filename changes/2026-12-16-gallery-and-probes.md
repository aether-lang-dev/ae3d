### Reflection quality and scene gallery

- The [gallery](../README.md#gallery) pairs five engine captures with playable examples and [recording instructions](../docs/gallery.md).
- Vulkan accepts `AE3D_PROBE_SIZE=64`, `128` or `256` at startup. The default remains 128. Captures reuse one camera and a buffer of texture handles.
- GPU stage times include the auxiliary views of the last complete frame. The normal-map parity test isolates texture filtering from material binding checks.
- Matching macOS shards queue across runs to reduce contention for hosted runners.
