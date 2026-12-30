# Clips and retargeting

The bottom two layers: a rig and its poses (`ae3d.pose`, `ae3d.bvh`), and the takes played on it (`ae3d.clips`, `ae3d.retarget`). Nothing here writes a joint; a take is data a figure's animator samples. The program is [`examples/docs/clips.ae`](../../examples/docs/clips.ae). Issue: #855.

## Rigs and poses

A rig is a skin's joints read once: names, parents, an order that puts parents first, and the rest pose. A pose is ten floats a joint (translation, rotation, scale), flat, indexed by the rig's joint order: every stage of the pipeline reads poses and writes poses, and only the animator writes one to the figure.

A rig also maps its joints onto one humanoid layout, the UE5 mannequin's 53 slots (`pose.PELVIS`, `pose.THIGH_L`, `pose.HAND_R`, fingers included), from whichever naming the file uses. That is how a take made on one humanoid plays on another and how IK finds a leg without being told its bones.

<!-- example: examples/docs/clips.ae#rig -->
```aether
o = figure.figure(e, "Person", FIGURE)
a = animator.attach(e, o)
r = animator.rig(a)                                    // the skin's joints, read once
pelvis = pose.human(r, pose.PELVIS)                    // the UE5 mannequin's slot, whatever the file names it
```

The namings read, as `tests/test_anim_pipeline.ae` printed them on 2026-11-19 at `bea4c991`:

| file | joints | naming (`pose` scheme) | humanoid slots |
|---|---|---|---|
| `people/mannequin.glb` (Quaternius, UE5) | 65 | UE5 (0) | 53 |
| `people/ual1_rigify.glb` (Universal Animation Library) | 53 | Rigify (1) | 53 |
| `gltf/humanoid.glb` (the box man) | 20 | the engine's Blender export (2) | 20 |
| `100style/neutral_fw.bvh` | 28 | Xsens | 22 body slots |
| CMU walk (ASF/AMC) | 38 | ASF | 22 body slots |

Mixamo's naming (`mixamorig:Hips`, with or without the prefix) is read too. A rig the map does not know gets no humanoid slots; everything that asks for a slot then gets -1.

`pose.mirror` reflects a pose left for right: each joint's turn from its rest onto its other side's joint. On the UE5 mannequin a rest pose against its mirror is 0.021 degrees apart, and a pose mirrored twice is 3.0e-6 degrees from where it began (`test_anim_pipeline`, 2026-11-19, `bea4c991`).

## Motion capture

