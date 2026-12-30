# The agent channel

An ae3d program started with `AE3D_AGENT` opens a line-oriented JSON channel on
loopback. Through it an agent reads the scene, changes it, holds a frame still,
reads the pixels that frame produced, and asks why a model is not on screen
or why it is dark or the wrong colour there.

    AE3D_AGENT=7911 ./build/spinning_cube          # a fixed port
    AE3D_AGENT=auto ./build/spinning_cube          # one the system picks

`auto` prints the port it was given and writes it to `AE3D_AGENT_PORT_FILE`
when that variable is set, which is how a script finds it.

Nothing is opened unless `AE3D_AGENT` asks for it. A run without it pays one
load of a global per frame; `tests/test_agent_cost` measures what an open
channel costs.

## The protocol

One JSON object per line, in both directions. Every answer carries back the
`id` of the request it answers, so a client may pipeline:

    {"id": 1, "op": "scene.tree"}
    {"id": 1, "ok": true, "result": {"count": 1, "models": [...]}}

A failure is an answer, not a dropped connection:

    {"id": 2, "ok": false, "error": "no model at that index"}

`tools/ae3d_agent.ae` is a client, built with `./build.sh tools/ae3d_agent.ae`:

    ./build/ae3d_agent --port 7911 scene.tree
    ./build/ae3d_agent --port 7911 model.set index=0 position=[2,0,0]
    ./build/ae3d_agent --port 7911 trace.model object=Spinner

Arguments are `key=value`, read as JSON where they parse as JSON. The client
exits non-zero when the engine answers `ok: false`.

One client at a time. A second is refused with a message rather than
interleaved with the first.

## Ops
<!-- ops -->
## Frames an agent can trust

A query against a running engine races it: the answer describes whichever frame
was in flight. `frame.pause` stops that. A held frame still draws, so the scene
stays queryable and can still be captured, but time and the frame counter stop.
Read the same frame twice and the answer is the same.

    frame.pause
    frame.step count=10      -> {"stepped_from": 411, "stepped": 10}
    snapshot path=/tmp/x.png -> answered once the file exists
    frame.resume

`frame.step` pauses first for the same reason: counting frames off a running
loop measures the round trip as much as the request.

A held frame still polls the keyboard for menus. To deliver a press on the
first simulation update, send the input and step in the same request.
These two requests press T for five updates and release it on the sixth.

    {"id":1,"op":"frame.step","count":5,"input":{"key":84,"down":true}}
    {"id":2,"op":"frame.step","count":1,"input":{"key":84,"down":false}}

The input object accepts the same fields as `input.set`. Held buttons stay
down until released or cleared.

A game driven by a wheel and pedals is tried on the bindings and the
calibration a player uses, with no wheel in hand. The first request plugs one
in, the second turns it and presses a pedal and steps with both, the third
gives everything back:

    {"id":3,"op":"input.set","joystick":{"key":"wheel","name":"A wheel","axes":3,"buttons":12}}
    {"id":4,"op":"frame.step","count":30,"input":{"joystick":[{"key":"wheel","axis":0,"value":-0.4},{"key":"wheel","axis":2,"value":-1}]}}
    {"id":5,"op":"input.set","clear":true}

An axis is given as its driver would, before the calibration: a pedal is often
1 let go and -1 pressed. `input.get` answers both, each axis's `raw` and
`value`. A device's key is what the bindings name it by
([joysticks.md](joysticks.md)): give the key of the player's wheel, plugged in
or only remembered, to drive what is bound to it. If that wheel is plugged in,
the made one stands in for it: the player's own is not read until `unplug` or
`clear`, so the two cannot steer at once.

`snapshot` answers when the file is on disk, not when the request was accepted.

## Running to a moment, and watching the way there

An agent chasing a bug wants the frame where it happens, not a guess at
how many frames to step. `frame.until` runs the game until an expression
over its objects holds. It then holds at that frame and answers it, so
whatever is asked next is about that moment:

    frame.pause
    watch.add expression="Player.Health.value" name=health   -> {"watch": 1}
    frame.until expression="Player.Health.value < 50" timeout=600
                                           -> {"met": true, "frame": 412, "value": 1, ...}
    watch.get watch=1                      -> {"frames": [361, ..., 412], "values": [100, ..., 49]}

