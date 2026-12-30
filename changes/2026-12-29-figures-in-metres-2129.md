### A figure is the same figure whatever unit it was authored in (#2129)

A centimetre rig is often exported with its joints at a hundredth of their size under a node scaled by 100. Everything that measures a walk in the joints' own units read a hundredth of it, and making an `ae3d.character` of such a file ended the program. `gltf.load` now takes an even scale above a skeleton into the joints' places, their inverse binds, the clips and the springs, once, as the file is read. Every node and every vertex stands where it stood; the joints are in metres. The six people of `resources/people` are such files, and are characters now. Their armatures are Z-up as well, and they step short for that (#2194).

If your own code sets the scale of a node *above* a skeleton by its number in the file (100), multiply the node's scale by yours instead: it is 1 after the load.

A capture given as a gait's start that never moves off, or as its stop that never comes to rest, is refused: `character.humanoid` gives null and `character.error()` names the file.
