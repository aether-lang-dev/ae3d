### A surface in a ray reflection reflects by its own material (#1848)

- What a mirror's ray meets is lit with the surface's own specular
  (`core.model_set_specular`) and its own loss at a grazing angle
  (`core.model_set_grazing_loss`). It was lit as if every surface reflected 4 %
  head on and everything along itself, so a surface made to reflect nothing had
  a bright edge in a mirror.
- The record a ray reads is the same size: the three values share the float the
  roughness had, 8 bits each.