An expression reads fields of components by object, kind and field name:
`Player.Health.value`. An object can also be given as `'Enemy 2'` (quoted,
for a name with a space) or by its id (`#12`), and a kind or field with a
space in its name is quoted too: `'Street Lamp'.Light.'outer angle'`. An
object's `position` has `.x`, `.y` and `.z`. A vector field without an
axis is its length; a bool reads 1 or 0, and an enum its index. The
expression combines these with numbers, `true`, `false` and `frame`, using
`+ - * /`, `< <= > >= == !=`, `&& || !` and parentheses.

A path that finds nothing (an object not spawned yet, a kind it does not
carry, a misspelt field) is false, not 0. So `frame.until` waits for it,
and a watch records `null` for that frame. A malformed expression is
refused, and the error says where and what was expected:

    frame.until expression="Player.position.x <"
      -> error: the expression: at 20: expected a number, a path or '(', found the end

Nothing asked after a `frame.until` is answered before it, as for
`frame.step`. A watch keeps the last 4,096 frames it read. `watch.get`
answers 1,024 at a time, with `more` and `next` (the frame to ask from) for
the rest. `object.find` narrows the scene by part of a name, a tag and a
component kind before any of this.

## Changing a script while the game runs

A script is a component compiled into a library (`docs/scripting.md`). The
channel lists the ones a program opened, and swaps a rebuilt one under the
objects that carry it, each keeping its fields by name:

    script.list                            -> {"scripts": [{"name": "Talky", "library": "build/scripts/talky.dylib", "objects": 1}]}
    script.reload name=Talky source=resources/scripts/talky.ae
                                           -> {"reloaded": "Talky", "objects": 1}
    log.tail count=5                       -> what the new code prints

Given `source`, the script is built first (`scripts/build_script.sh`, or
the build script `AE3D_SCRIPT_BUILD` names) into the library it runs from.
A build that fails is refused with the compiler's own output, which
`script.errors` also keeps, and the running code stays as it was:

    script.reload name=Talky source=resources/scripts/talky.ae
      -> error: error[E0100]: expected a value after `=`, found `}` ...

A source whose file name is not the library's is refused too: it would
build some other library, and the reload would pick up the old code.

The rebuilt library is opened from a copy beside it (`talky.reload<pid>_<n>.so`),
not from its own path. A loader hands back the library it already has
open for a path, and the old one is still open while the states are
swapped. The copy is deleted once it is open, or on Windows, where an
open library cannot be deleted, when the script is closed.

## The console

While the channel is open, the program's console is kept: every line
written to stdout and stderr, which covers every `println` and every
engine warning. Each line carries the frame it was printed in (the
`engine.frame_count` its script saw) and, for a line a script's phase
printed, that object:

    log.tail count=20
      -> {"lines": [{"seq": 412, "frame": 96, "stream": "out",
                     "object": {"id": 3, "name": "Player"}, "text": "jumped"}, ...],
          "next": 431, "oldest": 1}
    log.since seq=431                      -> the lines printed since

The streams' file descriptors go to pipes, and a thread for each stream
writes everything through to where it went before, so the terminal and CI
logs see what they always did, a frame at a time. Two markers do the
attributing, written into the streams themselves:

- At each frame's end the engine writes a marker, so a line before it is
  that frame's.
- The behaviours mark each script phase that runs, into stdout's own
  buffer, so a line between the marks is that object's. An object with no
  script costs nothing.

A write past the C streams (`io.stdout_write`) still gets its frame, but
no object. At exit the streams are put back and the pipes drained, so a
program's last lines reach the terminal. A crash puts them back before its
stack trace. The last 4,096 lines are kept, and an answer carries at most
1,024. `AE3D_CONSOLE=0` leaves the streams alone.

