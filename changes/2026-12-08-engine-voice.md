### An engine heard from its recording (#1262)

- `ae3d.enginevoice`: a recording of an engine and a track of its revs play
  the engine at the revs a car asks for. The recording's clear climbing
  pulls are read where the revs are, each 46 ms stretch at the revs wanted
  over the revs there; fresh starts placed by WSOLA (Verhelst and Roelands
  1993), overlaps crossfaded at constant power with the measured
  correlation (Fink, Holters and Zoelzer, DAFx 2016), one gain a pull.
- Steady revs never loop: the read runs on at the recording's pace and
  jumps, seeded and at random, to a pull holding the revs once it strays 4%,
  the jump blended over 93 ms (laid in one step, the level moved at the
  43 Hz step rate: 2.2% of its movement, now 0.87%).
- `audio.source_stream`, `stream_push`, `stream_queued`, `stream_underruns`:
  a source fed as it plays. `car.sound_recorded` gives a car its recorded
  engine, on and off load crossfaded at equal power over 80 ms
  (`car.sound_load`).
- Measured on a recording with known revs (`tests/test_engine_voice.ae`):
  played at its own revs it is the recording (0.9996 a window); pitch
  0.10% off swept (pitched at a stretch's middle, where it is heard: at
  its start, 0.5% flat) and within 1% in every window held; nothing
  repeating (0.20 against a loop's 0.99); roughness 0.12 swept, 0.15 held
  (the recording 0.17); no click, no gap, no underrun; 6.1 ms of work a
  second of voice. docs/audio.md, "An engine from its recording", with a
  spectrogram of the sweep.
- Loop banks (`enginevoice.Bank`, `car.sound_bank`): dyno loops tagged with
  revs and load, the two either side of the revs crossfaded at equal power
  on a log scale. Three loops ramped 4500 to 9500 rpm: pitch 0.08% off, no
  click at a crossfade or a loop's end, no gap.
- Engine events from the vehicle's state (`car.engine_events`,
  `car.sound_event`): SHIFT, LIMITER, BACKFIRE, each counted and, given a
  sound, played; the drive cut heard off load.
- `car.sound_levels`: the engine, squeal and wind balanced by the game (the
  engine's source was forced to full). The squeal eased (15 ms attack,
  120 ms release; `car.squeal_heard`): straight from each step's slip it
  clicked at every upshift (Paddock).
- The voice held to revs past every pull (held at 12500 and falling 13000
  to 11000 over pulls that end at 11500) and falling through one (11500 to
  7500 in 1.5 s, braking): pitch within 1%, no gap.
- A recorded engine brought to the made engine's full-throttle level
  (`voice_level`, `bank_level`); the wind 25 dB under it at 300 km/h by the
  cube of the speed through the air, eased over 0.1 s (it clicked at every
  shift, read along the nose; and sat 21 dB over a recording, Paddock).
