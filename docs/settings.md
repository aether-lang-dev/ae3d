# Settings: a game's options in a file of their own

`ae3d.settings` keeps what a player chooses in an options menu -- the volume of
each bus, the key bindings, the mouse's sensitivity, the graphics quality, the
language -- typed, with defaults, in a file in the player's own configuration
directory, read forgivingly and written atomically, telling the game of every
change.

```aether
import ae3d.settings

options = settings.store("mygame") {
    version(2)
    number("audio.master", 0.8)
    range("audio.master", 0.0, 1.0)
    number("input.mouse_sensitivity", 1.0)
    integer("video.quality", engine.QUALITY_HIGH)
    integer("video.msaa", 4)
    flag("video.vsync", true)
    text("language", "en")
    key("input.jump", platform.KEY_SPACE)
    rename("sound.volume", "audio.master")       // its name in version 1
    migration(2, from_one, null)                 // run on a file older than 2
}
settings.load(options)                           // the file over the defaults

volume = settings.get_number(options, "audio.master")
settings.set_integer(options, "video.msaa", 8)   // told to the watchers
settings.save(options)
```

The setters in the block are ordinary calls with the store first, so each also
works as `settings.number(options, "audio.master", 0.8)`. (Aether reserves
`float`, `int` and `bool`, so the kinds are `number`, `integer`, `flag`,
`text` and `key`.)

## The kinds

| Declared with | Read with | Set with | In the file |
|---|---|---|---|
| `number(name, default)` | `get_number` | `set_number` | a JSON number |
| `integer(name, default)` | `get_integer` (`get_number` too) | `set_integer` | a whole JSON number |
| `flag(name, default)` | `get_flag` | `set_flag` | `true` or `false` |
| `text(name, default)` | `get_text` | `set_text` | a string |
| `key(name, default)` | `get_key` | `set_key` | the key's name, `"SPACE"`, `"W"`, `"F1"`, `"LEFT_SHIFT"` (a code with no name as its number) |

`range(name, low, high)` bounds a number or an integer: a value outside it is
refused by `set_*` and defaulted when read from the file. A `set_*` of an
unknown name, of the wrong kind or out of range returns false and changes
nothing. `reset(name)` and `reset_all` go back to the defaults; `is_default`,
`has`, `kind_of`, `count` and `name_at` let a menu list them.

## Where the file is

`path(options)` is `<dir>/settings.json`, the directory being

