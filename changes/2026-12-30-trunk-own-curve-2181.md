### A figure stands as its actor stands: its own spine's curve, and its knees straight

- A capture's trunk is a straight stick, a figure's follows the curve of a spine. Retargeted, every bone between the hips and the neck was laid on the capture's straight line, so a figure on MakeHuman's skeleton stood with its pelvis tipped 14 degrees forward (seat out, back hollow, chest up) where the actor's was 6 back, and the UE5 mannequin with its own 21 back. The hips and the spine now turn from the figure's own rest as the actor's do from theirs: 6 back on both (`ae3d.retarget`, #2181).
- The hips were lowered until no leg was over 0.97 of its length, which is 28 degrees at the knee: every figure on a retargeted take stood with its knees bent 29 degrees where the actor's were bent 4. A leg may now be as straight as the actor's own is in that frame (#2184).
- Takes made for a figure change with both. Nothing to do in a game, but look at offsets it had added against the old posture.
