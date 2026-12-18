### Fewer depth and sun shadow draws on Vulkan

Adjacent opaque groups with the same face culling share a draw during the
solid prepass. Gaps, cutouts and two-sided boundaries keep their own ranges.
Each sun cascade also tests the two diagonal extents of the camera slice.
Both include the shadow filter footprint.

On the 8 by 6 City Rise drive at 1080p, the solid prepass fell from 3,550
draws to 763 per frame. Across four alternating runs per build, median CPU
time fell from 5.25 to 4.67 ms on the RTX 4070 Ti. The scene GPU time
stayed near 2.8 ms. These measurements isolate the prepass change.

For #1252, hold zombie_city at frame 90 with 20,000 figures at 60 Hz.
At both 12 m and 28 m the shadow map fell from 417 to 379 caster draws.
The other 284 draws and 316,996 scene triangles stayed the same.

| Shadows | Depth prepass | Scene draws including shadows | Pipeline binds | Material binds |
| --- | --- | ---: | ---: | ---: |
| Map | Off | 663 | 11 | 217 |
| Map | On | 663 | 18 | 217 |
| Ray | Off | 284 | 8 | 216 |
| Ray | On | 284 | 15 | 216 |

The seven additional binds with the prepass enabled come from three depth
binds and four extra switches in opaque shading. The 275 depth replays
are reported separately in frame.stats. The four budgets were recorded
with ae3d_bench at 1280 by 720 on an RTX 4070 Ti using the default prepass.
For the map path set AE3D_NO_RAYS=1 and AE3D_RAYS=0. For ray tracing
unset AE3D_NO_RAYS. The time checks compare only the same card and size.