`ae3d.bvh` reads a BVH file (Biovision hierarchy: Xsens, Vicon, OptiTrack, the CMU and 100STYLE libraries) as a rig no skin wears and its frames as a take for it. An End Site (a head's, a toe's or a finger's tip) becomes a joint named after its parent with `_end`, so the tip a foot rolls about is there for the feet to find. Units are found from the skeleton's height when the call passes 0. ASF/AMC (the CMU library's own format) is read too: the CMU walk read from ASF/AMC and from its BVH conversion are 0.0004 degrees apart over 343 frames (`test_anim_pipeline`, 2026-11-19, `bea4c991`).

`bvh.take` cleans every take as it is read, before its contacts are found:

- **A glitch**, a joint thrown out and back within three frames, is bridged from the frames either side (a Hampel filter over each joint's steps).
- **A seam**, where the solve lands somewhere else from one frame to the next and stays there, is joined (#1055). It shows as some joint turning over 10 rad/s (`SEAM_TURN`), against its parent or over the ground, for no longer than 0.025 s, at over twice the frames either side: too short for a limb to gather that speed and lose it. The whole body is then joined over it, 0.1 s either side (`SEAM_JOIN`), its natural step kept. Frames further off are not touched, and a take with no seam is read bit for bit as its file has it.
- **A shake**, where a whole limb goes out and back within three frames of 120 a second with no joint of it turning fast enough for the two above, is bridged (#2006). It is read at the bones' ends over the ground: one steps out and steps back, each step over twice those on its far side, and lies over 4 mm off its way between (`SHAKE_LEAST`, two readings of a marker). The frames out are bridged for the whole body, over and over until none is left. A bridge is a straight run between two frames and may leave a seam at its end, so the seams are sought again after it, until a pass finds neither.
- **A step that stays** without being a seam (a slower one, or any at 30 frames a second, where one frame may be a whole move) is left alone.

`bvh.cleaned_count()` and `bvh.cleaned_at(i)` tell what the last take read had: `CLEAN_TURN` and `CLEAN_PLACE` for a glitch, `STEP_SPREAD` for a seam (with the joint that turned fastest over it, its first frame, its frames and how many degrees), `CLEAN_SHAKE` for a shake (the bone whose end went furthest, and how many metres), then `STEP_TURN` and `STEP_PLACE` for the 16 largest steps left.

What joining the seams does, worked out from the captures' files by a script with the same steps (2026-12-28; "pulses" are frames in which a bone's end goes over 0.5 m/s faster than twice the frames either side):

| take | seams | fastest joint, rad/s | pulses | furthest a bone's end moved |
|---|---|---|---|---|
| CMU 140_01 | 19 | 41.0 to 14.7 | 25 to 20 | 2.6 cm |
| CMU 140_02 | 12 | 41.8 to 21.6 | 0 | 2.4 cm |
| CMU 140_03 | 53 | 106.7 to 23.8 | 77 to 23 | 8.7 cm |
| CMU 140_04 | 43 | 43.5 to 20.9 | 71 to 18 | 5.2 cm |
| CMU 140_08 | 24 | 57.4 to 14.9 | 31 to 8 | 5.6 cm |
| CMU 140_09 | 17 | 45.4 to 15.5 | 49 to 32 | 1.5 cm |
| CMU 02_05 (punches) | 24 | 64.9 to 15.8 | 27 to 20 | 3.0 cm |
| CMU 02_01 (walk) | 9 | 17.5 to 11.2 | 0 | 0.8 cm |
| 100STYLE, ten takes at 60 frames a second | 0 | | | |

And bridging the shakes left after that, by a script that joins the seams in one pass, so it starts from a few pulses more:

| take | shakes | pulses | furthest a bone's end moved |
|---|---|---|---|
| CMU 140_01 | 12 | 20 to 7 | 1.6 cm |
| CMU 140_02 | 3 | 0 | 0.9 cm |
| CMU 140_03 | 12 | 24 to 12 | 1.9 cm |
| CMU 140_04 | 13 | 28 to 14 | 5.6 cm |
| CMU 140_08 | 7 | 10 to 8 | 5.7 cm |
| CMU 140_09 | 8 | 32 to 3 | 3.8 cm |
| CMU 02_05 (punches) | 6 | 23 to 6 | 1.3 cm |

The punches' own fastest arm, 12.5 rad/s, is kept. At 60 frames a second or fewer three frames may be a whole move, so nothing is looked for there.

## Retargeting

A take made on one humanoid, played by another, the way Unreal's IK Retargeter and Unity's Humanoid avatar carry it:

<!-- example: examples/docs/clips.ae#capture -->
```aether
c = bvh.load(CAPTURE, 0.0)                             // units found from its height
made = bvh.take(c, "walk", 0, 0 - 1)                   // every frame
walk = animator.add_take(a, retarget.retarget(bvh.rig(c), made, r), true)   // feet kept; root motion out
clips.straighten(walk, r, true)                        // its path laid on forward, back, left or right
clips.take_free(made)
bvh.capture_free(c)
```

What `retarget.retarget` does, in order:
1. **Facings aligned.** The source is turned about up by the angle between the two rigs' rest facings (square to the line across the thighs).
2. **Rest poses aligned**, bone by bone: the turn that lays the target's rest direction onto the source's. Two rigs never stand alike at rest (a T-pose against an A-pose); carried as turns from rest alone, a T-posed clip put an A-posed figure's arms 45 degrees off. Clavicles are the exception: carried as turns from each rig's own rest, since where a skeleton puts its clavicle is its build, not a pose (aligned, 100STYLE's walk put the mannequin's shoulders 8.8 cm ahead of its neck where its own clips hold them 5.5 to 7.6 cm behind). So is the trunk: how the line runs from joint to joint between the hips and the neck is the curve its skeleton was built and its skin was bound in. A capture's trunk is a straight stick; laid on it bone by bone, a figure on MakeHuman's skeleton stood with its pelvis tipped 14 degrees forward where the actor's was 6 back, seat out and back hollow, and the UE5 mannequin with its own 21 back (#2181). Only two whole trunks that lean more than 10 degrees apart at rest (`UPRIGHT_LEAN`, a stoop against a stand) are laid one on the other, by one turn for all their bones. The neck and the head too, once the source says how its actor carries them: a capture's rest is no stand (100STYLE's actor stands with the head 22 degrees forward of it), so the figure's own level head is laid on the actor's level one (#2182). `character.gaits` reads that off the set's stand and CMU's files say it by themselves; for another capture give its rig what `retarget.head_pitches` reads off a stand, with `pose.set_head_level`.
3. **Each frame**, every target bone turned from its aligned rest as the source's turned from its rest, in the ground's space.
4. **The pelvis and root** carried as the source's moved, scaled by the ratio of the two pelvis heights: a shorter figure takes shorter steps over the same ground in the same time.
5. **The feet kept on their contacts** (Unreal's IK goals): each leg reaches by two-bone IK for where the source's toe tip is, held where it was planted through each stance, and the pelvis comes down where a leg cannot reach as straight as the actor's own is in that frame, or within 0.97 of its length (`REACH`) where his is bent further, eased over 0.1 s either side (`SMOOTH`). Held to 0.97 alone, no leg was ever straighter than 28 degrees at the knee: every figure stood with its knees bent 29 degrees where the actor's were bent 4 (#2184). `retarget.retarget_with(..., false)` turns this off.
6. **The hands kept on the floor** where the source's are down on it and still: the palm is laid where the source's hand came down, by two-bone IK. Where a shoulder is out of the arm's reach of it, the hips come down over the hand and the trunk bows about the line through the two hip joints, as a person with short arms sits lower to lean on them. The feet stay where they are, and so does a knee on the floor. The trunk never bows past a hip's 130 degrees, nor further than it has room for over the floor. Hips and bow are chosen for the whole take at once: how far the palms stay out of reach is weighed against how far, how fast and how suddenly the figure leaves its capture for them. Chosen a frame at a time, the least turn that reached swung the trunk from bowed to reared in a tenth of a second for a hand lying under the hips, where no turn brings the shoulder nearer; and the bow alone left such a palm 7 to 14 cm up in five of CMU 140's six get-ups (#2054). The trunk leans ahead of a hand coming down and comes back after it: a lean costs little within half a second of a held hand and as much as 10 times that further off (#1139). An arm is eased into straight as it reaches. A hand nothing holds keeps its place while the trunk bows. A take with no hand down is not touched (#1100, #1122).
7. **A root made under the hips** for a capture that has none, its place and heading averaged over 0.4 s either side (`ROOT_SMOOTH`) so it does not sway with each step.
8. **An arm's twist kept in a person's range.** What a shoulder is turned past it is shared down the arm. A straight arm has all of it to give and a bent elbow little, so both the turn and the elbow's room are eased over 0.1 s either side: decided a frame at a time, each of CMU 140's six get-ups snapped an arm, at 61 to 208 rad/s; eased, the fastest is 30.3, the capture's own (#1785).
9. **Fingers the source lacks** relaxed as a living hand rests (`ikrig.relax_fingers`), not left straight and spread.

The take that comes out is the target's own: its contacts, speed and heading found on it as for a take read from its own file.

**Arms kept off the body** (`ae3d.arms`, after the take). A capture's actor is rarely built like the figure, and a slimmer actor's arm swing puts the figure's forearm into its own thigh. Each step the layer reads each forearm and hand against both thighs' flesh (fitted off the skin at rest), and against the side of the trunk (16 ovals fitted to the skin), which they may press 13 mm into, as flesh gives (`ikrig.ARM_PRESS`). It turns the upper arm out at the shoulder as far as takes the touch clear, plus `CLEAR_GAP` (5 mm) for a thigh, and for a thigh closing on it, as far as the thigh will be in `CLEAR_LEAD` (0.05 s) on at the speed it is closing (#1370). The turn comes on at `CLEAR_RATE` (4 rad/s) and lets back at `CLEAR_BACK` (1 rad/s). A thigh bent up in a crouch, a kneel or lying prone takes no clearance, since a hand resting on it is the pose's own. A hand before or behind the trunk is left too. A figure evaluated one step in 4 or slower has no clearance (`arms_set_clear`): it is under an eighth of the view's height, where what it would clear is a pixel or two. The hand and the trunk are not run yet. The forearm, before them, on plaza seed 2 over 60 s: no forearm more than 1.5 mm into a thigh.

What it is held to, `test_anim_pipeline` on 2026-11-19 at `bea4c991` (100STYLE onto the UE5 mannequin):

| | measured | held to |
|---|---|---|
| forward walk, run, backward walk: arms, spine and head against the source's, turned bone by bone | 1.01, 1.45, 1.60 degrees | 2 degrees |
| a planted toe's slide a stance, turned bone by bone only | 11.0, 8.1, 8.5 mm (the capture's own 5.6, 5.6, 5.3) | |
| the same with the feet kept on their contacts | under 1.5e-12 mm | 5 mm |
| the head as it stands, against the capture's | 1.2e-6 degrees at most | 2 degrees |
| a root made under the hips: its root motion against the hips' travel | 1.786 of 1.786 m | 1% |
| the Rigify mannequin's gaits onto the UE5 mannequin, the female and the box man: a planted toe's slide | 4.2e-13 to 2.7e-12 mm | 5 mm |
| a CMU walk (ASF), feet kept: a planted toe's slide (the capture's own 24.6 mm) | 7.9e-13 mm | 5 mm |

The legs move up to 22.5 degrees off the source's when the feet are kept; that is the IK putting the target's feet where the source's were on legs of other proportions.

## Takes

A take is one animation resampled for a rig at the file's key rate, every joint's local transform a frame, so a sample is two frames and a blend with no key search. glTF stores keys per node on their own clocks; resampled at the file's own rate a take is exact at its frames. Sampled against the figure's own glTF sampler, the Rigify walk is 0.027 degrees off at worst (`test_anim_pipeline`, 2026-11-19, `bea4c991`; held to 0.1 degrees).

What a take knows about itself, read once as it is made:

<!-- example: examples/docs/clips.ae#knows -->
```aether
pace = clips.speed(walk)                               // metres a second over the ground, from its planted feet
length = clips.travel_length(walk)                     // metres its root goes, end to end
left_down = clips.planted(walk, 0, 0.5, true)          // foot 0 (left) planted half a second in
footfalls = clips.event_count(walk)                    // FOOT_LEFT and FOOT_RIGHT, found as it was made
```

- **Root motion.** Where the root (the UE5 skeleton's `root`, the pelvis where there is none) travels and turns, taken out of the poses and kept beside them (`clips.extract_root`, `travel`, `root_delta`). The animator moves the figure's object by it, or through its capsule (`physics.character_controller`), so a wall stops it: the roll carried 4.991 of its root's 4.991 m on open ground and stopped at 1.705 m with a wall 2 m on (`test_anim_pipeline`, 2026-11-19, `bea4c991`).
- **Foot contacts.** A foot is down while its sole is within 3 cm of the lowest it comes (`CONTACT_UP`), planted while it is also still: over a still ground, a foot that is low and flat is planted only while it does not move, so a capture's shuffle as the actor turns is not a stance. A gait run on the forefoot counts as planted on its ball. A foot that lands fast is planted from the first frame its ball stands (under 0.05 m/s to the next one), and one that leaves fast until the last: read over both sides of that frame, the landing itself made it a moving one, and the contact began a frame late (#2053).
- **Speed and heading.** Measured from the planted feet's travel for a clip made in place, from the root otherwise, over a 0.1 s span (`SPEED_SPAN`) so a capture's sway does not read as its pace.
- **Footfalls and sync markers.** Each footfall an event (`clips.FOOT_LEFT`, `FOOT_RIGHT`); a take's phase runs from its left footfall (0) to its right (0.5), which a blend space keeps in step. A blend keeps its takes' lifts in step as well (`clips.stance_share`), its walks with its walks and its runs with its runs: a walk has both feet down between steps and a run both up, so no one timing fits the two. A run may come into a walk's blend at any moment without moving the walk (#1788).
- **Distances.** `time_at_distance`, `time_at_distance_left`, `moving_at` (the first time its root goes faster than a speed), `still_at`, `braking` (a stop's own deceleration), `stop_path` (how far and which way a stop turns as it rests): what distance matching plays starts and stops by.

On the 100STYLE gaits retargeted onto the mannequin (`test_anim_pipeline`, 2026-11-19, `bea4c991`): forward walk 0.80 m/s, backward 0.65, side 0.51; forward run 1.71, backward 1.31, side 1.47.

### Shaping a take

<!-- example: examples/docs/clips.ae#shape -->
```aether
looped = animator.add_take(a, clips.loop_cut(walk, r), false)   // the best seam at least 0.6 s apart, sealed
other = animator.add_take(a, clips.mirror(looped, r), false)    // left for right
clips.add_event(looped, 0.25, "cue")                   // a program's own event, fired as the clock passes it
```

- **`loop_cut`** finds the two frames at least 0.6 s apart (`LOOP_LEAST`) whose feet, hands, head and pelvis match best in place and motion, crops between them and seals the loop. A capture cut between two footfalls ends 16 to 41 degrees off its start at a foot, too far to seal.
- **`place_loop`** makes a loop played in one place from a span of a capture (a posture held, a job done standing): the span's last seconds go over into its first, and what it travels stays its body's sway. `stand_first` stands a capture on its figure's place, `soles_over` reads how far its soles are off the ground and `raise` puts them on it (#2111).
- **Sealing** (`seal_loop`, as Unity's Loop Pose): the gap between a loop's last frame and its first spread over it, so it never snaps as it wraps. After sealing the fixtures' loops are 2.4e-6 degrees apart across the seam (`test_anim_pipeline`, 2026-11-19, `bea4c991`; held to 0.1 degrees).
- **`mirror`** swaps left for right, contacts and events with it: the Rigify walk mirrored has its feet down at 0.767 s and 0.1 s against 0.1 and 0.767.
- **`straighten`** lays the path on the root's own frame and, `cardinal`, onto the nearest of forward, back, left and right, poses and path turned together: 100STYLE's forward walk straightened goes 1.779 m ahead and 3e-17 m across.
- **`crop`**, **`root_under_pelvis`** (a get-up's root motion from its pelvis, so the capsule stays under the body).

The animator frees the takes it was given (`add_take`) or loaded (`take`) with itself. A take made once and shared by several figures goes through `animator.share_take`: one walk shared by two figures drew their joints 2.4e-6 degrees apart, outlived both animators, and was refused to a rig of another size (`test_anim_pipeline`, 2026-11-19, `bea4c991`).

### Compression

<!-- example: examples/docs/clips.ae#compress -->
```aether
before = clips.take_bytes(looped)
moved = clips.compress(looped, r)                      // within clips.COMPRESS_ERROR of the skin
after = clips.take_bytes(looped)
```

A take is compressed in place within `COMPRESS_ERROR` (0.1 mm) of where any point of the skin would be drawn, as ACL compresses UE5's AnimSequences: each joint's translation, rotation and scale a track of its own, kept as one value when it holds still, else as 16-bit numbers over its range, 32-bit or 64-bit floats, the coarsest that keeps its share of the error at virtual vertices a bone's length from each joint (ACL's measure); then frames the skin does not need dropped (ACL's keyframe stripping, #992), a dropped frame being the blend of the keys either side. The whole take is decoded and measured against the original after, and any chain past the bound made finer. A compressed take samples at the same cost. `examples/docs/clips.ae` on 2026-11-19 at `bea4c991`: the retargeted 100STYLE walk loop, 1.35 s on 65 joints, went from 431,744 to 45,652 bytes, a skin point moved 0.0044 mm at most. A graph file's takes are compressed as they are read and shared by every figure on the same file and skeleton (#992).

## State

A take is not in a figure's snapshot: every peer makes the same takes from the same files the same way, and a snapshot carries only where each state's clock is ([networking.md](networking.md#what-a-snapshot-holds)).

## Costs

| | measured | where |
|---|---|---|
| a 53-joint take sampled for one character | 0.33 µs | `test_anim_pipeline`, 2026-11-19, `bea4c991` (held to 20 µs) |
| a mannequin's animation memory | about 59 MB | #990, 2026-11-09; shared takes and compression are reducing it (#990, #992) |

## Limits and known issues

- The skin takes up to 256 bones (`skin.MAX_BONES`); `tests/test_skinned_render.ae` holds a 256-bone skeleton drawn on the GPU against the CPU.
- Animation memory per figure: #990, #992.
- Turning stop captures are classed but never played: #1029.
- No take here is a vault or a mantle: `animator.warp_window` ([animator.md](animator.md#motion-warping)) is held on a roll (#986).
- Milestone: #855.
