### Animation: a figure no picture shows is not posed

- `character.rest_unseen(c, true)` (and `animator.rest_unseen`) leaves a
  figure's pose alone while no picture of the frame shows it nor its shadow.
  Its clocks, its events, its root motion and its mover go on, so it is where
  it would have been and does what it would have done at the same step, and
  the first frame that shows it again draws it whole, at a cut too (#2071).
  Twenty standing figures cost 0.061 ms a frame at rest against 0.187 posed;
  cut to, one that stands or sits is exactly where the posed one is, and one
  that walks within 25 mm at its worst joint.
- Each fixed step no longer works out a figure's joints for the drawing: the
  pose phase does, once for each of the two steps a frame is drawn from
  (#2093).
- `engine.shows(e, at, radius)` says whether a ball may be in any picture of
  the frame being made: the window's, the views drawn with it, their shadows
  and their traced reflections. `engine.on_view` is told before
  `engine.view_render` draws a view.