| Platform | Directory |
|---|---|
| Linux, the BSDs | `$XDG_CONFIG_HOME/<app>`, or `~/.config/<app>` |
| macOS | `~/Library/Application Support/<app>` |
| Windows | `%APPDATA%\<app>` (the profile's `AppData\Roaming` without it) |

`dir(path)` puts it anywhere else (a portable install's own folder, a test's
temporary directory) and `file_name(name)` names it. `config_dir(app)` is the
platform's directory, `dir_for(os, app, home, xdg, appdata)` the same rule
with its inputs given, which is how the test checks every platform on one.
`save` makes the directory when it is not there.

## Forgiving reading

A player edits the file, a disk fills mid-write, an older or newer version of
the game wrote it. None of that is an error; each is a warning
(`warning_count`, `last_warning`, and a line on the console) and the game
starts:

- **No file**: the defaults, no warning (`found` is false: a first run).
- **Not JSON, or not an object**: the file is moved aside to
  `settings.json.bad`, so a save does not destroy what the player may want
  back, and the defaults are used.
- **A value of the wrong kind or out of range**: that setting's default; the
  good values beside it are read.
- **A name no setting has**: counted (`unknown_count`) and dropped at the next
  save.
- **An older version**: each `rename(old, new)` reads a setting under its old
  name when the file has nothing under the new; then every `migration(to,
  step, context)` with `to` after the file's version runs, oldest first. A
  step reads the old file with `old_number`, `old_integer`, `old_flag`,
  `old_text`, `old_has` and sets what it means now with `set_*`.
- **A newer version**: what this version knows is read, with a warning.

A save writes every setting and the store's version to `settings.json.tmp` and
renames it over the file: a crash mid-save leaves the file there was.

## Changes

```aether
settings.watch(options, applied, game)      // applied(context, store, name)
```

A watcher is told the setting's name after each change: a `set_*` that changed
the value, a `reset`, and a `load`, which tells each setting it changed once the
whole file is in. A game applies its options there -- the quality preset, the
buses' volumes, the bindings -- and an options menu that only writes the store
needs nothing else. `unwatch` with the number `watch` answered.

## Keys and actions

```aether
settings.bind_keys(options, engine.input(e), "input.")
```

binds every key setting named `input.<action>` to that action of `ae3d.input`,
in place of the key it bound before (`input.unbind_key`): a rebinding saved in
the options menu is the game's controls at the next start, and immediately if
called from a watcher. An action's other bindings -- a pad button, a second key
-- are kept; `input.unbind_button`, `unbind_mouse` and `unbind_pad_axis` take one
of those off as `unbind_key` does a key. `key_name` and `key_from_name` turn codes
into the names the file writes and back. Those are a US keyboard's;
`settings.key_label(code)` is what to show the player: the letter that key types
on the layout they have.

## What it is not

`ae3d.persist` is the save games: a scene's state in a slot, many of them,
written as the game is played. Settings are the player's, one file, the same
across every save, and read before the first frame. Nothing in ae3d kept
options before this: the engine's own settings (`engine_set_*`) are what a
scene asks for, and `std.config` is a process's read-only key-value store.

## Checked

`tests/test_settings.ae` (73 checks, headless, in a temporary directory): the
directory on each platform; defaults with no file; setting, refusals, watchers
in order; a save read back by a fresh store; a first get loading; resets; a
damaged file value by value; a file that is not JSON set aside; an empty file,
an array, no settings; an old file renamed and migrated, once, then saved at the
new version; a newer file; keys by name both ways; keys bound to actions and
rebound with the pad's binding kept; a directory that cannot be made.

`examples/options_menu.ae` opens with Escape or `AE3D_OPTIONS_OPEN=1`.
**Frame cap** starts at the limit the scene requested, including
`AE3D_FRAME_CAP`. Choose **Unlimited** to remove it or a fixed rate from
24 to 360 FPS. The existing 30, 60, 90, 120 and 144 FPS preferences
keep their saved values. Reapplying a cap preserves the next deadline.

**Frame pacing** controls simulation time separately. **Refresh** follows
the display cadence in a visible FIFO window. **Raw** uses elapsed time.
**Startup** restores the original choice, including `AE3D_FRAME_PACING`.
A cap cannot force a slower display to present more frames.

The video page stores a preset, render scale, lamp budgets, shadow mode,
MSAA, cascade size, anisotropy, indirect light, occlusion, bloom, temporal
AA, frame cap, upscaling and spatial sharpening. MSAA and cascade size
take effect at the next start.

Meridian opens the graphics panel with **F2**. Use the arrow keys or
scroll and click to change a setting. **Escape** saves and closes the
panel. Meridian keeps a separate `ae3d-meridian` settings file. A first
run keeps the scene defaults until you change a setting.

The camera and lighting continue to move with the panel open. Press
**P** to hold the scene still, **G** to cycle colour grades, **C** to
toggle tracking and **F3** to compare frame times.

For a material comparison, pause on the moving light with **P**.
**M** cycles gold, silver, copper and red lacquer. **N** steps through
the authored roughness, 4%, 12%, 28%, 50% and 85%. The brushed map
remains bound. The lacquer keeps its own clear coat over the base.
Open **F2** to read the active finish and base roughness. These choices
are temporary. Set `AE3D_FINISH=0..3` for the starting finish.
The wet ceramic study (`AE3D_INK=1`) keeps its own surface and ignores
both material shortcuts.

Silver and copper use the linear equivalents of the sRGB values in
[Filament's conductor reference](https://google.github.io/filament/main/filament.html#materialsystem/standardmodel/reflectanceremapping/metals).

* **Ray reflections**, **Screen reflections** and **Volumetric fog**
  independently allow or block effects requested by the scene. Meridian
  reports whether ray reflections are active. Allow still requires
  compatible hardware and indirect lighting for ray reflections.
* **Reflected lamps** limits the lamps used to shade a reflected hit.
  **GI sweep** spreads a probe refresh over 1 to 16 frames. Longer
  sweeps trade slower lighting updates for less work each frame.
* **Exposure** adds stops to the scene value. **Bloom strength** scales
  the authored intensity while bloom is enabled. Choose **Scene** to
  restore either value independently.
* **Bloom threshold** sets the brightness at which light starts feeding
  bloom. Lower it to include dimmer reflections. **FXAA** toggles the
  final edge filter independently of temporal AA and MSAA.
* **Tone mapping** selects the ACES fit or Khronos PBR Neutral. In
  Meridian, pause with **P** and press **T** to preview the other curve
  without saving it. Opening the menu ends the preview.
* **Exposure metering** keeps the authored behaviour with **Scene**.
  **Fixed** disables adaptation. **Average** follows the whole frame.
  On Vulkan, **Center** gives the middle more weight and **Spot** meters
  a central disc with a radius of 8% of frame height. OpenGL uses the
  whole frame for all three adaptive modes. Reset restores the scene's
  original metering position and radius.

To check a local build, run `python scripts/check_meridian.py build/atrium`
from the repository root, substituting the path to your executable. The
check opens a hidden window with temporary settings, drives the panel
through the loopback channel and verifies motion, pause, grade, GPU
overlay visibility, tone mapping and saved lighting and pacing choices.

On a Vulkan GPU with timestamps, add `--benchmark` to compare ACES and
PBR Neutral at 1920?1080. The camera stays still while the script takes
250 samples per curve, alternating the order between blocks. It reports
median and 95th percentile GPU times for the composite and all post
processing. Use the same hardware and graphics settings for comparisons.

For a comparison of the upscalers, choose 75% render scale, then alternate
Bilinear, Spatial and Temporal (the engine's own over time, Vulkan;
[rendering.md](rendering.md#the-upscaler-over-time)). Sharpening applies to the
last two. On a Vulkan
build with Streamline, select DLSS Ultra Performance, Performance, Balanced, Quality or
DLAA and restart to load the runtime. Once loaded you can switch
between modes live. The status shows the active scale and whether DLSS
is inactive. A saved preference can outlive a GPU or driver change.

Ray denoiser asks for what the machine has to clean its rays (Vulkan;
[rendering.md](rendering.md#the-denoiser)), at the DLSS mode chosen or at the
window's own size without one. Two things are settled as the game starts: the
denoiser's part of the runtime is loaded for a game that asks before
`engine.run`, and the frame it is to read has no multisampling. So the first
time takes a restart; a game started with the row on turns it off and on live,
the picture staying what it was until its pipelines are made beside it. In any
other, turned on live, it is refused, the choice is kept for the next start,
the picture is what it was, and `engine.denoiser_refused` says why in words a
menu can show. The page asks once and not again with every other row's change.

The denoiser draws the scene into six colours at once, and Vulkan promises
four (`maxColorAttachments`, `maxFragmentOutputAttachments`). The engine reads
both as it starts: a device with fewer than six is drawn as ever, without the
denoiser's four pictures in its shaders, and is refused the denoiser in words.

Low latency ([rendering.md](rendering.md#low-latency)) takes a restart to
begin with too, then goes off, on and on with boost live. So does frame
generation ([rendering.md](rendering.md#frame-generation)), which also needs a
Vulkan present of Mailbox or Immediate: with FIFO the choice is kept and none
are made. 2x is one frame made for each one drawn; a machine that makes fewer
than was chosen makes as many as it can.

Allowing a scene effect leaves its actual use up to the scene. Reset
preserves the selected preset and clears the overrides in one update.
The store also keeps three volumes, mouse sensitivity and a key binding.
Closing the menu saves pending changes.
