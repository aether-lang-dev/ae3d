### A destroyed object is out before the next step

`engine.destroy` took an object out at the next frame's updates, after that
frame's fixed steps, so an object made in its place in the same update was struck
by it: a box made 0.3 m from a destroyed one was pushed off at 0.11 m/s, 0.19 at
three steps a frame. It leaves before the next step now (0.0004 m/s, the box
settling). A race started again on its grid no longer needs the old cars disabled
first. Closes #1792.
