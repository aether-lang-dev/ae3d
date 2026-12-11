### GI probes see through cut-out surfaces (#1432)

- The probes' rays (`ddgi_trace_rq_vk.comp`, `ae3d.vkddgi`) traced every instance as opaque, so a hedge or a tree of leaf cards blocked the sky's light and bounced as a solid wall in the global illumination.
- They now walk their candidates as the shadow rays do: a cut-out triangle's hit is confirmed only where its cover keeps the texel (`cut_through`, the same table, `ae3d.vkcuts`, bound at the probes' set's binding 11).
- `tests/test_gi`: a sealed room's wall made a half-cut leaf card lights the far wall to 0.123 from the probes. It is 0.049 with the card solid and 0.217 with the wall gone; before this change it was 0.021.
