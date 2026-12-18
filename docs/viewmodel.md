# The view-model: what a first-person view holds

The hands, a tool, a weapon, a lantern, a fishing rod: drawn in front of
the world on a lens of their own, carried by the camera with the motion of
a body behind it, and lit by the scene. `ae3d.viewmodel` does it on Vulkan
and OpenGL.

```aether,fragment
import ae3d.viewmodel

lantern = loader.load_model("lantern.glb")
core.model_set_position(lantern, 0.18, 0.0 - 0.16, 0.0 - 0.42)   // the eye's frame: x right, y up, -z ahead

vm = viewmodel.viewmodel(e) {
    lens(70.0, 0.02)                 // its field of view and near plane; 0 for the camera's
    hold(lantern)
    sway(1.0, 6.0)                   // lags a turn, at most 6 degrees behind
    follow(10.0)                     // catching up at 10 a second
    bob(0.012, 0.75)                 // 12 mm down a step on 75 cm strides, half that across
    drift(0.02, 0.04)                // trails the eye's motion by 0.02 s of it, at most 4 cm
    dip(0.02)                        // a landing pushes it down 0.02 s of the speed landed at
    pose("low", 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
    pose("raised", 0.0 - 0.1, 0.1, 0.12, 15.0, 10.0, 0.0)
}

viewmodel.viewmodel_go(vm, "raised", 0.3)    // eased there over 0.3 s
viewmodel.viewmodel_kick(vm, 0.03, 4.0)      // a recoil: 3 cm back, 4 degrees up
viewmodel.viewmodel_land(vm, 6.0)            // a landing the controller knows of
viewmodel.viewmodel_set_visible(vm, false)   // put away
```

Every setter in the block is a plain call too, the view-model first:
`viewmodel.sway(vm, 0.5, 4.0)`. `viewmodel.viewmodel_new()` makes one not
attached to an engine, placed by `viewmodel_place(vm, camera, seconds)`:
a program that runs its own loop, or a test.

## Drawn in front: the foreground

A model held is put in the **foreground** (`core.model_set_foreground`),
which is the engine's and not this module's: any model can be in it.

- **Never in the wall.** Both renderers draw a foreground model in the
  front 2% of the depth range (`core.FOREGROUND_DEPTH`): on Vulkan the
  viewport maps foreground draws into [0.98, 1] with the near plane at 1.
  OpenGL uses `glDepthRange` with the near plane at 0. In camera shaders
  use `camera_far_depth()` for the far plane and `depth.camera_sky` for
  background tests. Picking still reports depth increasing with distance.
  Shadow maps retain their own conventional depth range. The
  world's depths start where a surface 1.02 times the near plane away
  would be, so a wall the eye stands against (the camera's collision keeps
  it 20 cm off) is behind everything held, while the held parts still hide
  each other. One pass, no clear of the depth buffer and no second scene
  pass: the frame's lighting, shadows, fog, grade and post passes are the
  world's.
- **Its own lens.** `core.camera_set_foreground_lens(camera, fov, near)`.
  A different field of view is a different projection, but the scene
  pass has one projection a frame; a foreground model's matrix is taken
  instead through `core.camera_foreground(camera)`, a scale in the view's
  frame about the eye: across and up by tan(camera fov / 2) / tan(lens fov
  / 2), which the camera's projection then draws exactly as the lens would
  (the suite holds 40 points to 1e-14). A nearer near plane is a scale of
  all three about the eye by camera near / lens near, which changes
  nothing of the picture (perspective is unchanged by a scale about the
  eye) and puts what was inside the camera's near plane past it. Skinned
  meshes go through it too: the matrix is applied after the skin.
- **Lit by the scene.** It is drawn by the lit shaders with every light,
  the sky's light and the shadows of what stands between the lights and
  where it is. With the lens's near plane at or past the camera's, where
  it is is where it shows; a nearer lens near plane pushes it out by the
  ratio for the depth test, so its lighting and shadows are taken a little
  farther along the line of sight (5 times out for a 2 cm lens on a 10 cm
  camera). Its normals go through the lens's scale as the positions do
  (the lit shader turns normals by the model matrix), a few degrees off
  for a lens far from the camera's.
