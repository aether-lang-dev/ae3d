### What a surface reflects, by texel

- glTF's `specularTexture` and `specularColorTexture` are read (#1829):
  `core.model_set_specular_maps(m, share, colour)` takes the share of all it
  reflects from one picture's alpha and the colour of what it reflects head on
  from another's red, green and blue. They ride in the array the anisotropy's
  picture is in, so they need no texture slot of their own.
