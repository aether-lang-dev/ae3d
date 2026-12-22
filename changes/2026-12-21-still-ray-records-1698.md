### A still stream's ray records are kept whatever else changes

- **#1698.** The ray records of a still instanced model are kept between
  frames (#1642), but three things wrote every one again: a phase, colour or
  datum set on any copy; a draw count set to what it already was; and any
  stream earlier in the scene drawing one copy more or fewer, which moved every
  record after it. A stream's records now follow its copies' places and sizes
  alone (`Model.places_updated`), a draw count that does not change is no
  change, and streams whose number of copies has stood for 300 frames are laid
  first, then those whose number changes, then models drawn on their own.

  | CPU `vulkan: record`, 40,000 still boxes, ms a frame | main | branch |
  |---|---|---|
  | nothing | 0.12 to 0.20 | 0.11 to 0.18 |
  | its draw count set, to the same number | 0.92 to 1.10 | 0.11 to 0.17 |
  | 40 colours set | 0.93 to 1.11 | 0.20 to 0.41 |
  | every phase set | 0.90 to 1.11 | 0.21 to 0.36 |
  | a neighbouring stream grows | 0.84 to 0.97 | 0.12 to 0.16 |

  RTX 4070 Ti, two runs of three rounds, 300 frames each.
- A program that writes a stream itself through `geometry.inst_*` calls
  `core.model_instances_changed(m)`, as `docs/instance-uploads.md` says. A draw
  count set after such a write no longer stands in for it: grass and particles
  relied on that and now say so.
- `perf rays` under `AE3D_PERF=1` says the records `kept=` and `written=` a
  frame. `tests/test_ray_records` holds each case.
