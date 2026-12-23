### A new engine culls by the frustum, as it said it did

- **#1742.** `engine.frustum_culling` read true on a new engine while the renderers drew everything: the value only
  reached them through `engine.set_frustum_culling`, a scene's view or the Rendering component. It is given to them as
  the engine is made. Found in a race scene that sent about 8 million triangles a frame with 0.71 million in view. A
  scene file that does not say is read as on too. `engine.set_frustum_culling(e, false)` turns it off.
