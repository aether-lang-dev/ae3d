### Prepare a team's strides before the people arrive

- `character.gaits_prepare(library, source, scale)` takes a loaded
  figure and its stature. The library keeps the same takes a character
  will use later. No game object, animator or physics world is needed.
  The caller can release the source on return. A batch can still share
  the motion inputs across statures (#1857).
- In a 24-car replay, preparing the called team's five sets took 812 ms
  during load. The largest scene update in the measured part of the
  race fell from 776 to 112 ms. The six mechanics' traces, finishing
  image and all 24 car reports matched.
