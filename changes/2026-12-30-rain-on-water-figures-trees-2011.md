### Rain lands on water and on figures, and a tree lets a share of it through (#2011)

- Splashes stood on the bed under water that is seen through, and in deep water
  there were none. Anything drawn as water (`core.DRAW_WATER`) now has the rain
  land on its surface by itself, a sea on the waves of this frame. Water that is
  to let it through says `core.model_set_shelters(m, core.SHELTERS_NO)`.
- Drops went through a head and shoulders. The 32 figures nearest the eye, within
  40 m, keep it off by a box about each of their joints (`ae3d.bodyboxes`).
- It rained as hard under a crown as beside it. A tree in the wind now lets a
  quarter of the drops through, chosen by lot, and `core.set_crown_share(share)`
  says how many. `SHELTERS_YES` is as it was, all of it kept off.
- `skin.skeleton_box(s)` fits a box about the flesh of each bone and
  `skin.skeleton_box_of(s, i)` returns it, for anything that has a use for a
  coarse body.
- Crowds posed from a bank still let the rain through.
