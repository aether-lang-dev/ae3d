### Game objects

- A model an object borrows (`behaviour.object_set_model`) stays drawn when
  the object leaves the scene, by every way out: `engine.destroy` used to take
  it out of the renderer, while a roll back and `scene_remove` left it drawn.
  Its owner put it in the renderer and takes it out; a model the object owns
  still goes with it on every path (#1157). `test_gameobjects` holds both.
- `test_canvas` frees the shaders it makes, its camera and its light, on every
  path, so `leaks` reports none of its own (191 leaks before, #1222).
- `test_agent_checkpoint` holds the simulation from before its checkpoint and
  lets the falling body fall in stepped frames, so the roll back is checked to
  the height kept (to 0.1 mm, against 5 cm before), whatever the runner's speed.
  On a slow CI runner the agent took the checkpoint frames after the test read
  the height, and the check failed (#1225).
