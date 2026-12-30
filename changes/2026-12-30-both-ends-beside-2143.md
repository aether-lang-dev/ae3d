### Fixed

- **A figure bent over an edge clears it with its whole width** (`ae3d.beside`, `physics.solids_touch`, #2142, #2143). A capsule that lies along a solid's edge was met at the nearer of its ends alone: the trunk turned to clear that one, the other went in, and it was left up to 7 mm in with its hands stopped further off their marks than they had to be. Each end that is near is now met, on any convex solid.
- **The flesh of the trunk is ten slices, not four** (#2142, #2143): the round of a slice left up to 24 mm of the chest's skin out at its edges, now no more than 5.

`beside.beside_caps` is 23 for a person (17 before), and `beside.BESIDE_STATE` 75 (57), 12 of it for what the figure carries (#2146): a state saved before is not read back.
