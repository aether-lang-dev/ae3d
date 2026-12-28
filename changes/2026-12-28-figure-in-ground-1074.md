### How deep a figure lies in the ground (#1074)

`physics.ragdoll_in_ground(r, by)` reads the deepest any of a figure's bones is
in the static world. The plaza's scorecard reads bodies and feet by it, so a
limb in a kerb, a step or the ramp counts as sunk, which only one under the
floor did before. `ragdoll_inside` reads the feet as well now: on a figure
without ankles they were left out.
