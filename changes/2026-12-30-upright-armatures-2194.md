### A figure whose armature is Z-up is loaded upright (#2194)

- An armature exported with its own up along z stands under a node that tilts it. `gltf.load` now takes that tilt into the joints, their clips and the springs, once, as it takes an even scale (#2129). Every node and every vertex stands where it stood; the joints are Y-up in their own axes.
- The people of `resources/people` are such files. The way ahead of their walks was read as its bounce, and they stepped a quarter shorter than the mannequin at the same speed (0.91 m a stride against 1.21).
- If your own code turns a node *above* a skeleton by its number in the file, multiply that turn by yours instead: it is none after the load. A node that an animation turns keeps its turn, and so does one that only faces the figure another way.
