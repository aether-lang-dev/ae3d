### 2D pages have text, can be see-through on a model, and send only what changed

- `scene2d.text(page, face, words, x, y, size, paint)` puts a line of UTF-8 on
  a page in a TrueType font of the program's, kerned, as an item of its ae2d
  scene; `text_width` and `line_height` lay it out. A page's own text was not
  drawn before.
- `scene2d.see_through(page, model)`: a page on a model shows nothing where it
  has nothing, where that was black. The empty texels take the colour of the
  shapes beside them, so no edge has a dark line, near or in the mips.
- A page that changes sends the rectangles that changed, not the whole
  picture: a disc's new colour on a 320 by 180 page is 15,624 bytes, not
  230,400. `scene2d.sent_bytes` counts them.
- `engine.texture_update_parts` and `engine.paint_update_parts` do that for any
  picture of the program's, on Vulkan and OpenGL, a paint's mips made once.
