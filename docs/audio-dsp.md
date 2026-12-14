# Sound made as it is heard: ae3d.dsp and ae3d.synth

Wind that gusts and whistles, footsteps that change from grass to gravel,
an engine that follows its revs round a track, a menu's blips, a field's
evening bed: sounds a game wants many variations of, and each a sample per
variation if it is played from files. `ae3d.synth` makes them as they are
heard, from oscillators and noise through filters and envelopes, on buses
with effects, placed in the world, and fed to the device through
`ae3d.audio`. `ae3d.dsp` underneath is the arithmetic alone -- one unit a
sample at a time -- for a game that wants one filter without a mixer.

```aether,fragment
import ae3d.dsp
import ae3d.synth

m = synth.mixer(48000) {
    bus("ambience") {
        reverb(0.85, 0.45, 0.28)          // room, damp, wet
    }
    bus("world") {
        compressor(0.0 - 16.0, 3.0)       // threshold dB, ratio
    }
    bus("ui") {
        delay(0.19, 0.3, 0.25)            // seconds, feedback, mix
    }
    master() {
        lowpass(20000.0)  tag("muffle")   // set_effect() it to 400 Hz indoors
        limiter(0.0 - 1.0)
    }
}

wind = synth.voice(m, "ambience") {
    pink(0.9)
    bandpass(450.0, 1.4)  tag("whistle")  lfo(0.25, 0.8, dsp.S_HOLD)
    gain(0.5)  tag("gust")
    glide(0.4)
}

engine = synth.voice(m, "world") {
    saw(40.0)  saw(40.2, 0.8)  square(80.0, 0.35, 0.2)
    lowpass(600.0, 2.0)  tag("tone")
    drive(3.0, 0.5)
    gain(0.35)
    at(18.0, 0.0, 0.0)  distances(3.0, 120.0)  doppler(1.0)  air(1.0)
}

steps = synth.voice(m, "world") {
    white(1.0)
    bandpass(900.0, 1.2)  tag("ground")
    adsr(0.002, 0.06, 0.0, 0.03)
}

blip = synth.voice(m, "ui") {
    sine(660.0)  sweep(1.5, 0.05)         // up a fifth in 50 ms
    adsr(0.003, 0.09, 0.0, 0.05)
    gain(0.25)
}

player = synth.play(e, m)                 // fed to the device after every frame

// Every frame, from the game:
synth.set_pitch(engine, rpm / 1500.0)     // every oscillator, glided
synth.set(engine, "tone", 300.0 + rpm * 0.35)
synth.place(engine, kart.x, kart.y, kart.z)
synth.set(wind, "gust", 0.25 + 0.6 * gust)
if on_gravel { synth.set(steps, "ground", 2600.0) } else { synth.set(steps, "ground", 500.0) }
synth.trigger(steps, 0.03)                // the gate open 30 ms, then released
synth.trigger(blip, 0.04)
```

Every builder call is a plain function too, its context first: the block
above is `synth.voice(m, "ui")` then `synth.sine(blip, 660.0)`,
`synth.sweep(blip, 1.5, 0.05)` and so on, which give the same samples
(`tests/test_audio_dsp.ae` holds them to it). One thing to know about the
block form: a function of your own program with a builder's name (`drive`,
`gain`, `delay`, `noise`...) is the one a bare call in the block reaches,
so name your own differently.

`examples/audio_dsp.ae` is the scene above, a kart going round a track, a
walker crossing from grass to gravel, the wind and the blips (and an FM
bell over them with `AE3D_DSP_BELL=1`), with a HUD of
what each voice is doing, on Vulkan or OpenGL; `AE3D_DSP_WAV=out.wav` writes
eight seconds of it offline first, no device needed.

![The example on OpenGL: a HUD of the engine's revs, how loud it is heard at the camera and where it is panned, the wind's gust, the ground under the walker and the blips, over a kart on a grass field beside a gravel patch](images/audio-dsp.png)

## A voice

