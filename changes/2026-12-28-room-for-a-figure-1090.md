### Ask whether a figure has room before it is put somewhere (#1090)

- `physics.ragdoll_inside(r, by)` reads how deep a figure's bones would lie in another figure or a body that moves, and which bones, were it moved by `by`.
- `physics.ragdoll_put_in(r)` says what a figure was put into the last time it was placed, by `character.resume` or by moving its object. It was silent before, and a shin could stay wedged between another figure's hips and waist.
