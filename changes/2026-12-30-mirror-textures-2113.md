### A mirror shows a surface's own textures (#2113, Vulkan)

- **Read at the hit.** What a ray reflection meets wears the colour, the glow, the
  roughness and metalness and the specular of its own textures, at the level the
  ray's width asks for, where it had a picture of 64 texels of the first two and
  one value all over of the others. A texture painted on while the game runs is in the mirror as it is.
  The ray sent at a glowing thing (#2125) reads the thing's glow map the same way.
- **One table of the textures**, which a shader takes one from by its number:
  `TextureTable` in `ae3d.shaderlib`, captured by a pixel shader as a texture is,
  with `texture_table_lod(table, uv, which, lod)`. On Vulkan it is a descriptor
  array (`GL_EXT_nonuniform_qualifier`); a processor run reads an array of
  pictures. `texture_table_on` is false on Metal and OpenGL, which have none: the
  small pictures stand in there.
