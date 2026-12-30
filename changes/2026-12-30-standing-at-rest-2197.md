### People who stand take no steps

- **A character that stands with nothing asked of it and nothing at it leaves
  out its mover's, its steering's and its own steps** (#2197). They ran at every
  step of the world for everyone. A step that would leave the figure, its mover,
  its capsule and what is about it as they are is left out, and nothing else is:
  a command, a shove, a body or a neighbour come at it, the ground gone from
  under it wake it in the step they happen in, and it is where it would be to
  the last bit. 70 people standing, 120 steps a second drawn at 20 frames: 1.4 ms
  a frame to 0.4 (`benchmarks/bench_people_steps.ae`). A walker steps as before.
- `character.at_rest(c)` says whether one rests, `character.rest_standing(c,
  false)` has it step always, and `physics.character_about(capsule)` gives what
  is about a standing capsule as one number, the same while nothing there
  changes.
- A mover's springs come to rest: under 0.1 mm/s with nothing asked its velocity
  is none, and its facing is the one it turns to within a millionth of a radian.
  They halved what was left for ever.
- Standing on the ground a capsule keeps its height while the ground's ray
  finds it within a millionth of a millimetre: it moved by its last bit at every
  step.