A voice is a chain run in the order it is written:

| Stage | Calls | What it does |
| --- | --- | --- |
| oscillator | `sine(hz, level)`, `saw`, `triangle`, `square(hz, level, width)`, `osc(wave, hz, level, width)` | adds a wave into the signal, its frequency times the voice's pitch |
| noise | `white(level)`, `pink`, `brown`, `noise(kind, level)` | adds noise, seeded by the voice (`seed(n)`) |
| FM | `fm(hz) { op(ratio, amount) ... }` | adds two to four sine operators modulating one another (below) |
| biquad | `lowpass(hz, q)`, `highpass`, `bandpass`, `notch`, `peak(hz, q, db)`, `lowshelf(hz, db, q)`, `highshelf` | filters what is there |
| one-pole | `lowpass1(hz)`, `highpass1(hz)` | a gentle 6 dB an octave |
| envelope | `adsr(a, d, s, r)` | the signal so far times the envelope; the voice is silent until a gate |
| gain | `gain(g)` | the signal so far times `g` |
| shaper | `drive(amount, mix)` (tanh), `clip`, `fold` | distortion |
| modulator | `lfo(hz, depth, wave)`, `sweep(ratio, seconds)` | moves the stage before it |
| name | `tag(name)` | names the stage before it for `set` |

A source adds; everything else acts on the sum so far, so two oscillators
and a noise then one filter is a subtractive synthesiser's voice, and a
filter between two sources filters only the first. `lfo` and `sweep` move
the stage written before them: an oscillator's pitch or a filter's cutoff in
octaves (`lfo(5.0, 0.02)` is a vibrato of about a quarter-tone), a noise's
level or a gain by a share of it (`lfo(0.2, 0.5)` a tremolo). A sweep starts
at each gate: `sweep(0.5, 0.2)` drops an octave over 200 ms, a kick or a
falling blip.

A voice with an `adsr` is silent until `note_on` (released by `note_off`)
or `trigger(v, hold)`, which closes the gate `hold` seconds later to the
sample. One without plays from its making until `stop(v)` fades it out
(`start(v)` brings it back): that is meant -- a voice without an envelope is
an ambience, an engine or a bed, which a game wants running from the start
-- and a voice that should wait says `held()` in its builder (or
`synth.held(v)`): it is silent, and costs nothing, until `start(v)` fades it
in over 10 ms. A voice that is not sounding costs nothing.

### In the world

`at(x, y, z)` places a voice, and from then on it is heard from the
listener -- `synth.listener(m, position, right)`, or the engine's camera
when it is fed by `synth.play` -- by the laws `ae3d.audio` places its
sources by (they are one implementation, in `ae3d.dsp`):

- **distance**: full within `min_distance`, then `min / d`, held at its
  value at `max_distance` beyond (`distances(min, max)`, 1 and 100 unless
  said);
- **pan**: equal power, from where the voice lies across the listener's
  right: all right at 90 degrees to the right, centred ahead and behind,
  on top of the voice's own `pan`;
- **Doppler** (`doppler(amount)`, none unless said): the pitch
  `(c - v_l.u) / (c - v_s.u)` of the two velocities along the line between
  them, held within half and twice; a velocity is a voice's (or the
  listener's) move between `place` calls over the samples rendered between
  them, or `set_velocity`;
- **air** (`air(amount)`, none unless said): a one-pole low-pass, its
  corner 20 kHz within 5 m and falling as 40 / (40 + d - 5) of it past
  that, 10 kHz at 45 m, 2.4 kHz at 300 m. A game's ear rather than ISO
  9613's absorption, which is much gentler: enough that a far engine is
  heard as far.

## Live parameters, and why they do not zip

Every parameter a game sets glides, so one set once a frame does not
step (a level or a cutoff stepping 60 times a second is heard as a buzz,
"zipper noise"):

