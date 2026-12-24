### A figure laid in the middle of a get-up passes the bodies its owner's does

A ragdoll's state (`physics.ragdoll_drive_state_write`) carries the way a
get-up passes the bodies lying against it along, and which of its bodies
recycled their contacts before. A peer that joined in the middle of one played
on without it and could carry the lying body along (#1089).
`RAGDOLL_DRIVE_FLOATS` is 4 longer, so a snapshot written before is not read.
