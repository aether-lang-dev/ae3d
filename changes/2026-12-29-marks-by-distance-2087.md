### Skid marks come in and go out, and are laid by the metre

- **A mark begins at nothing** (#2087). A tyre at exactly its peak laid a
  segment half as dark as a mark goes, so one that touched its peak for a
  single step left a dark rectangle by itself. `car.mark_dark` is 0 at the
  peak now and 1 from `MARK_FULL`. `car.MARK_FAINT` is gone.
- **An opacity at each end of a segment**, shared with the next one: no joint
  where the slip changes, no square end across the road.
- **Points every 0.3 m of the way**, not one a step: the same slide leaves the
  same mark at 45 steps a second as at 400.
- **A wet road takes less rubber**, by the share of its texture that is under
  water (`engine.wetness`), a flooded one none, and its tyres smoke as much
  less (#2041).
- `ae3d.groundmarks` is the general form, for anything that leaves a mark on
  the ground, and `core.model_set_instance_alpha_ends` what it is drawn with:
  two opacities in the float that held one.
