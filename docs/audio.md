# Audio

`ae3d.audio` puts sound in the world (#415): sources on game objects, a
listener on the camera, four buses, over `std.audio`'s mixer (miniaudio,
vendored in Aether's standard library). Sound made as it is heard --
oscillators, filters, envelopes, effects -- is `ae3d.synth`'s
([audio-dsp.md](audio-dsp.md)), fed to the device through a stream source
here.

```aether
audio.attach(e)                                    // once, beside physics.attach
src = audio.source(car, "sounds/engine.wav", audio.EFFECTS)
audio.set_looping(src, true)
audio.set_distances(src, 2.0, 80.0)
audio.play(src)

audio.set_bus_volume(e, audio.MUSIC, 0.6)
audio.duck(e, audio.MUSIC, audio.VOICE, 0.35)      // the music under a line of dialogue
```

A volume, a source's or a bus's, is a linear gain of 0 or more, as
FMOD's channel volume and Unity's mixer groups take one: 2 is 6 dB up.
A far camera's mix is brought up to its loudness by its bus (#1551), and
a sound stated far under full scale by its source's volume (#1528).
The effects bus at 2 and 4 peaks at 2 and 4 times its level at 1
(test_audio).

## Sources and the listener

An AudioSource is a component, like Unity's: it is taken off with its
object, and its sound goes with it. Clips are WAV, MP3 or FLAC (OGG Vorbis
waits on aether#2364). A clip's encoded bytes are read once per path, and
each source decodes them as the mixer pulls, so a long ambience costs its
file's size, not its decoded one.

After the frame's updates, in the late phase, the engine places every
spatial source against the listener. The listener is the camera, or an
object given to `set_listener` (a player's head). `engine.update` runs the
late phase too, so the editor's engine places sources as the game's loop
does.

With fixed-step interpolation, source sockets and object listeners follow
the position and orientation shown for that frame. `source_position`
and `listener_position` use the same transforms during pose and late
updates. A microphone following a moving object in a pose callback can
use `core.model_drawn_transform` to stay in step with it. Reading the
latest physics transform there can give the microphone a different
velocity each frame even while it travels at the same speed as the source.
With interpolation off, placement uses the current world transforms.

When cutting to a moving listener, call
`set_listener_motion(e, object, velocity)` with its incoming world
velocity in m/s. Pass `null` for the camera. All sources use that
velocity for one placement, then measure movement from the new position.
An ordinary `set_listener` starts at rest. The last call before placement
wins, even when the listener stays on the same object.

- **Distance.** Full volume within `min_distance`, then `min / d`, the
  inverse of the distance (the physical falloff, and Unity's logarithmic
  rolloff). Held at its value at `max_distance` beyond that.
- **Pan.** Equal-power, from the source's direction across the listener's
  right: hard left at 90 degrees left, centred ahead and behind.
- **Doppler.** `f' = f (c - v_l.u) / (c - v_s.u)`, where `u` runs from the
  source to the listener, `c` is 343 m/s, and each velocity is its object's
  movement over the frame. `set_doppler` scales the shift (0 turns it off),
  and the pitch is kept between half and double. A sound that starts takes
  the lesser of its last two frames' speeds: a source kept for many short
  sounds can be put anywhere and played in the same frame, and one that was
  already going is pitched from its first frame.

### Pitch during a close pass

For a car, aircraft or other fast, continuous sound, opt in with
`audio.set_emission_doppler(src, true)`. This uses the wave's direction
when it reaches the listener. The default uses the line between the
objects at their current positions. Both use the same
[velocity projections](https://labs.phys.utk.edu/mbreinig/phys221core/modules/m12/doppler_effect.html)
and respect `set_doppler` and the spatial share.

For example, at 80 m/s directly abeam of a stationary microphone, the
sound arriving now was emitted while the source was approaching. A
1 kHz tone is still about 1,058 Hz. Its original pitch arrives one
travel time later, about 22 ms at 7.5 m.

The estimate assumes straight, steady motion through still air during
propagation. At or above sound speed it uses the default direction.
Only pitch changes. The setting leaves gain, pan and playback timing
alone. A standalone impulse still starts immediately. Leave this off
when the sound generator already accounts for the entire moving path.

### A separate stereo viewpoint

A microphone can stand across the road from a camera. To place
direct sounds on the side shown in the picture, call
`set_pan_view(e, origin, right)` with the view's world position and
right vector. The engine copies both values and normalises the axis.
Update them as the view moves or turns. An invalid axis, non-finite
pose or missing audio system returns false and leaves the previous
setting in place.

A playing sound glides to its new stereo position over the same
interval as its gain. This also applies to camera cuts. A new sound
or a replay starts at its own pan immediately. `pan(s)` reports the
target while the mixer moves there.

The override belongs to this audio system until `clear_pan_view(e)`
or teardown. Changing the listener keeps it. With no override, pan
follows the listener as usual. A source at the pan origin is centred.
The physical listener still determines distance and Doppler, including
when it coincides with the source. View motion changes no pitch.
Spatial share scales the direct pan as usual and explicit reflection
pans retain their own bearings.

A source that is not spatial (music, a voice in the player's head) plays
centred at its own volume.

A source sounds from its object's origin, or from a point on the object
given to `set_offset` (metres in the object's frame, turned with it), so one
object carries several sources where they are: a car's exhaust outlets, its
intake, each tyre. `source_position` is where it is heard from in the world.
As Unreal's components on a vehicle's sockets and Wwise's multi-position
emitters.

Use `set_offset` for a moving emitter such as a sliding door handle.
Its motion contributes to Doppler. Use `set_emission_offset` when sound
is distributed over a body and the balance changes, for example between
two contact patches. It takes the same local metres. Pan and distance
follow the new point. Doppler follows the physical motion of that point
on the body, including rotation, and ignores the change in balance.

A source's gain is ramped through the frame to the frame's new value,
never set in a step. Set once a frame, a moving source's gain went up and
down in steps the frame apart. At 20 frames a second that is a level moving
at 20 Hz, which the ear hears as roughness, and every car in a passing pack
carried it. Mixers interpolate a volume over their next buffer the same
way (Wwise's and FMOD's volume ramps). Each ramp starts from the gain the
last one went to. A fade is taken up when the sound is next mixed, so a
source placed twice before it was first heard began its second ramp from
full volume, and twenty cars at a race's start clipped for 43 ms.
A sound played again after it stopped comes in at its gain at once, as a
new sound does. Ramped from where it stopped, a thunder voice reused for a
nearer strike rose from the last strike's level through its first frame.

### Filters and reflections (#1544)

A source has two filter stages and four delayed taps, over std.audio's
(Aether 0.1008, aether#4082). Both are off until set, and a source never
given one mixes as before.

```
// The air over 500 m: a high-shelf taking the highs (the game's fit).
audio.set_filter(src, 0, audio.FILTER_HIGH_SHELF, 2000.0, 0.7071, -30.0)
// The pit wall's reflection: the image source's extra path over the speed
// of sound, its gain by the two paths and the wall's share, its pan.
audio.set_tap(src, 0, (image_path - direct_path) / audio.SPEED_OF_SOUND * 1000.0,
              direct_path / image_path * 0.6, image_pan)
audio.set_tap_filter(src, 0, audio.FILTER_LOW_PASS, 6000.0, 0.7071, 0.0)
```

- **Stages.** `set_filter(src, stage, kind, hz, q, gain_db)`. Stage 0 or 1,
  each `FILTER_LOW_PASS` or `FILTER_HIGH_SHELF` (the RBJ cookbook's), or
  `FILTER_OFF`. They are for the air's absorption by distance (ISO 9613-1),
  fitted onto a low-pass and a shelf.
- **Taps.** `set_tap(src, index, delay_ms, gain, pan)` and
  `set_tap_filter(src, index, kind, hz, q, gain_db)`, taps 0 to 3. Each tap
  is the source heard again up to `TAP_MAX_MS` (2 s) later, with its own
  pan and one filter stage. One tap is one image source, a reflection off
  one of the scene's large faces: the early reflections of Wwise Reflect
  and Steam Audio.
- **What a tap reads.** It reads the source after its placed gain, its
  Doppler pitch and its stages. So its gain is relative to the direct
  sound: an image path r' against the direct path r is r / r' times the
  face's share. Its pan is where the image source lies.
- **Moving.** Every setting glides to its value over 50 ms in the mixer. A
  delay moved every frame therefore moves steadily, and its rate of change
  is the image path's Doppler over the direct one's, to first order.
- **Stopping.** After `stop`, the taps sound on until the longest delay
  drains. `is_sounding` is true until then, while `is_playing` is already
  false.
- **Kept.** The settings stay with the source, and a sound loaded again
  for a new clip takes them on. On an engine with no sound they are kept
  and not checked. With one, a setting std.audio refuses returns false and
  is not kept.

## Buses

MUSIC, EFFECTS, AMBIENCE and VOICE are `std.audio` groups, each with a
volume that multiplies its sources'. `duck(e, bus, under, amount)` lowers
`bus` to `amount` of its volume while any source on `under` plays, easing
in and out over a quarter of a second.

### A limiter on the whole mix (#1340)

The buses sum, and a sum past full scale clips. Twenty engines, each at a
level that is right alone, go past it several times a minute.

```
audio.set_limiter(e)                               // before anything plays
audio.set_limiter(e, -1.0, 200.0)                  // its ceiling in dBFS, its release in ms
```

No sample leaves the mix over the ceiling, however many sources sum past
it. It is std.audio's limiter (aether#4020), on what the buses sum to. It
is off until asked for.

- **It looks 5 ms ahead** and brings the gain down in a straight ramp, so
  it is down as the peak arrives. Every channel gets the same gain, so
  nothing moves from side to side.
- **It holds the gain for 50 ms** after a peak. A tone of 20 Hz has a peak
  one way or the other every 25 ms, so on a steady tone the gain stands
  still and does not pump with each cycle. A hold as long as the period of
  the lowest frequency is what keeps the bass from distorting (Faust's
  `compressors.lib`, `limiter_lad_N`).
- **It lets go** with the time constant given, 50 ms unless said. A level
  that moves faster than about 15 Hz is heard as a change of timbre
  (Vassilakis and Kendall 2010, cited in the same place). A time constant
  over 10.6 ms stays under that, and 50 ms is at 3.2 Hz. A longer one is
  smoother and keeps what follows a loud sound quiet for longer.
- **Under the ceiling it does nothing.** The mix is the one without it, bit
  for bit, 5 ms later (`limiter_delay`).
- **Turn it on before the sound starts.** Turned on or off while sources
  play, the mix shifts by those 5 ms at once. A recording made with it on
  has its sound 5 ms behind its frames.

It is a guard, not a level. A mix that is in it all the time is too loud
for its buses. `limiting` says whether it is on and `clear_limiter` takes it
off. A program has one mix, so two engines heard at once share its limiter.
`tests/test_audio_limiter` holds all of this sample by sample.

## Devices

`attach` opens the sound device. `AE3D_AUDIO=0` opens none and every call is
silent. A machine with no device runs as if `AE3D_AUDIO=0` were set.
`AE3D_AUDIO=headless`, or `attach_headless(e, rate)`, opens a mix that only
advances when it is rendered (`std.audio.render`). That is how a mix is held
to numbers, the way a frame is held to pixels. `audio.attach_silent(e)`
attaches with nothing open, as `AE3D_AUDIO=0` does, and `audio.sounding(a)`
reads whether anything is heard: a device or a headless mix. What makes
sound itself checks it: with nothing open, ae3d.car makes no voice (#1358),
so a hidden measuring run costs what the game does with its sound off.

### Reading between samples (#1658)

A source played at another rate than the mix, at a pitch or with a Doppler
shift is read between its samples, through `std.audio`'s band-limited
windowed sinc (`audio.RESAMPLER_SINC`): a 44,100 Hz stream in a 48,000 Hz
mix, and a source at pitch 0.9 (going away at 38 m/s), keep 15 kHz within
0.1 dB of 1 kHz (`tests/test_audio_resample.ae`).

`audio.set_resampler(audio.RESAMPLER_LINEAR)` before `attach` reads it by a
straight line instead, as every mix was before Aether 0.1017. Its
response is a sinc squared: the same two lose 3.44 and 2.88 dB at their top. The choice is the next attach's, and is refused while
one is open.

What it costs goes by the pitch: its kernel takes 32 of the source's
samples at a pitch of 1 or below, 64 at 2 and 256 at 8, so that nothing
folds back. A loop is made so that it plays at a pitch near 1. The mixer
steps a pitch by a thousandth (aether#4266), so a loop made to be played far
below 1 steps where it should glide: at a tenth, by 1 %.

### Sources nobody hears (#2033)

A source costs the mix the same whatever its volume. Given a floor, one
nobody can hear is paused:

```aether
audio.set_floor(src, 0.0001)      // 80 dB under full scale; 0, the default, is never
audio.resting(src)                // whether it is paused now
```

- **A loop** rests once its peak in the mix, its largest sample by its gain,
  has been under the floor for a quarter of a second. It is ramped to nothing
  first, and comes back ramped up from nothing over a frame, where it would
  have been by then to the millisecond.
- **A stream** rests once its queue has been empty that long, and plays again
  in the frame that finds something in it.
- A sound that is neither runs to its end as before.

To everything else it plays on: `is_playing` says so, a bus stays ducked
under it, and its gain, pan and pitch are followed. Leave loops that must
keep together to the sample, the layers of one piece of music, without a
floor. `ae3d.car` gives one to its engine, squeal, wind and ground loops and
to its outlets, so a virtual voice costs the mix nothing.

## Measured

`tests/test_audio.ae` uses a headless engine stepped by hand and a
constant-sample tone, so a rendered block's peak is the gain and the pan
exactly:

| What | Number |
|---|---|
| Distance (min 2 m, max 40 m) at 1, 2, 4, 8, 40, 80 m | gain 1, 1, 0.5, 0.25, 0.05, 0.05, in the gain applied and in the rendered peak |
| Dead ahead | 0.35353 each side: the tone's 0.5 times cos(pi/4) |
| 90 degrees right | left 0, right 0.49997 |
| Crossing in front, -4 m to +4 m | pan rising monotonically from left to right, equal sides at the middle |
| A car passing at 30 m/s, 5 m aside | 1.09571 coming (the formula's 1.09572), 0.919662 going (0.919663) |
| Effects bus at half volume | the effect at half, 0.17677; the music untouched |
| Two centred sources | 0.70706, the two summed |
| Music ducked under a voice to 0.35 | 0.35 while the voice plays, 1 after it |
| Placed twice before it is first mixed, 40 m off | its first 2.5 ms at 1.000 of its gain (19.98 ramped from the fade's own level) |
| Moving away at 20 frames a second, 4 m to 8 m | the level's largest move in 2.5 ms 0.09 of a frame's change (1.82 set in steps) |
| Low-pass stage at 4 kHz, Q 0.7071, on 1 kHz and 8 kHz tones (#1544) | 0.998215 and 0.210561 of their RMS, the bilinear Butterworth's 0.998215 and 0.210561 |
| Tap at 100 ms, half gain, centred (#1544) | 0.530298 playing (direct 0.35355 + tap 0.17678); 0.176766 from 20 to 70 ms after the stop; 0 from 110 ms; `is_sounding` true at 20 ms, false at 130 ms |
| 258 sources placed | 0.023 ms a frame at worst |

## The world's sounds

`ae3d.worldsound` (#566) gives the engine's own systems a voice:

```aether
ws = worldsound.attach(e)              // after physics.attach
worldsound.follow_weather(ws, w)       // rain, wind, thunder
worldsound.car(ws, vehicle)            // an engine pitched by the car's speed
worldsound.hits(ws, true)              // physics contacts
```

The sounds are made in Aether, not read from files, so a program needs no
assets for them and every run hears the same samples:
- **Rain:** two seconds of lightly smoothed noise, looped.
- **Wind:** four seconds of heavily smoothed noise swelling twice, looped.
- **Thunder:** three seconds of low noise that cracks in and rolls off;
  from a strike past 2 km (`NEAR_THUNDER`), lower noise that swells in over
  a third of a second and rolls on, with no crack.
- **Engine:** one exact cycle of a 50 Hz tone and five harmonics, looped.
- **Hit:** an eighth of a second of noise dying away.

Rain, wind and thunder play on AMBIENCE and are not spatial. Engines and
hits play on EFFECTS, placed where they are.

- **Rain.** By how many mm an hour fall (`weather.rain_rate`) and what they
  fall on (#1943): 10 dB for each tenfold, 1 at the 25 mm an hour of a
  weather's rain at its full intensity, and so 1.41 in a storm at its own.
- **Wind.** Its volume is its speed over 25 m/s; a storm gusts at 1.8 times
  its wind. Rain and wind come and go with a weather that changes
  (`weather_turn`).
- **Thunder.** Each lightning flash now records how far off it struck, half
  a kilometre to six (`weather_strike_distance`). Its thunder is heard that
  distance over 343 m/s later, at a volume of 1000 / d, kept between 0.15
  and 1. `thunder_last_distance` and `thunder_last_far` say which strike
  the last one heard came from, the frame `thunder_started` counts it.
- **Engines.** The pitch is 0.8 + 0.05 times the speed, at most 2.4.
- **Hits.** A frame keeps its strongest physics contacts, at most four
  (`MAX_HITS`), and starts them at their points. Volume is the approach
  speed over 8 m/s, and a harder strike is pitched lower.

The rain's law is Miller's: dB(A) = K + 10 log10 of the rate, as National
Grid's TGN(E)322 (2021, appendix B) prints it. Until #1943 the volume was
the weather's intensity, so rain at a tenth was 20 dB under full rain where
it should be 10. What it falls on is K, 3 dB from each to the next:

| `set_rain_ground` | dB(A) at 1 mm an hour |
|---|---|
| `ON_SOFT_GROUND`: bare porous ground, snow, a lawn, a meadow | 38 |
| `ON_HARD_GROUND`: bare hard ground or a road and its puddles, conifers, grain (the default) | 41 |
| `NEAR_TREES`: a few trees in full leaf, 15 to 90 m off | 44 |
| `BESIDE_WOODS`: many of them, from 15 to 30 m | 47 |
| `AMONG_TREES`: all round | 50 |

The made rain peaks at half of full scale at a volume of 1. A storm at its
full intensity on hard ground peaks at 0.71, and among trees at 2, which
clips by itself: turn `audio.set_limiter` on, or give the rain a level under
1 (`set_levels`).

A game with some of the weather's sounds of its own says how much of each is
heard, and it is kept until said again:

```aether
worldsound.set_levels(ws, 0.0, 0.0, 1.0)            // rain, wind, thunder: the thunder alone
worldsound.set_rain_rate(ws, 4.0)                   // mm an hour, in place of the weather's
gain = worldsound.rain_volume(4.0, worldsound.ON_SOFT_GROUND)   // for a rain of the game's own
```

A game with weather sounds of its own plays them on the same clock (#631):

```aether
worldsound.set_weather_sounds(ws, "rain.wav", "wind.wav", "thunder_near.wav", "thunder_far.wav", 2000.0)
```

Each path replaces the made sound (`""` keeps it). Thunder from a strike
nearer than the distance plays the near clip, further off the far one.

`tests/test_worldsound.ae` checks each of these headless:
- rain at half its intensity is gain 0.707, and 0 cleared; wind at 10 m/s is
  0.4;
- ten times the mm an hour is 10 dB more in the mix, and each ground 3 dB;
- with the rain and the wind at 0 the mix is empty until the thunder;
- the rain is in the rendered mix;
- a strike 5,981 m off is heard after 17.45 s (17.44 s by the speed of
  sound, within a frame);
- the engine pitch is 1.30456 at 10.09 m/s, exactly 0.8 + 0.05 v;
- twelve dropped crates are heard 25 times, never more than 4 in a frame;
- a game's rain clip, every sample 0.2, peaks at 0.1414 in the mix at full
  rain (0.2 centred); its near thunder at 0.6 and far at 0.3 play as 0.424
  and 0.212 over their volumes.

## An engine from its recording

A synthesised engine sounds like a synthesiser. `ae3d.enginevoice` (#1262)
plays a real one: give it a recording of the engine revving and a track of
its revs through that recording, and it plays the engine at whatever revs a
car asks for, as it drives.

![The voice swept from 5000 to 11000 rpm over four seconds: each harmonic of the engine is a bright line rising with the revs, and the dashed line along each is where the revs asked put it.](images/engine-voice.png)

*Four seconds of the voice, revs swept from 5000 to 11000 rpm, as a
spectrogram: time across, 0 to 2400 Hz up, 60 dB of level from ink to
white. The dashes are the revs asked, at the sound's order and its
harmonics; the voice's harmonics lie on them. The recording is the test's
own, made with known revs (`AE3D_VOICE_PICTURE=file.png
./build/test_engine_voice` draws it).*

```aether
v = enginevoice.voice_new(samples, frames, 44100, times, rpms, clears, points, 2.5)
car.sound_recorded(c, 10, v, null, 44100)    // the car's engine, from now on
```

The track is a pitch tracker's output: times, revs, and how clear the pitch
was there (0 to 1). `order` (2.5 above) is how often the sound repeats a
revolution: a four stroke V10 heard from one bank. A car plays the voice
through a stream source (`audio.source_stream`), made as the game's time
goes: each physics step makes its own length of the voice, its revs going
from the last step's to this one's, so a slow frame's voice follows the revs
through it rather than holding its first step's (#1325). How much it makes is
`audio.stream_owed`'s to say, below. `car.voice_late(c)` is how long after its
throttle the engine is heard, and `car.voice_silence(c)` the seconds of
silence a player heard in it, its queue run dry in a long frame. Its load crossfades an on-load and an off-load voice at equal power over 80 ms
(`sound_load` says where it is). Reading the track from a recording is the
game's tool; the engine knows no game.

How it plays, and why:

- **The recording's own sound, running on.** One engine cycle looped is a
  buzz; stretches pulled from all over the recording every 23 ms are a
  rattle, their timbre moving at 43 Hz, which the ear hears as roughness
  (Zwicker and Fastl). So the voice reads one *pull* (a run of clear,
  climbing track points) where its revs are, each stretch read faster or
  slower by the revs wanted over the revs there.
- **In time with the revs.** A stretch is pitched to the revs asked at
  its middle, where it is heard, not at its start: pitched as it starts,
  a sweep lagged the revs by 23 ms and came out 0.5% flat.
- **Joined without a seam.** Stretches of 46 ms overlap by half. A fresh
  start is placed where its waveform best continues what is out (WSOLA,
  Verhelst and Roelands 1993), and every overlap is crossfaded keeping its
  power, a² + b² + 2ρab = 1 with ρ measured (Fink, Holters and Zölzer,
  DAFx 2016). Hann fades alone dip two stretches' noise 3 dB each time.
- **Steady revs never loop.** A car holds its revs all the time, and a held
  stretch would loop. The voice reads on at the recording's pace, its pitch
  brought to the revs, until the revs it reads stray 4% off; then it jumps
  to a pull holding the revs, chosen and entered at random (seeded, so a
  replay is exact), the jump blended over 93 ms.
- **Past the top pull, the firing itself.** No pull reaches revs above
  the recording's top one, and stretching the top pull further sharpens
  its timbre until it rattles (#1327). So at `new` the voice measures the
  harmonic envelope of the top 10% of the top pull (48 orders of the
  firing), and above it blends in a firing layer: those harmonics drawn at
  the revs asked, rising over 20% past the top to the share of the power
  `voice_set_firing` asks. It is off until a game asks: at 0.75, one car
  in a race reads smoother (0.139 against 0.182 at 20 frames a second),
  but a 20-car field reads rougher (0.377 against 0.303). On a real car's race trace the
  roughness above the top fell from 0.172 to 0.138, the same as within
  its pulls. The voice with the layer is exactly as loud as the recording
  alone at the same revs. Its power is held to the recording's, both
  eased over 0.3 s, which is too slow to carry any roughness. The layer
  and the recording share their harmonics, so they add coherently, by as
  much as their phases happen to line up. Unmatched, a 20-car field on its
  limiters at the start read up to 3 dB louder and clipped. As read from
  the top pull, the layer's own level held 0.14 to 1.37 of the voice's
  across eight recorded engines, and a car bouncing on its limiter across
  the blend rose and fell up to 6 dB at half the frame rate. With the
  layer, those eight engines now read 0.91 to 1.08 of the recording alone
  in the blend and 0.98 to 1.00 past it. A layer phase-locked to the
  recording's harmonics was tried and dropped: locked to a recording
  stretched past its top, it took on the recording's grain-rate phase
  jumps (roughness 0.589).

`tests/test_engine_voice.ae` makes a recording whose revs are known (three
pulls with gear changes, ten harmonics and noise) and holds the voice to:

| Check | Measured |
|---|---|
| Played at the recording's own revs through a pull | each 46 ms window matches the recording at 0.9996, its level 0.995 of the recording's |
| Swept 5000 to 11000 rpm in 4 s: the pitch heard against the revs asked | 0.10% off in the middle, 0.22% at worst |
| Held at 7500 rpm for 6 s: the pitch | 0.33% off in the middle, every window within 1% |
| Held: anything repeating (the level's autocorrelation, 0.05 to 1 s) | 0.20, where a 0.3 s loop reads 0.99 |
| Held: the level moving at the 43 Hz step rate | 0.87% of its movement (bound 1%; the recording's own 0.58%) |
| Roughness (level movement at 20 to 100 Hz) | swept 0.12, held 0.15; the recording 0.17 |
| Past the top pull, to 1.4 times its revs (#1327) | pitch 0.22% off; roughness 0.036 with the firing layer, 0.720 without |
| Held in the firing layer's blend (1.1 times the top) and past it (1.3) | level 0.999 and 0.975 of the recording alone there (bound 0.5 dB; unmatched 1.031 and 0.941) |
| Clicks and gaps | largest sample step 0.20 (the recording's 0.24); quietest 5 ms 0.80 of the middle |
| Through a headless mix's stream source | no underrun |
| Cost | 6.1 ms of work a second of voice |

### Loop banks

The other way racing games build an engine is FMOD's and Wwise's engine
templates: loops recorded on a dyno at a ladder of steady revs, on load and
off. `enginevoice.Bank` holds them; the two loops either side of the revs
play, each pitched by the revs over its own, crossfaded at equal power by
where the revs lie between theirs on a log scale, so the blend is even in
pitch. A silent loop keeps its place and comes back mid-loop.

```aether
b = enginevoice.bank_new(44100)
enginevoice.bank_add(b, on_4000, frames, 4000.0, true)   // ...a loop a rung, on load
enginevoice.bank_add(b, off_6000, frames, 6000.0, false) // and off load
car.sound_bank(c, 10, b, 44100)
```

A loop must be cut to loop, a whole number of cycles, as a dyno loop is
delivered; the bank does not hide a seam. Three loops at 4000, 7000 and
10000 rpm ramped from 4500 to 9500 rpm in 4 s: the pitch 0.08% off the revs
in the middle, 0.17% at worst; the largest sample step 0.23 against the
loops' own 0.22; the quietest 5 ms 0.80 of the middle.

### A field of cars on one recording (#1379)

The analysis of a recording (its pulls, their gains, the top pull's
harmonics) is made once and shared read only; each car plays a light voice
of its own, as Wwise's voices play a SoundBank's media and FMOD's channels
a sound:

```aether
rec = enginevoice.recording_new(samples, frames, 44100, times, rpms, clears, points, 2.5)
v = enginevoice.voice_of(rec)                // a car's voice: its own read, oscillators
car.sound_recorded(c, 10, v, null, 44100)
// ... enginevoice.voice_free(v) for each car, then recording_free(rec)
second = enginevoice.bank_share(b)           // a second car on the same dyno loops
```

A voice of a recording plays what a `voice_new` of its own would, sample
for sample; it is made in 16 us against the analysis's 23 ms (the test's
recording; 40 ms for Paddock's 12 s one), so twenty cars cost one analysis.
The recording outlives its voices. A shared bank plays its source's loops
with places of its own; a bank shared from takes no more loops. `car.sound`
makes its engine, squeal and wind loops once for every car.

### One engine over several recordings (#1552)

No one recording holds every rev a car races: Paddock's period V10 holds
3,935 to 9,256 rpm, and a lap runs 4,072 to 14,013, so 0.92 of its time on
the throttle was the top pull read up to 1.5 times fast. A blend plays one
engine from several recordings of it, each over its own revs, as Wwise's
blend containers play their children over a game parameter and FMOD's
multi instruments theirs: rev-banded recordings are how commercial engine
sound is built.

```aether
low = enginevoice.recording_new(...)         // each recording analysed once
high = enginevoice.recording_new(...)
b = enginevoice.blend_new()
enginevoice.blend_add(b, low)                // the first sets the level
enginevoice.blend_add(b, high)
car.sound_blended(c, 10, b, null, 44100)     // or blend_render(b, rpm, out, n)
// ... blend_free(b), then recording_free each
```

- Each recording plays through a voice of its own, reading its own pulls.
  Which one plays: the one whose pulls hold the revs. Between two the
  handover is at the middle of their overlap (or of the gap between them),
  and it holds BAND (4%) either side, never past either one's pulls, so
  revs held on it are not handed back and forth.
- The change is blended as a jump between pulls is: over FADE_STEPS steps
  (93 ms), the recording left behind playing on beside the new one at the
  power of either. One plays, and two only while handing over: two
  recordings at the same revs all the time would beat, their harmonics at
  the same frequencies and their phases their own.
- Each recording is brought to the first one's level (`voice_level`), so a
  car is as loud on either; the firing layer (`blend_set_firing`) is the
  top recording's.

test_engine_voice makes two recordings of one engine, 3,000 to 8,000 rpm
with all its harmonics and 7,000 to 13,000 with the odd ones only at half
the scale, and holds the blend to them:

| | |
|---|---|
| under the handover (3,500 to 7,000 rpm) | the low recording's own voice, sample for sample, at the first's level |
| held at 11,000 rpm | the high recording: even harmonics 0.0004 of the first four's power (the low one pitched up: 0.32), level 0.0589 against 0.0602 under the handover |
| swept 4,000 to 12,000 in 4 s | handed over once, the pitch 0.13% off in the middle, no click, the quietest 5 ms 0.84 of the middle |
| held on the handover, 1% either side at 3 Hz | no handover in 3 s (18 with no hold either side) |
| a car pulling in second | heard from the blend with no underrun |

### Each bank from its own pipe (#1477)

An engine whose banks each have their own exhaust is heard from each
outlet: a recording (or a bank) per outlet, each on its own stream at its
point on the car, all made at the car's revs and load. Summed to one stream,
a cross-plane V8's banks fill in each other's uneven beat: its burble is 0.53
of one bank's sound and 0.00003 of the two summed, a flat-plane V8's figure
(Paddock, from paddock.exhaust's banks listened to one at a time).

```aether
car.sound_recorded(c, 8, left_bank, null, 44100)           // the first outlet
car.sound_outlet_place(c, 0, core.vec3(0.0 - 0.45, 0.25, 0.0 - 2.1))
car.sound_outlet(c, right_bank, null, core.vec3(0.45, 0.25, 0.0 - 2.1))
// car.sound_outlet_bank(c, b, local) for a bank of dyno loops
```

Up to `car.OUTLETS` (4). The engine's level is the outlets' together,
summed as unrelated sounds (their powers): two outlets of the same voice
are each 1/sqrt(2) of one, so a car is as loud from two pipes as from one.
Behind the car at 6 m, pipes 0.9 m apart pan to -0.11 and 0.11, and neither
stream runs dry (`tests/test_engine_voice`). `sound_recorded` or
`sound_bank` again keeps the first outlet's stream and takes the others
away; `car_free` takes every outlet's.

### A field of cars: the voice budget (#1514)

Every outlet's voice is made sample by sample on the game's thread, its on
and off loads both. A voice from Paddock's modelled V10 costs 1.2 percent
of a core, so a field of ten cars heard from three outlets each (60 voices)
took 0.72 of a core, and the race ran at almost no frames a second. As
UE5's sound concurrency (16 a sound by default) and FMOD's and Wwise's
virtual voices do it, the car makes only the outlets the listener hears
loudest, at most `car.VOICE_BUDGET` (16) across every car. "Loudest" is the
outlet's level in the mix (its volume times its sound's own level, #1527)
times the distance law the mixer places it by. The rest
are virtual: their revs and load are followed and nothing is made, and
they are made again from where the engine is when they are heard again.

```aether
car.set_voice_budget(12)        // 0 makes none; car.voice_budget() reads it
car.voices_made()               // outlets made now, across every car
car.voices_virtual()            // and virtual
car.outlet_made(c, k)           // whether car c's outlet k is made
```

- With nothing open (`audio.sounding` false: `AE3D_AUDIO=0` or no device), no outlet is made, whatever the budget (#1358). Six cars with two outlets each: a second of steps 30.4 ms before, 6.7 ms now.
- By default an outlet heard under `car.AUDIBLE_FLOOR` (60 dB down)
  stays virtual regardless of the budget.
- To hear a distant field, call `car.set_group_audibility(true)`.
  This global setting uses the same RMS floor across the engine outlets.
  It adds their squared level estimates before ranking. To qualify, the
  total must reach the floor squared and each candidate must contribute at
  least that threshold divided by the number of active outlets. Muted
  outlets and those with no sound open contribute neither power nor count.
  Twelve outlets each at 0.0004 RMS qualify together. Two alone stay
  virtual. The loudest eligible outlets take the usual budget without a
  gain change. The mix can still be quieter than the estimated field if
  some of its voices do not fit. Read the setting with
  `car.group_audibility()` and restore the default with
  `car.set_group_audibility(false)` (#2260).
- One ranked out is kept `car.VIRTUAL_HOLD` (0.25 s) before it goes, so two
  cars passing at the budget's edge do not trade places every step. While
  it is held, the made count can be over the budget by the outlets held.
- Going virtual, its last chunk fades out, so its stream runs dry in
  silence. Made again, its first chunk fades in.

Six cars in a line 30 m apart, each from two outlets (12), through a budget
of 4: the two nearest cars' outlets are made and the rest virtual. With the
ear moved beside the last car, its outlets and the next car's are made, and
the first car's go after the hold. A second of the field costs 32 ms of
work through the budget against 63 ms with all twelve made (headless mix,
`tests/test_engine_voice`).

### A sound the game makes (#1512)

A game that makes its engine's sound itself, from the engine's build (each
exhaust pipe a digital waveguide, as Paddock's paddock.exhaust), gives the
car the maker in place of a recording. Given to a voice as a recorded
sweep instead, a car held at steady revs loops by jumping within the sweep,
and each jump is a click: 4 in 3 s at a steady 10000 rpm.

```aether
// made(state, rpm, load, out, n): n f32 samples at the car's rate into out
car.sound_generated(c, 10, exhaust_made, left_bank, level, 48000)
car.sound_outlet_generated(c, exhaust_made, right_bank, level, right_pipe)
```

- The car asks for `VOICE_CHUNK` (256) samples a call, kept ahead of the
  mixer as a voice is. The step plans the chunks (how many, each one's
  revs, load and fade) and hands them to a worker (`ae3d.jobs.submit`, the
  pool's background lane); the frame goes on while they are made, and the
  sound collects them (`audio.add_join`) before it places and mixes the
  frame's sources. With no pool (`AE3D_JOBS=1`) they are made at the step,
  as before. Either way the mix is the same.
- `made` runs on that worker. It may touch its own state and read-only
  tables, and nothing the game changes meanwhile. What else a chunk is
  heard with is taken at the step for it, and read in `made` from the car:
  `car.chunk_listener(c)` (the listener in the chassis's own frame, moved
  a chunk at a time from the last step's place to this one's, for each
  pipe's delay and level), `car.chunk_seconds(c)` (the car's sound clock),
  `car.chunk_gear(c)`, `car.chunk_throttle(c)` (the pedal), and
  `car.chunk_user(c, i)`: the game's own values, `car.VOICE_USER` (6) of
  them, set with `car.set_voice_user(c, i, v)` between steps and taken at
  the next step, as the revs are. Set any initial values before
  `car.sound_generated`, which can already request the first chunks.
  A game can use three values for a local pickup, one for the camera
  and two for clutch and firing state. Unset values read as zero.
- Each chunk is asked at its own revs and load, moved a chunk at a time
  from the last step's to this one's, so nothing steps in stairs at a
  frame's rate. The load is 0 off load to 1 full, with the drive cut (a
  shift, the limiter) given as 0. The maker does its own off-load sound.
- `level` is the sound's own level (rms) at full load, in whatever unit
  its samples are in. The engine's level is brought from it as a
  recording's is, and the voice budget ranks the outlet by what it is in
  the mix, so a sound stated in pascals (Paddock's exhaust, 297 rms) is
  made and heard as one stated in full scale's share is (#1527). A level
  of 0 is taken as full scale.
- Generated outlets go through the voice budget as any other. A virtual
  one is not asked, and its first chunk made again fades in.
- `state` stays the game's.
- **Two channels.** With a last argument of 2, `out` takes `n` frames of a
  left and a right sample in turn: a mix of microphones on the car, say
  (#1707). `level` is then a channel's own. Who hears them apart is the
  listener's place: `car.sound_riding(c, 1.0)` for a camera on the car plays
  them as made, 0 (the default) places their mean at the outlet as a sound of
  one channel is, and a share between is that much of each.

```aether
car.sound_generated(c, 8, mics_made, mics, level, 48000, 2)
car.sound_riding(c, 1.0)        // the cockpit camera; 0.0 as it cuts to the trackside
```

  `tests/test_engine_voice` puts 300 Hz in the left channel and 500 Hz in
  the right. Riding, each ear holds its own tone alone; outside, at three
  places round the car, each ear's level is that of the same sound made in
  one channel.

Any source can be placed in part: `audio.set_spatial_share(s, share)`, 1
placed by distance, side and Doppler shift, 0 as made at its volume (FMOD's
3D level, Unity's spatial blend).

As FMOD's programmer sounds, Wwise's source plug-ins and Unreal's
procedural sound waves. A car with a sine for each pipe, held in neutral
for 2 s: 672 chunks asked a pipe, the revs between chunks never jumping
more than 0.12%, and the mix's largest step 0.01007 against the sine's own
0.01003 (`tests/test_engine_voice`).

Made at the step, Paddock's 24 cars' voices cost a frame 2.96 ms of its
6.67 (#1569). Eight voices of a sine and 100 more a sample, 120 frames
(`tests/test_engine_voice`, i7-13700K, the middle of three runs):

| Made | A frame's update | The voices' own |
|---|---|---|
| At the step (`AE3D_JOBS=1`) | 3.51 ms | 3.41 ms |
| On a pool of 4 | 1.40 ms | 1.29 ms |

The mix's samples sum to exactly the same both ways.

### How far ahead a stream is fed (#2189)

What a game makes as its steps go waits in a queue until the mixer plays it, and
that wait is how late it is heard. `audio.stream_owed(s, owed, dt, chunk)` says how
many frames a step should make, for a car's voice, a synth's patch and any stream
of a game's own:

- what is played in the step, at the pitch the source plays at, its Doppler shift
  with it, so a car going away does not fill its queue nor one coming empty it;
- more while the queue is under its cushion: 50 ms, or 1.5 times the longest frame
  of late plus 20 ms (`audio.frame_seconds`);
- fewer while it stands over it, up to half less than is played, so the queue one
  long frame filled is let down again in a second or two. The wave stays whole: no
  part of it is left out.

`audio.stream_late(s)` is the wait, in seconds. On frames of a 60th a car is heard
34 ms after its throttle, and 34 ms again 5 s after a frame of 200 ms. While that
frame lasts the queue still runs dry: 144 ms of silence, which `car.voice_silence(c)`
counts.

### Levels

A recording's level is its own, so the car brings a recorded engine (its
pulls' middle level, `enginevoice.voice_level`, or a bank's on-load level)
to the made engine's at full throttle. The wind is set against it: 25 dB
under the engine at full throttle at 300 km/h through the air, rising with
the cube of the speed (aerodynamic noise is a dipole's, its power with the
sixth power of speed). A 1990s V10 measured 126 to 140 dB trackside; a road
car's aerodynamic pass-by noise overtakes its tyres' near 130 km/h and gains
7.5 to 11 dB to 200 km/h. The wind follows the chassis's whole speed through
the air, eased over 0.1 s: read along the nose each step, a shift's jolt
stepped it, 2 ms clicks at 5 to 27 times the engine's level, and set 21 dB
over a recording it made the mix a noise loop (Paddock, both).
`car.sound_levels(c, engine, squeal, wind)` rebalances them (each 1 as
made).

That wind is a trackside listener's. A rider's is the game's to give (#1708):

```aether
// as loud as the engine at 300 km/h, 15.5 dB more each time the speed doubles
car.wind_sound(c, car.RIDING, null, 0, 0, 1.0, 15.5)
car.sound_riding(c, 1.0)
```

`null` takes the made loop; samples of the game's own (or `car.wind_wave` at
another middle frequency) give another spectrum. It is heard all round and
not from a point, in place of the trackside wind as far as the listener
rides, at equal power between. `car.OUTSIDE` sets the trackside one's the
same way. The figures above are a starting point: Lower, Hurst and Thomas
(Internoise 96) measured 114 to 116 dB(A) at the ear under motorcycle
helmets at 54 m/s, 15.5 dB more a doubling of speed. A rider given none
hears the trackside wind. `car.wind_sound_of(c, which)` and
`car.squeal_sound_of(c)` are the sources, for a game's own filters and
reflections (#1652).

The squeal follows the
tyres' slide through an envelope, rising with a 15 ms time constant and
falling with 120 ms (`car.squeal_heard`): set straight from each step's
slip, a few milliseconds of rear slip at a shift switched it fully on and
off, a click at every upshift that Paddock measured at 0.3 to 0.6 against
the engine's 0.02.
The squeal and the wind are seeded noise through a band-pass resonator
(near 1.1 kHz for the squeal; about 180 Hz for the wind, twice, falling 12 dB
an octave over it; `car.squeal_wave`, `car.wind_wave`), even about 0 and with nothing at 0 Hz, made a tenth long
and faded into their start so the loop runs on without a seam. Made from
noise that lay in -1.5 to -0.5, through a resonator that passed it, the
squeal was 0.93 of its power under 100 Hz, a thump stepping with its level
rather than a squeal (Paddock, #1543).

The made squeal is a treaded road tyre's whistle: half its power is within 80
Hz. A game gives its own slide with `car.slide_sound(c, samples, frames, rate,
level)`, `level` against the engine at full load with a tyre fully sliding; it
keeps the squeal's place, distances and easing. `car.slide_wave(frames)` is a
tread slipping over its whole band, 800 to 4,000 Hz, with no tone in it, and
`car.slide_share(c, share)` is how much of the slide is left, for a wet road,
ice or grass:

```aether
slip = car.slide_wave(192000)
car.slide_sound(c, slip, 192000, 48000, 0.2)
free(slip)
car.slide_share(c, 1.0 - 0.8 * engine.wetness(e))  // each step, as the road wets
```

When cars launch together the same noise can add in step or cancel.
Give each a stable seed on the first call to `car.sound` (#1879).
For example, for a 2.5 s loop on the car numbered `id`, use
`car.sound(c, cylinders, id as long, 120000)`. The last two arguments
are the seed and the frame count at 48 kHz before pitch changes.
Omit both to keep the shared one-second waveform (seed 5).
Set up the squeal before attaching recorded or generated engine
voices. A repeat call keeps the sources already attached. Initial
setup returns false for fewer than ten frames, which leave no crossfade,
or a frame count whose four-byte samples overflow a signed byte count.

The noise changes with the seed. The 1.1 kHz resonance, slip response
and mix stay the same. Each new loop matches the original's RMS at
setup, limited to unit peak. The source keeps one mono copy at four
bytes a frame, so 24 loops of 120,000 frames take 10.99 MiB in place
of 4.39 MiB. The generator's temporary samples are freed during setup.
There is no additional work in a physics step or a mix block.

The ground under the wheels is heard too (#1545). `car.surface_sound(c,
material, samples, frames, rate, made_at, level)` gives the ground of a
user material (gravel, grass, a kerb's ridges, a wet road) a loop, made or
recorded rolling over it at `made_at` m/s, `level` its loudness there
against the engine at full load. Each step it is heard by the share of the
car's load its wheels in contact on that ground carry (the root of it, as
power adds: one wheel of four on a kerb is 6 dB under all four), eased in
over 10 ms and out over 40 ms so a wheel flickering at a kerb's edge does
not click. Its pitch is the speed over the ground over `made_at`, and its
level rises 35 dB a decade of that speed (CNOSSOS-EU's rolling noise). ae3d
makes three grounds: `car.gravel_wave` (stones struck a grain at a time,
round 2.5 kHz, over the bed's rumble), `car.grass_wave` (blades brushed in
clumps, round 700 Hz) and `car.kerb_wave(frames, spacing, made_at)` (a
thump at each ridge, the carcass ringing near 180 Hz, struck at the speed
over the ridges' spacing). `car.surface_heard(c, material)` reads a ground's
level as heard.

A faster car strikes a kerb's ridges faster, so a kerb's loop is turned up
with the speed. It strikes more of a gravel bed's stones, but each rings where
it rings: turned up from 10 m/s to 36, a loop round 2.5 kHz was a hiss round 9
(#2037). Make gravel and grass for a few speeds, give them not pitched, and the
car fades between them:

```aether
near = car.gravel_wave(192000)                     // made at 10 m/s
car.surface_sound(c, 7, near, 192000, 48000, 10.0, 0.3, car.SURFACE_LAW, false)
free(near)
fast = car.gravel_wave(192000, 40.0)               // four times the stones
car.surface_sound_at(c, 7, fast, 192000, 48000, 40.0)
free(fast)
```

A ground takes up to `car.SURFACE_SPEEDS` loops, recordings as well as made
ones, each brought to the same loudness first. `level` and the law stay the
ground's: 35 dB a decade is 19.5 dB more at 36 m/s than at 10, so set `level`
for the speed the first loop was made at.

A dry road is a ground too (#1563), material 0 where none was given. Its
sound does not move up with the speed as a gravel's does: TRRL's LR 601
measured one spectrum at every speed. `car.road_wave(frames)` is a car's on a
smooth road as IMAGINE measured it (deliverable D11, 2006, figure 24, light
vehicles at 70 km/h; #2174): most at 1 kHz, 14 dB under that at 250 Hz and at
4 kHz. `car.road_wave(frames, true)` is a rough road's, LR 601's: level by third octaves
to 800 Hz and falling 30 dB a decade over that, so more of a rumble.
`car.road_level(speed, mass, engine_db, rough)` is how loud it is against an engine heard at `engine_db`
(unweighted, 7.5 m away, full load), from the same report's 15 + 30 log10
(km/h) + 7 log10 (t) dB(A), 4 more on a coarse surface. Tell both the same of
the road. Give the loop with
its own law and not pitched:

```aether
road = car.road_wave(192000)   // 4 s: a shorter loop is heard to repeat
level = car.road_level(27.8, spec_mass, 110.0)
car.surface_sound(c, 0, road, 192000, 48000, 27.8, level, car.ROAD_LAW, false, car.ROAD_LOAD)
free(road)
```

The last value is how many dB louder the ground is for each tenfold of the
load its tyres carry over the car's weight. The report has 7 dB(A) a tenfold
of a vehicle's weight, which `car.ROAD_LOAD` is. A car pressed down by its
wings or through a dip is then heard to be, and one light over a crest goes
quiet. Left out, the load does not come into it. The report's figure is
between vehicles of different weights. That it holds for a load that changes
on one car is an assumption.

### A road that gets wet (#1942)

A ground can have a second sound over its own, with its own loop, level and
law of speed, and a share from 0 to 1 that the game moves:

```aether
water = car.wet_road_wave(192000)
car.surface_layer(c, 0, water, 192000, 48000, 27.8, car.wet_road_level(27.8, spec_mass, 110.0))
free(water)
car.surface_layer_by_wetness(c, 0)                 // it follows engine.wetness from here on
car.surface_layer_share(c, 0, 0.4)                 // or a share of the game's own, as it changes
```

None of it is heard until a share is given or it is told to follow the
scene's wetness, which it then reads every step: the road is heard to get
wet in the rain and to dry after it. A share given by hand ends that. The share is how much of the
ground it covers, so it is heard as the root of it, as power adds. It is
eased as a wheel's coming onto a ground is. For water it is the share of the
road under a film, which is what `engine.wetness` is. A damp road with no
film on it sounds as it does dry (IMAGINE D11, 2006, section 4.3.5). The
ground's own sound goes on under it, as it was.

`car.wet_road_wave` and `car.wet_road_level` are what LR 601 heard on wet
roads less what it heard on the same roads dry:

- its spectrum has nothing to speak of under 800 Hz, its most at 2 to
  2.5 kHz, and is 8 dB under that at 12.5 kHz (figures 17 and 18);
- its level rises 24 dB a tenfold of speed (`car.WET_LAW`), where a dry
  road's rises 30. It is 11 dB(A) over the dry road at 40 km/h and 6.5 at
  100 in the report (table 4), and 10.2 and 7.8 here, laid over the dry
  road's law above. So the wetness is heard most at low speed;
- **its law of load is an assumption.** The report did not measure one wet, so
  a heavier car's water is louder by the dry road's 7 dB a tenfold.

The layer is not only for water: snow or leaves on a road are the same call
with another loop. `car.surface_heard` and `car.surface_source` take
`car.GROUND_OVER` for it. `tests/test_road_sound` holds the mix with it and
without it.

### Shifts, the limiter and backfires

The car reads three events from the vehicle's own state each step and
counts them (`car.engine_events`); given a sound (`car.sound_event(c,
car.SHIFT, source)`) it plays it from its start:
- **SHIFT:** the gear changed.
- **LIMITER:** the revs reached the limiter with the throttle open, once
  until they fall back off it; or an ignition cut came in with it open
  (`vehicle.set_speed_limiter`, `vehicle.set_ignition_cut`), once until it
  lets go.
- **BACKFIRE:** the throttle open past 0.7 snapped under 0.15 in one step at
  60% of the limiter's revs or more.

While a gear changes and while the limiter cuts the fuel, the recorded
engine is heard off load, as a real one is. Under an ignition cut it is
heard to miss: whole engine cycles (two turns of the crank) fire or do not,
spread as evenly as the cut allows, so a cut of a third is every third one.
Which cylinders a real limiter cuts, and in what order, is its maker's: this
order is a choice. A voice a game makes itself reads the share with
`car.chunk_cut`, beside the pedal in `car.chunk_throttle`.
`tests/test_car` drives a
formula car flat out in first to its 13800 rpm limiter, changes up and
snaps the throttle shut: one limiter cut, one shift, one backfire, and no
event before its cause.

## In the editor

`audio.register_kind()` makes **Audio Source** a component kind (#567).
Its fields are the source's own: clip (a sound asset), bus, volume, pitch,
loop, spatial, min and max distance, Doppler, and play on start. The
inspector shows them, the scene file keeps them, and the agent's
`component.get` and `.set` reach them. The component binds to the engine's
sound in its start phase: the clip is loaded, the source is placed from then
on, and it plays if it starts with the play. A field written through the
registry applies at once.

The editor registers the kind and attaches sound to its viewport engine,
with the listener on the editor's camera. Every bus is muted
(`audio.set_muted`) while the scene is edited and unmuted while Simulate
runs.

`tests/test_audio` adds an Audio Source as the inspector does and checks
that it binds, plays and is placed (gain 0.5 at 4 m with min 2), that a
volume write applies at once (0.25), and that its fields go through the
scene file's JSON and back. The editor driver adds one to a cube through
Add Component, checks it offers every bus, saves, and finds the component
and its fields in the file.

## Not yet

A generated sound is made on a worker, a frame ahead of the mixer. Made on
the mixer's own thread, as FMOD's DSP callbacks are, it would need
std.audio to pull a source through a callback (aether's audio has streams
the game pushes to, not pulls).

OGG Vorbis is aether#2364; until then a game decodes its engine recordings
itself and hands `voice_new` the samples.
