### Marks: an outline, and a model seen through walls (#1117, Vulkan)

- `core.model_set_outline(m, rgba, width_px)` / `model_clear_outline` draw an outline round a model (up to 8 px),
  and `core.model_set_xray(m, rgba)` / `model_clear_xray` its silhouette where something hides it; laid over the
  shown frame after the tone curve and FXAA, by their alpha. `core.model_marked` says whether a model is marked.
- The marked models (up to eight a frame) are drawn whole by the pick pipelines into a marks target of their own
  (`ae3d.vkpick`), and one full-screen pass (`ae3d.shaders.marks`) lays the outlines and the x-ray, which reads
  the scene's resolved depth. Nothing is drawn in a frame with no marks.
- `ae3d.vkpick`'s pass and pipelines are made once and shared; its target is made by size on its own. The marks'
  render pass is compatible with the pick's (same attachments and dependencies), ending ready to be sampled.
- `vkquote.pass_blended_new`: a quoted pass blended over what is there.
- OpenGL draws no marks.
- Measured by `tests/test_outline.ae` (Vulkan; lavapipe with validation clean).
