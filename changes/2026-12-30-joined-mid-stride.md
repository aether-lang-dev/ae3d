### A figure joined in the middle of a step reads its footfall where its owner does

- A figure's saved state (`ikrig.feet_state_write`) has the place and the speed
  the feet were last solved at, and how far a release still holds each foot. A
  late joiner's first step read the ground ahead of its swing as if the figure
  stood still, and one tick of a stop was not the owner's to the last bit.
- `tests/test_net_anim.ae` names what is apart at the first tick that is.