- a stage's values (`set`, `set_q`, `set_db`) move through a one-pole of
  `glide` seconds (0.03 unless the voice's `glide()` says), sample by
  sample; a moving filter's coefficients are worked out afresh every 16
  samples;
- a voice's level, pitch and pan, a bus's volume and a voice's place in the
  world move once a block (256 frames, 5.3 ms) toward where they are set,
  and each block's samples are ramped straight from where the last ended;
- `start` and `stop` fade over 10 ms.

`set(v, tag, value)` sets a tagged stage's first value -- an oscillator's
or a filter's frequency, a gain, a drive; `set_q` its second (a filter's Q,
a source's level, a shaper's mix); `set_db` a peak's or shelf's gain.
`set_pitch(v, ratio)` moves every oscillator at once: an engine's revs.
`set_effect(m, bus, tag, value)` moves a bus's tagged effect: a filter's
cutoff, a gain, a reverb's wet level, a delay's mix.

## FM: a few sines, many sounds

Frequency modulation as John Chowning described it (JAES 1973) and Yamaha's
DX7 built it: sine operators, each a phase accumulator, one's output added
to another's phase. A bell, an electric piano, brass, a slap bass, a clang
or a laser come from two to four sines, where subtractive synthesis would
want a rich wave and a run of filters -- and a game wants many of them
varied, which a few numbers are.

```aether,fragment
bell = synth.voice(m, "ui") {
    fm(880.0) {
        op(1.0, 0.5)                          // the carrier, heard at 0.5
        op(3.5, 4.0) {                        // its modulator: 3.5 times the note, index 4
            env(0.0, 0.6, 0.1, 0.3)           // the index dies away: bright, then mellow
            feedback(0.3)
        }
    }
    tag("bell")
    adsr(0.002, 1.5, 0.0, 0.5)
}

epiano = synth.voice(m, "ui") {
    fm(220.0) {
        algorithm(dsp.FM_PAIRS)               // 1 -> 0 and 3 -> 2: two carriers
        op(1.0, 0.4)
        op(1.0, 1.8) { env(0.0, 0.9, 0.2, 0.3) }
        op(1.0, 0.25) { detune(1.5) }         // a slow beat against the first
        op(14.0, 0.6) { env(0.0, 0.08, 0.0, 0.05) }   // the tine's knock
    }
    adsr(0.002, 2.0, 0.0, 0.4)
}

synth.set_index(bell, "bell", 1, 6.0)         // brighter, glided
synth.trigger(bell, 0.05)
```

As everywhere, every call is a plain function too: `synth.fm(v, 880.0)`
returns the source, `synth.op(f, 3.5, 4.0)` an operator, and
`synth.env(o, ...)`, `synth.feedback(o, 0.3)`, `synth.detune(o, 1.5)`,
`synth.algorithm(f, dsp.FM_PAIRS)` set them. An operator given a block
names its amount (`op(2.0, 3.0) { ... }`): a trailing block takes the place
of the next argument left out.

| Call | What it does |
| --- | --- |
| `fm(hz)` | an FM source, a source like an oscillator (it adds), its frequency times the voice's pitch; `lfo`, `sweep` and `tag` after it move and name it, `set` its frequency, `set_q` its level |
| `op(ratio, amount)` | an operator at `ratio` times the note; `amount` a modulator's index (the peak phase deviation, radians) or a carrier's level; at most four |
| `algorithm(which)` | who modulates whom, below |
| `env(a, d, s, r)` | the operator's amount through an ADSR from each gate: an index envelope on a modulator; an operator's envelope makes the voice wait for a gate, as `adsr` does |
| `feedback(radians)` | the operator's own last output added to its phase: a sine toward a saw (in the source's block: the last operator) |
| `detune(hz)` | hertz off its ratio's frequency; a ratio of 0 and a detune is a fixed pitch |
| `retrigger(on)` | whether each gate starts every phase at 0 (it does: each note the same) |
| `set_index(v, tag, op, amount)` | an operator's amount moved live, glided like every set |

The algorithms number the operators in the order they are written, 0 first,
a modulator always after what it modulates:

