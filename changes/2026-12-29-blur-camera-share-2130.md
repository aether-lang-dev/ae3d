### Motion blur: how much of the camera's own motion streaks (#2130)

`engine.set_motion_blur_camera(e, share)`, `AE3D_MOTION_BLUR_CAMERA` or the Rendering component's `motion blur camera`. At 1, the default, every frame is what it was. At 0 the ground stays sharp in any pan, turn or zoom and only what moves through the world streaks: a strategy view can keep long streaks on its runners and boats and still be read while the player pans.
