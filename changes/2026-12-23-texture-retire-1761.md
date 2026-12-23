### A texture let go no longer drains the device (#1761)

- **What was wrong.** Destroying a texture waited for the whole device first,
  and so did putting a new picture on the HUD's page. Paddock counted 15 such
  waits over seven car changes, the worst 214.6 ms inside a frame.
- **What it does now.** The image, its view, its sampler and its memory wait
  behind the frames in flight and the upload batch, as a mesh's buffers
  already did, and go when the last of them is done
  (`vkhost.image_retire`, `vktexture.retire`). The handle is free at once.
- **The HUD** has a descriptor set for each frame slot, so a new page or glyph
  atlas is named in a set no frame is reading. Its copy's staging buffer goes
  the same way, in place of its own bookkeeping.
- **What still waits:** the frame's own targets, the sky's tables and a
  canvas, which are remade on a resize or a rebuild along with other images.
- **Checked.** `tests/test_texture_release`: six textures let go in six
  frames, no wait, nothing kept three frames on. `tests/test_overlay`: a
  picture added in each of six frames, no wait, every one in its own colour.
  Both are clean under the Khronos validation layer. `vkdevice.idle_waits()`
  counts the waits.
- **In Paddock** (its own measurement: 2560x1440, 24 cars, 9 changes of driver
  a run, two runs each way): the frame of a change has a median of 47 and 55 ms,
  against 92 and 104 before; 6 device waits in 2,000 frames against 22.
