### A generator that imports `ae3d.quotegen` links without GLFW

- `quotegen.add_lit`, which writes a program's hooks into the scene's lit
  shaders, is `ae3d.quotelit`'s `quotelit.add_lit` now. It alone brought the
  engine in, and GLFW with it, for every generator of a screen pass. **A
  generator that calls it adds `import ae3d.quotelit` and changes the call's
  module name**; nothing else changes. `scripts/check_alone.sh` holds it.
