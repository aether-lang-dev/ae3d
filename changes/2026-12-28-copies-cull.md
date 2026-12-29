### Skinned copies are culled where they stand (#1823)

- On Vulkan an instanced model with a skeleton was culled by the skeleton's sphere at the bones, not by its copies: figures drawn as copies vanished in full view whenever the place the bones stand (often the origin) was off screen. `skin.skeleton_fit` wrote that sphere over the one fitted to the copies, before the cull read it.
- Copies posed from a pose bank keep the bounds of their own places (`core.model_fresh_bounds`), and their skeleton's bones, which pose none of them, are no longer walked in each pass.
- Copies drawn in the skeleton's own pose are bounded by that pose at each copy's matrix (`core.model_fit_copies`): the bounds follow the bones and the copies, and are worked out again only when one of them changed.
- tests/test_skin checks both, on the CPU.
