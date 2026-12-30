### A figure's legs hang under its hips, whatever its file says (#2205)

- Some exporters' rigs hang the thighs from the root on the ground, beside the hips. A take made for such a figure moved its hips and left its legs behind, reaching after their feet: the three women of `resources/people` went at the speed asked and took no step.
- `gltf.load` hangs such legs under the hips. Every joint and every vertex stands where it stood, at rest and in the file's own clips, which are keyed again against the moving hips.
- If your own code turns or moves a thigh of such a figure by hand, it is now said in the hips' axes and not the root's.
- `anim.clip_hang` does the same for a clip of your own: a node's clip, said again for that node hung under another it stood beside.
