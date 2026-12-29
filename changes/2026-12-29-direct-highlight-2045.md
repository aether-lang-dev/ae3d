### A light's highlight has the strength the surface gives it (#2045)

- **Highlights are whole.** After the microfacet term a highlight was halved
  and faded towards a graze, where a real one grows; a surface with a
  reflectivity or a film of water was scaled by that instead, with a step
  between the two. The peak of the term was also cut at 10, where a surface of
  roughness 0.2 has 199, so paint, water and polished metal lost most of the
  sun they mirror. And how much the facets shade one another was one formula
  for lights and another for the surroundings. All of it is glTF 2.0's
  microfacet term now (the specification's appendix B, "Specular BRDF"),
  and nothing over it, the same for a light and for the sky's table.
- A white metal under an even light from everywhere, by lights and by the
  surroundings, holds it (`tests/test_direct_light`): the share it gives back.

  | Roughness | Before, by lights | Now, by lights | Now, by the surroundings |
  |---|---|---|---|
  | 0.2 | 0.19, 0.09 | 1.00, 0.99 | 1.00, 1.00 |
  | 0.5 | 0.41, 0.19 | 0.91, 0.84 | 0.91, 0.83 |
  | 0.8 | 0.25, 0.16 | 0.56, 0.65 | 0.56, 0.64 |

  Seen from in front, then aslant: before, worked out at a cosine of 0.95 and
  0.5; now, read off the picture at 0.9 and 0.4.

- **`model_set_reflectivity` is what a surface that is no metal reflects head
  on**, 0.16 of its square (the reflectance of Filament's document, "Reflectance
  remapping"): 0.5 is the 0.04 of plastic, stone and paint, and what a surface
  has that sets none; 1 is the 0.16 of a gem. It scaled the lights' highlight
  alone; the sky and the lights both follow it now.
- The surroundings' reflection in a rough surface is brighter too, by 2 percent
  seen from in front and up to 27 at a graze, since the table takes the same
  term.
- Highlights are stronger wherever a sun or a lamp is mirrored. A scene that
  made up for the dim ones, with a brighter lamp or a shinier surface, wants a
  look.
