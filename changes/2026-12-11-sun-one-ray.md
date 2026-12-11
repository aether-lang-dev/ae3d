### Soft sun: one ray a pixel a frame under a temporal pass (#1430)

- A sun with a size traced four rays a pixel every frame: 2.7 ms of scene time at 2560x1061 in Paddock. With TAA or DLSS on, it now traces one ray a pixel a frame and leaves the average to the temporal pass, as UE5 does for a directional light's source angle. With no temporal pass it still traces four.
- Each tap's radius now falls on a stratified ring jittered per pixel and per frame. One ray a frame then covers the whole disc over the frames the pass folds.
- The world block carries `sun_rays` in the padding before the wind, so no offset moves. `vulkan.renderer_sun_rays` reports it.
- In `examples/race_track` at 720p, the real sun's size added 0.037 ms of scene time with four rays and adds 0.003 ms with one. `test_ray_shadows` checks that the folded frame half-lights the soft edge as four rays did (566 vs 559).
