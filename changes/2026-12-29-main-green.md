### Fixed

- **A captured fall is not held back by the squat before it.** A figure given
  captured falls (`character.fall_add`) goes down by the one nearest its way,
  chosen 0.1 s and more into the fall. By then a protected fall had aimed its
  hips, knees and trunk to let it down over its feet (#1070), and an aim holds
  until it is cleared: the figure fell against them, 0.76 to 0.89 rad a joint
  from the capture going back (now 0.30 to 0.57), and did not lie still. They
  are let go of as it
  begins to follow (`physanim.follow`).
