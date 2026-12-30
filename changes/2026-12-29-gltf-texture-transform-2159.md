### A glTF's pictures at the size and place its file gives them (#2159)

- `KHR_texture_transform` is read: a material's pictures scaled, turned or moved,
  or laid by the second UV set, are so in the mesh's UVs, at no cost when drawn.
  Bark that asked for a tenth of its picture was drawn over the whole of it.
- A material whose pictures lie by different UVs is drawn by its colour's and
  named in the scene's warnings, and so is every extension a file uses that the
  loader does not read.
