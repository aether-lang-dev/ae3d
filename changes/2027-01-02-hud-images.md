### HUD images

- `hud.image_rgba` adds a named RGBA preview from memory and updates it
  in place. Both renderers pick up the change on the next overlay draw
  (#2320). Image and icon packing now copies whole rows and keeps the
  remaining shelf space available after a failed insertion.
