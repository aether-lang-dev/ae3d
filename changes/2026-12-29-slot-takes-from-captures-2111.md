### Added

- **A slot's takes can come from a capture.** In a `.usable` file, `loop from people/bent.bvh start 2.0 end 6.0 blend 0.5` plays four seconds of a `.bvh` recording at the slot, and `enter` and `exit` take one the same way. The capture is cleaned, put on the ground by its soles and stood where the figure stands. Its loop is brought round over `blend` seconds, its end going over into its beginning, so nothing jumps where it repeats. Figures of one skeleton share one take. `blend` works on a `.glb`'s loop too (#2111).
