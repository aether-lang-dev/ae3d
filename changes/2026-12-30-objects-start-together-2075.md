### The scripts of a scene start together, under the loading screen (#2075)

- Every script on a scene's objects is told `start` before any of them is stepped or updated, as in Unity. Until now each was started right before its own first update: the second object started after the first had been updated, and `fixed_update` could come before `start`. One made later is started before its own first phase.
- They are part of the start: a world loaded in a game object's script is loaded under the loading screen (`engine.on_loading`), and its `engine.loading_step` counts. The same after `engine.load`.
