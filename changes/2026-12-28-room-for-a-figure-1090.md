### Ask whether a figure has room before it is put somewhere (#1090)

- `physics.ragdoll_inside(r, by)` reads how deep a figure's bones would lie in another figure or a body that moves, and which bones, were it moved by `by`.
- `physics.ragdoll_put_in(r)` says what a figure was put into the last time it was placed, by `character.resume` or by moving its object. It reads any resume, however short, and lets go of a neighbour that is freed. A move of your own shorter than a third of a metre is told with `physics.ragdoll_mark_put(r)`. It was silent before, and a shin could stay wedged between another figure's hips and waist.
