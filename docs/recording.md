# Recording a clip: frames and their sound

A clip for a trailer, a devlog or a replay's export is recorded the way
Unreal's Movie Render Queue and Unity's Recorder take one. While it records,
every frame advances the world by exactly 1 / fps, however long that frame
takes to draw. By default each frame is a numbered PNG. The mix
of every voice heard from the camera is written beside them to `audio.wav`,
sample-locked to the frames. The engine writes no movie: `ffmpeg` joins the
two.

![A frame of examples/race_track.ae recorded hidden, with its engine's sound](images/recording-race-track.png)

*Frame 30 of a clip of `examples/race_track.ae`, engine frames 60 up to 120,
recorded hidden: 60 PNGs and a 1.000 s `audio.wav` (48 000 sample frames)
with the car's V8 in it.*

## From the environment

No code is needed for a hidden run:

```
AE3D_HIDDEN=1 AE3D_RECORD=clips/strike AE3D_RECORD_FROM=60 AE3D_RECORD_TO=2s \
AE3D_FRAMES=130 ./build/race_track.exe
ffmpeg -framerate 60 -i clips/strike/frame_%05d.png -i clips/strike/audio.wav \
       -c:v libx264 -pix_fmt yuv420p -c:a aac strike.mp4
```

| knob | what it does |
|---|---|
| `AE3D_RECORD=<dir>` | Records from the first frame into `dir` (made if missing). |
| `AE3D_RECORD_FORMAT=pam` | Write numbered, uncompressed RGBA8 frames. The default is PNG. |
| `AE3D_RECORD_FPS` | The clip's rate. Default: `AE3D_TICK`'s rate, else 60. |
| `AE3D_RECORD_FROM`, `AE3D_RECORD_TO` | The span of engine frames written, in frames or in seconds with an `s` (`2.5s`). `TO` is not included. Reaching it stops the recording and gives the clock back. |
| `AE3D_RECORD_RATE` | The sound's sample rate. Default 48000. |
| `AE3D_RECORD_AUDIO=0` | The frames alone. |

`AE3D_RECORD` opens the sound on a headless mix, even over `AE3D_AUDIO=0`,
so a recorded run plays nothing aloud.

## From the game

```
record.start(e, "clips/strike")        // 60 fps; record.start_at(e, dir, 30)
record.span(e, 60, 120)                // engine frames 60 up to 120 only
...
record.stop(e)                         // or stopped at the span's end
```

`ae3d.record` wraps `engine.record_start`, `engine.record_span` and
`engine.record_stop`. `record.recording(e)` says whether a recording is
under way, and `record.written(e)` how many frames it has written.

## Recording without PNG compression

For short clips on a fast local drive, set `AE3D_RECORD_FORMAT=pam`.
Each [Netpbm PAM](https://netpbm.sourceforge.net/doc/pam.html) file
contains its dimensions and top-first RGBA bytes, including alpha.
At 1280 by 720 and 30 fps, allow about 105 MiB per second of footage.
The recording clock, frame numbers, audio and single-frame snapshots
stay the same. If a frame cannot be written, recording stops and reports
the failed path. Use the matching file extension when encoding the clip.

```sh
AE3D_HIDDEN=1 AE3D_RECORD=clips/quick AE3D_RECORD_FPS=30 AE3D_RECORD_FORMAT=pam \
AE3D_FRAMES=60 ./build/race_track.exe
ffmpeg -framerate 30 -i clips/quick/frame_%05d.pam -i clips/quick/audio.wav \
       -c:v libx264 -pix_fmt yuv420p -c:a aac quick.mp4
```

## What is written

- **Frames.** `frame_00000.png`, `frame_00001.png`, and so on (or `.pam`). The recorder reads
  the same image as `AE3D_SNAPSHOT` between the last draw and presentation. The HUD and the menus are in it, as the player sees them.
- **Sound.** `audio.wav`, 16-bit stereo PCM at the mix's rate. Each frame the
  recorder steps renders that frame's share of the mix: frame n covers
  samples n · rate / fps up to (n + 1) · rate / fps, so 800 a frame at
  48 kHz and 60 fps, and 1600 at 30 fps. Frames outside the span still step
  the mix, so a sound under way goes on through them, and the span's
  samples start where its first frame does. The sources are placed against
  the listener before a frame's samples are mixed, so its gains, pans and
  Doppler pitches are the ones the frame ended on.
- **The clock.** From the start, the world steps by 1 / fps (the recorder's
  own `AE3D_TICK`). At the stop, the tick it replaced comes back, or the
  wall clock. A frame held by the agent channel is not stepped and not
  written.

An engine driven by its owner (`engine.update`, the editor's loop) is
stepped and heard the same way. The owner draws, so it writes its own
frames.

Started on a run whose sound plays on the device, the frames are recorded
without `audio.wav`, and that is said once. Set `AE3D_RECORD` at the start
to have the sound rendered.

`tests/test_record.ae` holds this to numbers on a headless mix: 1/60 s a
frame whatever the owner's frame took, the clock given back at the span's
end, 30 frames at 60 fps written as exactly 30 × 800 sample frames with a
centred tone at its level, and 15 frames at 30 fps as 15 × 1600.
