### Motion blur: a shutter time streaks the same at any frame rate (#1427)

- `engine_set_motion_blur_time(e, seconds)` gave each frame a share of the time over the frame's, held to the whole frame. Any time longer than the shortest frame then gave a share of one on every short frame, so the streaks followed each frame's length again: at 144 frames a second, 1/60 s did nothing. Live, with uneven frame times, the blur shimmered.
- The share is no longer held to the frame. A streak is the thing's speed times the shutter time, the way UE scales its motion blur to a target frame rate, and it is still held to `max_px`.
- `engine_motion_blur_share(e)` reads the share this frame gets. `test_engine_settings` checks that 1/60 s exposes 1/60 s of travel at 7, 16 and 50 ms frames.
