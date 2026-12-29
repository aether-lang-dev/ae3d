### The head turns at a person's pace as a get-up ends (#1937)

- `animator.ease_head_by(a, rate)`: the next transition turns the head on the
  chest no faster than `rate`, the neck and the head easing over as long as that
  takes and the rest of the body over the transition's own time. It holds through
  a transition that cuts into that one.
- A get-up hands over to its stand with it, at 1.5 rad/s.