- **Casting no shadow.** Put in the foreground a model stops casting:
  its shape is the lens's, not the world's, and a lantern's shadow on the
  wall it is held against would be the lantern pushed through the wall.
  `core.model_set_casts_shadow(m, true)` afterwards turns it back on.
- **Out of the passes that would undo it.** A foreground model is never
  merged into a batch, never in the depth prepass (whose depth is the
  world's), and never culled by the frustum (it is before the eye, and its
  bounds are where it is, not where its lens shows it).

The temporal passes get its motion from the matrix it was drawn with, as
any model's; the depth of field and the screen's occlusion read its depth
as a surface at the near plane, so a focus far away blurs what is held,
as a real eye's would.

## Carried by the camera: the rig

The held models hang off a **rig**, a model nobody draws, put each frame
at the eye and turned as the camera is, in the engine's pose phase (after
every update has moved the camera, before the frame is drawn). A model
held is put on the rig unless it hangs off another model already (a part
of something held: the hand on the arm), so its position and turn are its
own in the eye's frame.

A **skinned** arm is carried by its joints: hold its root joint, which is
put on the rig and takes the joints with it, and hold its mesh, which is
put in the foreground and left off the rig (the skin places it). Its
clips play as any figure's do (`ae3d.anim`, `ae3d.animator`); the suite
draws an arm of two joints held this way, bent at its elbow and carried by
a turn.

## The motion

All of it is offsets of the rig in the eye's frame, made from what the
camera did since the frame before and nothing else, so whatever moves the
camera (the fly camera, a character, a camera path) moves it the same way.

| Part | What it does | The numbers |
|---|---|---|
| sway | The rig's turn lags the camera's, as a weight in the hand lags the hand turning it | lag' = turn rate - follow x lag, stepped exactly for a steady turn through the frame: a turn of w a second lags w / follow at any frame rate, held to `most` degrees behind, `amount` of it kept |
| bob | The eye's speed over the ground walks it | down once a step, `metres` deep (sin squared), across once a stride, half that; faded in by the ground speed up to 1.6 m/s, out when it stops |
| drift | The eye's motion leaves it behind | the eye's velocity in its own frame eased at 8 a second, times `seconds`, held to `most` metres |
| dip | A landing pushes it down | a fall faster than 2 m/s that stops is a landing; pushed `seconds` times the speed landed at, at most 8 cm, on a spring of 12 rad/s at 0.7 of critical; a stair's step is not one |
| kick | A recoil | pushed `back` metres toward the eye and `up` degrees up, on a spring of 28 rad/s at 0.8 of critical, back in about a fifth of a second |
| poses | Named places for it | eased between with a smoothstep over the seconds given (`viewmodel_go`); the first named is where it starts |

The springs are stepped exactly (the damped oscillator's own solution, not
Euler), so no frame rate changes them, and a push is scaled so that its
peak is the distance asked. A move of the eye over 3 m in a frame is a cut
and moves nothing; `viewmodel_reset` stills everything on purpose. The
same steps give the same placement to the bit.

## What it builds on

- The engine's renderers, models, parenting and lit shaders, unchanged:
  the foreground is a flag on a model, a matrix and a depth range, and no
  shader was changed.
- `ae3d.arms`, `ae3d.ikrig` and `ae3d.items` are about a figure seen from
  outside: its arms' swing and clearance, its hands on a held item, a
  shouldered weapon's sight line. A first-person body that is also seen
  (a full-body view) uses them; the view-model is the other way, the
  hands as the eye sees them, and borrows nothing from them but the
  skinning.

## The suite

`tests/test_viewmodel.ae`: the lens's matrix against the lens's own
projection, its near plane, the foreground's shadow; still, turned,
swaying, bobbing, landing, kicking, posed, trailing and cut; and drawn on
both renderers: a block held behind a wall drawn over it whole, a 30-degree
lens drawing it 4.6 times as big, a block 6 cm before the eye cut away by
the camera's near plane and drawn whole by the lens's, lit by the sun, a
skinned arm bent, carried and drawn red, and the two renderers drawing
the same block. `examples/first_person.ae` is a lantern and a hand in a dusk
village, walked with the keys.