| | | heard |
| --- | --- | --- |
| `dsp.FM_STACK` | 3 -> 2 -> 1 -> 0 | 0 |
| `dsp.FM_PAIRS` | 1 -> 0, 3 -> 2 | 0 and 2 |
| `dsp.FM_FAN` | 1, 2 and 3 each into 0 | 0 |
| `dsp.FM_SPLIT` | the last into every other | all but the last |
| `dsp.FM_ADDITIVE` | none | all |

What it sounds like follows from Bessel's functions: a sine carrier at fc
whose phase a sine at fm moves by I sin(2 pi fm t) is sum over n of
J_n(I) sin(2 pi (fc + n fm) t) -- partials at fc plus and minus every
multiple of the modulator, the nth at J_n(I) (`dsp.bessel_j(n, I)`). An index
of 0 is the carrier alone; as it grows the energy spreads outward (at 2.405
the carrier itself is gone, J_0's first zero). A whole-number ratio gives a
harmonic sound, the note's harmonics; 3.5 a bell's inharmonic one; a low
ratio's sidebands fold through 0 Hz. Feedback feeds back the mean of the
operator's last two outputs, as the DX7 does, so a large amount settles to
the note's period rather than hunting between two values at half the rate.

`ae3d.dsp`'s `DspFm` is the unit alone (`fm_new`, `fm_op`, `fm_step`), for a
game that wants one without a mixer. Each operator reads its sine from a
table of 8192 points a turn, linear between them (within 8e-8 of libm's,
well under what the Bessel checks hold it to). A four-operator voice with
two envelopes and feedback costs about one and a half times the heavy
subtractive voice of the table below: 70 us a 256-frame block against 48 in
the same run of `tests/test_audio_dsp.ae`, on this machine under other
builds' load (64 of them a second in 0.84 s there).


## Buses and effects

`bus(name) { ... }` in a mixer's block (or `synth.bus(m, name)`) makes a
bus; a voice is made on one by name, the master if none is named. Each bus
runs its effects in order on its stereo sum, then its volume
(`set_bus_volume`), then sums into the master, which runs its own last.

| Effect | Call |
| --- | --- |
| gain, balance | `gain(g)`, `pan(p)` |
| EQ | the biquads above, per side |
| delay / echo | `delay(seconds, feedback, mix, damp_hz)`: each echo `feedback` of the last through a low-pass at `damp_hz` |
| reverb | `reverb(room, damp, wet, dry, width)`: Jezar's Freeverb, eight low-pass feedback combs and four all-passes a side (Schroeder and Moorer's design), its lengths scaled from 44.1 kHz to the rate |
| compressor | `compressor(threshold, ratio, attack, release, knee, makeup)`: feed-forward, a peak follower, a soft knee (Giannoulis, Massberg and Reiss, JAES 2012), the sides read together |
| limiter | `limiter(ceiling, release)`: a compressor with an infinite ratio and an instant attack: no sample out above its ceiling |
| distortion | `drive`, `clip`, `fold` as on a voice |

## Rendering, offline or on the device

`synth.render(m, out, frames)` writes interleaved stereo f32 and
`render_mono` one channel; nothing needs a device, so a test or a tool
holds a mix to numbers or writes it out (`synth.write_wav`, 16-bit PCM).
The same mixer, voices and calls give the same samples to the bit: noise is
seeded (each voice from its order of making, or `seed(n)`), and nothing
reads a clock.

