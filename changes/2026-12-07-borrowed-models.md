### Game objects

- A model an object borrows (`behaviour.object_set_model`) stays drawn when
  the object leaves the scene, by every way out: `engine.destroy` used to take
  it out of the renderer, while a roll back and `scene_remove` left it drawn.
  Its owner put it in the renderer and takes it out; a model the object owns
  still goes with it on every path (#1157). `test_gameobjects` holds both.
- `test_canvas` frees the shaders it makes, its camera and its light, on every
  path, so `leaks` reports none of its own (191 leaks before, #1222).
