### The editor builds against today's aether-ui

- The editor builds against today's aether-ui again; CI's pin moves from
  e671b073 to c717d903.
  - `ui.width` and `ui.height` act inside a block now, and by handle they are
    `ui.style_width` and `ui.style_height`: 47 calls renamed, no size changed.
  - `import ui` names the toolkit's own backend sources, so
    `editor/build_editor.sh` no longer lists them (each was linked twice). The
    widget driver is asked for with `AETHER_UI_WITH_DRIVER`.
  - The editor's `reveal` is `open_parents`: aether-ui exports a `reveal` now.
  - aether-ui's 2D core moved to the ae2d package (its submodule `deps/ae2d`).
    The editor does not import it, so ae3d builds with that submodule empty.