`synth.play(e, m)` feeds a mixer to the device through `ae3d.audio`: one
stereo stream source (`audio.source_stream_stereo`, on the EFFECTS bus
unless said, so the game's bus volumes and ducks still apply), topped up
after every frame's updates by what the frame took, with the longest frame
of late 1.5 times over and 20 ms besides kept queued -- the car's engine
voice's scheme -- so the device does not run dry between frames. The
listener is the camera (`player_follow(p, false)` to place it yourself).
With no device it runs on silently. It has been heard so on macOS through CoreAudio (`examples/audio_dsp.ae`,
played live), besides the offline renders the tests hold to numbers.

`std.audio` is a pushed queue, not a callback: there is no audio thread
running Aether, so a mixer is rendered on the game's thread in the late
phase. Once a mixer and its voices are made nothing is allocated: every
voice and bus holds its block buffers, and every unit its state. (Each
push copies the block into a string for `std.audio`; that is `ae3d.audio`'s
`stream_push`, as the car's engine voice has it.)

## The units: ae3d.dsp

| Unit | What, and from where |
| --- | --- |
| `DspOsc` | phase accumulator; sine from libm; saw and pulse band-limited by polyBLEP (Valimaki and Huovilainen, 2007): a 2.5 kHz saw's 10th harmonic folds back 9 dB quieter than a naive one's; triangle from the phase |
| `DspNoise` | white from a 64-bit LCG (`ae3d.worldsound`'s, moved here to the bit); pink by Paul Kellet's refined filter; brown by a leaky integrator, its corner at 5 Hz; both through a DC blocker at 5 Hz, so they do not wander off zero over seconds |
| `DspOnePole` | `y += a (x - y)`, its high-pass `x - y` |
| `DspBiquad` | Robert Bristow-Johnson's Audio EQ Cookbook: low-, high-, band-pass, notch, peaking, low and high shelf, all-pass, in transposed direct form II; `biquad_response` is |H| at any frequency from the coefficients |
| `DspFm` | up to four sine operators phase-modulating one another by one of five algorithms, each with a ratio, an index or level, an envelope and feedback (the DX7's mean of two); `bessel_j` the J_n their sidebands follow |
| `DspAdsr` | straight segments counted in samples, so each ends on the sample it should; a retrigger climbs from where the level is |
| `DspLfo`, `DspRamp` | sine, triangle, square, saw, sample-and-hold; a linear or exponential ramp |
| `DspSmooth` | the one-pole a parameter glides through |
| `DspDelay` | a ring with a linear fractional read and a damped feedback path |
| `DspReverb` | Freeverb, stereo |
| `DspComp` | compressor and limiter |
| `DspShaper` | tanh normalised to its drive, hard clip, fold-back |
| laws | `pan_left`/`pan_right` (equal power), `distance_gain`, `spatial_pan`, `doppler_ratio`, `air_cutoff` |
| measures | `goertzel`, `fft`, `band_power` (Welch), `rms`, `peak_f32`, `zero_crossings_f32`, `count_bad_f32` |

Feedback states (the biquads', the combs', the all-passes', the delay's, a
follower's) flush anything under 1e-20 to zero, so a tail dying in silence
ends in zeros rather than sinking into denormals, which on x86 cost a
hundred times a normal multiply. Samples are doubles inside the units and
f32 where they meet the device. The trigonometry and exponentials are the
C library's, so two machines' samples may differ in the last bit; one
machine's are the same every run.

## What it reuses, and why it is a module of its own

- **`ae3d.audio`**'s placing laws -- the distance gain, the equal-power
  pan across the listener's right and the Doppler ratio -- moved into
  `ae3d.dsp` (`distance_gain`, `spatial_pan`, `doppler_ratio`), and
  `ae3d.audio` now calls them; `synth` places its voices by the same
  functions, so a voice and a source at one place sound at one level and
  pan. `ae3d.audio` gained `source_stream_stereo`, the stereo queue the
  mixer is fed through, beside the mono one the car's engine voice uses.
- **`ae3d.worldsound`**'s noise generator moved into `ae3d.dsp` as `white`,
  the same stream to the bit (the test draws a hundred thousand of each), and
  `worldsound` makes its rain, wind, thunder and hits from it as before.
  Its sounds stay what they were -- rendered once into looped clips, not
  made live -- since nothing about them asked for more.
- **`ae3d.enginevoice`** is not synthesis: it reads a recording of a real
  engine on where the revs are, with waveform-similarity overlap-add. It
  shares no unit with this (its only arithmetic in common is a Goertzel
  recurrence inside its roughness measure, a measuring tool), so it is left
  as it was and `test_engine_voice` is untouched. A game wanting a real
  car's sound uses it; a kart, a drone, a generator or a toy uses
  `synth`.
- **`std.audio`** mixes, pans and limits sources on the device; `synth`
  is what happens before a sound reaches it: making it, shaping it, and
  mixing many made voices into one stream with effects `std.audio` does not
  have (filters, delay, reverb, compression, distortion).

## The cost

On this Chromebook's core (`tests/test_audio_dsp.ae`, optimised; the
machine is noisy, so each is the range of five runs):

| | |
| --- | --- |
| a heavy voice -- two saws, pink noise, a biquad swept by an LFO, ADSR, gain, placed with air -- a 256-frame block (5.3 ms of sound) | 13 to 28 us, 16 most often |
| so voices made in a millisecond of a block's time | 35 to 74, about 60 most often |
| 64 of them and a compressor and a reverb bus, a second of sound | 160 to 340 ms, about 200 most often |
| a second of Freeverb, stereo | 4.6 to 5.1 ms |
| a second of a band-limited saw | 0.15 ms |

Sixty-four such voices take about 3 ms of a 60 Hz frame (6 at worst), a
fifth of a core; a game's usual dozen, under one. Built unoptimised (as a suite is
from source in CI) it is about five times slower. It is plain Aether: no
unit was slow enough to want C. The costly parts are the libm calls a moving
filter or an LFO makes (`sin`, `cos`, `pow` every 16 samples, `exp` a
sample for an LFO in octaves); a voice whose parameters are still costs
little more than its multiply-adds.

## Tests

`tests/test_audio_dsp.ae` renders everything into buffers, no device:

- each oscillator's frequency by its zero crossings and its fundamental
  within 1% of its Fourier series; a pulse on zero; polyBLEP's aliasing
  under a naive saw's;
- every biquad kind measured with sines at four frequencies against |H|
  from its coefficients (1e-11 dB apart), and the cookbook's design points:
  -3.01 dB at a Butterworth corner, a peak's and the shelves' gains, a
  notch's null, an all-pass flat; the one-pole against its formula;
- ADSR segments ending on their samples, a retrigger without a click, an
  LFO's rate, an exponential ramp's geometric middle;
- white flat, pink -3.0 and brown -6.0 dB an octave (Welch, 250 Hz to
  8 kHz); white `worldsound`'s stream to the bit;
- echoes on the sample, each the feedback's share of the last; a reverb's
  tail dying, a bigger room's slower, and a minute of silence after it in
  exact zeros;
- a compressor on a steady sine at its static curve within 0.3 dB, the soft
  knee's middle, a limiter's ceiling never passed on noise 12 dB over full
  scale;
- distance, equal-power pan, Doppler on a passing voice within half a hertz
  of `c / (c -+ v)`, the air;
- the builder and plain calls the same; a trigger's gate closing to the
  sample; a level set at once gliding with no step bigger than the tone's
  own; the revs moving the pitch; a tagged filter and a bus's tagged
  effect moved live; the same calls the same samples to the bit, another
  seed others; ten seconds of abuse (Q of 40, cutoffs past both ends,
  feedback at 0.98, a drive of 50) and forty of its tail with nothing NaN or
  denormal;
- FM: a sine on a sine's sidebands at fc +- n fm against |J_n(I)| for n to
  3 either side and six indices (within 1e-6); two modulators into one
  carrier, two pairs, a split and a stack against their Bessel products;
  feedback to 1.5 settling to the note's period with nothing at half the
  rate, and to 4 bounded; a bell's index envelope bright at the strike and
  mellow later; the block and plain calls the same, the same calls the same
  samples, a retriggered note the same; `set_index` gliding; the cost;
- a mixer fed through `ae3d.audio` to a headless mix, centred at equal
  power, its queue never running dry;
- the cost above.