## Inspecting material settings

Call `model.get` with a model index or request `scene.tree` with
`detail=true` to inspect several models together. When the model has a
surface, the response includes `diffuse`, `metallic`, `roughness`,
`clearcoat` and `clearcoat_roughness`. These are material factors before
texture sampling. A model without a primary material uses the first
group's material when available.

## Reading pixels

`frame.histogram` reads the finished frame on demand. The reply includes
`frame`, `width`, `height` and `luma`, an array of 256 counts in order from
darkest to brightest. The bin is the nearest integer to
`0.2126 R + 0.7152 G + 0.0722 B` on the encoded RGB bytes, using the
[BT.709 weights](https://www.itu.int/rec/R-REC-BT.709). Alpha is ignored.
`black` and `white` count exact RGB black and white. `max_channel` counts
each pixel with at least one channel at 255 once, including white.
A bright saturated colour can reach that endpoint without appearing in
the last luma bin. These counts describe the display image after tone
mapping and cannot measure the original HDR radiance.

`frame.capture` reads the finished frame into the engine; `frame.pixel` and
`frame.region` answer questions about it. Regions are summarised where the
pixels are, so a 1280x720 rectangle costs an answer of about twenty bytes
rather than 3.7MB.

    frame.capture                          -> {"width": 1024, "height": 768}
    frame.pixel x=512 y=384                -> {"r": 133, "g": 85, "b": 70, "pick": {...}}
    frame.region x=412 y=284 width=200 height=200
                                           -> {"coverage": 0.991, "mean": [...]}

`frame.pixel` also says what is drawn at the pixel (#865): the frame is drawn
once more into a target of ids, and `pick` names the model there --

    frame.pixel x=512 y=384
      -> {"pick": {"available": true, "hit": true,
                   "model": {"id": 17, "index": 3, "name": "zombie"},
                   "instance": 41, "depth": 0.9852, "position": [1.2, 0.9, -3.4]}}

-- however it is posed, instanced or cut out: a skinned figure's bent arm, one
tree of a thousand and the visible part of an alpha-tested leaf are each the
model that is seen there, where a ray against bind-pose bounds gets them
wrong. A crowd the device sorts adds `figure`, the row of its columns nearest
the point. `hit` is false for the sky and anything nothing is drawn at.

`frame.hold` keeps the current capture as a reference and `frame.diff` reports
what changed against it, which turns "did that command do anything" into a
number:

    model.set index=0 visible=false
    frame.step count=2
    frame.capture
    frame.diff  -> {"changed": 67263, "fraction": 0.086}

Capture needs a frame it can read. The OpenGL backend and the editor both
provide one; a windowed Vulkan engine has no swapchain readback and says so.

## Why a model is not on screen

`trace.model` follows one model from the Blender object it was authored as to
the pixels it produced, and names the first stage where it stopped being right:

    $ ./build/ae3d_agent --port 7911 trace.model object=Spinner
    ok=True  broke_at=-
      source      ok   {"object": "Spinner", "blend": "spin.blend"}
      asset       ok   {"exported_triangles": 12}
      mesh        ok   {"triangles": 12, "matches_export": true}
      node        ok   {"index": 0, "visible_flag": true}
      animation   ok   {"bound": true, "clip": "SpinnerAction"}
      visibility  ok   {"in_frustum": true, "on_screen": true}
      pixels      ok   {"coverage": 0.557}

The seven stages are `source`, `asset`, `mesh`, `node`, `animation`,
`visibility` and `pixels`. Visibility says a model should be on screen; pixels
says whether anything was drawn where it projects. Only the second is evidence.

A stage carries `applicable: false` where it does not apply: a cube built by
`loader.cube` has no Blender object behind it, and that is not a fault.

The trace exists to separate bugs that share one symptom. A model that cannot
be seen was exported empty, or loaded and never added, or added and hidden, or
bound to a clip with no channels, or behind the camera, or drawn at a third of
a pixel. Those are six different repairs.

## Why a model is dark or the wrong colour

`explain.model` takes the same arguments and answers the question after that
one: the model is on screen, so why does it look the way it does. It walks six
stages, each with its numbers, and the verdict names the first stage whose
finding accounts for what the pixels show. This is the cube under the roof in
`tests/test_agent_explain.ae`, on Vulkan:

    $ ./build/ae3d_agent --port 7911 explain.model index=2
    {"name": "shaded", "look": "dark", "verdict": "dark: in the shadow of roof", "blamed": "shadow",
     "stages": [
      {"stage": "material", "flagged": false, "detail": {"name": "default", "diffuse": [0.7, 0.7, 0.7],
         "luminance": 0.7, "metallic": 0, "roughness": 0.9, "alpha": 1, "reflectivity": 0, "emissive": false}},
      {"stage": "texture", "flagged": false, "detail": {"path": "", "bound": false,
         "note": "no texture: the material's colour is drawn over the default white"}},
      {"stage": "light", "flagged": false, "detail": {"side_normal": [0, 0, 1],
         "lights": [
           {"index": 0, "name": "sun", "mode": "directional", "radiance": 1.386, "onto_top": 0.346, "onto_side": 0.26},
           {"index": 1, "name": "lamp", "mode": "point", "distance": 23.324, "reach": 16, "onto_top": 0, "onto_side": 0,
            "note": "out of reach: 23.324 m away, its light stops at 16 m"}],
         "direct_top": [0.375, 0.342, 0.3], "direct_side": [0.281, 0.257, 0.225], "gi": "sky",
         "indirect": [0.085, 0.103, 0.124],
         "direct_top_luminance": 0.346, "direct_side_luminance": 0.26, "indirect_luminance": 0.101}},
      {"stage": "shadow", "flagged": true, "finding": "in the shadow of roof", "detail": {"shadows": true,
         "key_light": "sun", "centre_blocked_by": "roof", "top_blocked_by": "roof"}},
      {"stage": "exposure", "flagged": false, "detail": {"material": 1, "frame": 1, "eye_adaptation": false, "total": 1}},
      {"stage": "pixels", "flagged": false, "detail": {"region": {"x": 269, "y": 189, "width": 100, "height": 100},
         "coverage": 1, "centre": {"x": 302, "y": 222, "width": 35, "height": 35},
         "mean": [0.314, 0.349, 0.384], "luminance": 0.344,
         "predicted": [0.652, 0.648, 0.639], "predicted_luminance": 0.648}}]}

The stages:

- `material`: the linear albedo, metallic, roughness, alpha and reflectivity.
  Flagged when the albedo's luminance is under 0.03, the alpha under 0.1, or
  the metallic 0.9 or more (a metal has no diffuse colour and shows only what
  it reflects).
- `texture`: whether one is bound and whether it loaded (one that did not is
  drawn as the default white, and says so), and its mean colour as the shader
  reads it, from up to 64 by 64 of its texels read again from its file; `mean`
  is `unknown` when the file does not decode. Flagged when the mean is near
  black, or leans to a colour the material does not.
- `light`: every light at the model's centre, onto its top and onto the
  surface the camera sees there (`side_normal`, the face a ray from the eye
  through the centre meets first), as it multiplies the albedo: a light's
  colour by its temperature, a point light's fall-off, the reach past which
  the shader skips it, a spot light's cone; and the light that is not the
  lights', by the global illumination in effect (`gi`: `rt` the probes'
  light at that point, the sky's beyond them; `sky` the sky's as the
  renderer captured it this frame; `off` none): its irradiance onto that
  surface over pi (`indirect`). A light that gives nothing says why: out of reach, outside its
  cone, behind the model, below the horizon. Flagged when no direct light
  reaches the side the camera sees.
- `shadow`: whether the model's centre and top can see the key light, by a
  ray toward it against every other model's triangles; `centre_blocked_by`
  names the model in the way. Flagged when the centre is blocked and there
  was direct light for the shadow to take.
- `exposure`: the material's, the frame's (the eye adaptation's), and their
  product. Flagged under 0.6.
- `pixels`: the coverage where the model projects, the mean display colour
  about its centre, and `predicted`, what that side would show with every
  light reaching it and no shadow: the lit colour through the tone curve.

The look is read from the pixels: `dark` under a display luminance of 0.15 or
under 0.6 of the prediction, `wrong colour` when the mean leans to a colour the
material does not, `missing` when nothing was drawn (and `trace.model` is the
next question), otherwise `as lit`. The verdict is the first flagged stage
that accounts for that look. A look no stage accounts for says so with the
two luminances; a finding the pixels do not show is named after `as lit`, as
in `as lit; not shown in the pixels: in the shadow of roof`. That is what
OpenGL once answered for the cube above, and it found two bugs (#453): a
shadow batch drawing another batch's matrices, then a shadow letting four
times the sun through that Vulkan's did. Both renderers now read the cube at
0.297.

## The whole scene at once

`world` returns every entity and the relations between them, so an agent does
not join `scene.tree`, `anim.list` and `trace.model` by hand:

    blend:c8eb41af  --exported_to--> asset:c8eb41af
    asset:c8eb41af  --loaded_as-->   model:0
    model:0         --has_mesh-->    mesh:0
    clip:spin       --drives-->      model:0
    camera          --sees-->        model:0

## A multiplayer session

`net.stats` answers for every `ae3d.net` session in the program -- a host and
its clients alike, as the editor's play or a test runs them in one process --
or, given `session`, the one at that place. Each says its role, its transport
(`udp`, `tcp` or `loopback`), the link it simulates, and a block for every
peer: the host's clients, or a client's host.

This is the host in `tests/test_agent_net.ae`, its one client walking and
honking over loopback UDP at 20 ms each way (the totals cut):

    $ ./build/ae3d_agent --port 7911 net.stats session=0
    {"sessions": [{"session": 0, "role": "host", "transport": "udp", "client_id": 0, "connected": true,
      "tick": 81, "objects": 2, "players": 2, "fields": 0,
      "link": {"latency_us": 20000, "jitter_us": 0, "loss_ppm": 0},
      "peers": [{"peer": 1, "open": true, "round_trip_us": 56052, "jitter_us": 2471, "loss_ppm": 0,
        "pings": {"sent": 25, "answered": 24, "lost": 0}, "window_us": 1000129,
        "sent": {"snapshots": 1019, "events": 0, "inputs": 0, "acks": 0, "link": 56,
                 "headers": 891, "resent": 0, "all": 1968},
        "received": {"snapshots": 0, "events": 23, "inputs": 1330, "acks": 0, "link": 53,
                     "headers": 1496, "resent": 0, "all": 2905},
        "sent_bytes": {...}, "received_bytes": {...},
        "budget": 400, "largest_snapshot": 45, "snapshots": 76, "whole_snapshots": 3, "delta_snapshots": 73,
        "worst_wait": 0, "view": false, "worst_wait_by_sight": {"seen": 0, "out": 0, "hidden": 0},
        "view_bytes": 0, "hidden_bytes": 0, "rays": 0}]}]}

What each figure is:
- **The link, the same on every transport:** ten pings a second each way,
  each answered at once. `round_trip_us` is their smoothed round trip and
  `jitter_us` its variance (RFC 6298's), both as the game has them, a frame
  on either side included; `round_trip_floor_us` the least of the last
  sixteen, the link without the frames; `loss_ppm` is the share of the last
  fifty pings lost, in parts per million.
- **Bytes a second, each way, by kind** (`sent`, `received`), over the last
  whole second (`window_us` long): snapshots, events (every reliable
  message), inputs, acks sent on their own, the link's pings, the
  transport's headers (UDP's packet and chunk headers, TCP's length frames)
  and its resends (received: reliable chunks that came again after they
  were already here). `all` is their sum, the kinds each a whole number of
  their own. `sent_bytes` and `received_bytes` are the same since the link
  began.
- **A host's peer:** its budget, its largest snapshot, its snapshots whole
  against deltas, the most ticks an object waited for it past the budget --
  in all, and in a row in each sight (seen, out of its view, occluded) --
  the record bytes spent on what it could see and on what it could not, and
  the rays cast to judge it.
- **A client:** `snapshots_received`, `stale_snapshots`, `commands_asked`
  (the times its host said it lacked a command every message carrying it
  had lost, and it sent it again), and `prediction`: the last and the worst
  correction a reconciliation made to its player, in micrometres.

Every figure is a whole number in the unit its name says, the number
`ae3d.net` measures: `tests/test_agent_net.ae` asks a host and a client over
the channel, each held still by `frame.pause`, and compares all 115 figures
of the two sessions with the sessions' own, twice: none differs.

`net.set_link` sets the simulated link as the editor's play sliders do:
`latency` and `jitter` in seconds one way, `loss` a share, on every session
there is or on `session`. A UDP session's applies to what it sends; a
loopback session's to its hub; TCP has none. In the test, 20 ms each way set
to 100 moved the round trip `net.stats` reports by 155 to 165 ms, for the 160
it added: within 10%, as it is held to.

## Recording a session and replaying it

`AE3D_AGENT_RECORD=path` writes the whole session to a file as it happens:
every request as the frame takes it and every answer as it goes, one line
each. A line is `in` or `out`, the milliseconds since the channel opened, and
the line itself. Each is flushed as it is written, so a session the program
died in is on disk up to its last word:

    in 1438 {"op":"scene.tree","id":1}
    out 1439 {"id":1,"ok":true,"result":{"count":1,"models":[{"index":0,"name":"probe","position":[0,0,0],"visible":true}]}}

`tools/agent_replay.ae` asks a running program the same questions in order
and compares every answer with the recorded one (`ae3d.replay`). A change
that alters what the pipeline sees is found by replaying a session that went
right:

    AE3D_AGENT_RECORD=build/scratch/good.log AE3D_AGENT=7920 ./build/zombie_street
    AE3D_AGENT=7921 ./build/zombie_street &        # after the change
    ./build/agent_replay build/scratch/good.log --port 7921

How answers are compared:
- **Numbers** match within a tolerance: relative, a part in a million by
  default (`--tolerance`).
- **Everything else** must match exactly: strings, flags, nulls, array
  lengths and the set of keys.
- **Keys left out:** the request id and the clocks (`ms`, `fps`,
  `frame_ms`, `elapsed_ms`), plus any key given with `--ignore`.
- **Requests and answers are paired by id**, because an answer read from a
  later frame comes out after requests that arrived behind it.

Every difference is printed with its place in the answer, up to the first 64:

    #0 scene.tree.result.models[0].position[0]: 0 then, 5 now

The tool exits 0 when every answer is the same, 1 when one differs or goes
unanswered, and 2 when it cannot start.

`tests/test_agent_record.ae` records a session against one scene and replays
it twice:
- **On the same scene:** 4 of 4 answers are the same.
- **With the cube started 5 m along x:** the two answers that say where it
  started differ, and the two after the write that moves it agree.

## Blender

`tools/blender/ae3d_agent_server.py` opens the same protocol inside a running
Blender, so the client above drives both:

    blender --background scene.blend --python tools/blender/ae3d_agent_server.py -- --port 7800 --serve 60

    ./build/ae3d_agent --port 7800 file.info
    ./build/ae3d_agent --port 7800 frame.set frame=13
    ./build/ae3d_agent --port 7800 object.get name=Spinner
    ./build/ae3d_agent --port 7800 export out=build/assets

Reads after `frame.set` are of the evaluated pose, so an agent can seek and
look rather than reason about what a curve would produce. `export` runs
`ae3d_export.py` against the open file in the same process.

Requests are served on Blender's own thread. `bpy` is not thread-safe, so the
reader thread only queues lines and the main thread drains them. Background
Blender runs no timers, which is what `--serve` is for.

---

This page is generated from the engine's own command table:

    ./scripts/gen_agent_docs.sh

`ci.sh` checks it is current. Do not edit it by hand.
