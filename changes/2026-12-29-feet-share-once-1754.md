### Fixed

- **A get-up's feet are held as they stand while the stand takes over.** The
  weight a foot is given, already scaled by how upright the trunk is, was kept
  through a transition and scaled by it again at every step: planted feet at
  0.69 went to 0.47 as the get-up ended, and the step that brings them back
  under the body waited half a second for them (#1754).
