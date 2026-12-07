### Game objects

- A model an object borrows (`behaviour.object_set_model`) stays drawn when
  the object leaves the scene, by every way out: `engine.destroy` used to take
  it out of the renderer, while a roll back and `scene_remove` left it drawn.
  Its owner put it in the renderer and takes it out; a model the object owns
  still goes with it on every path (#1157). `test_gameobjects` holds both.
- `test_canvas` frees the shaders it makes, its camera and its light, on every
  path, so `leaks` reports none of its own (191 leaks before, #1222).
- `test_agent_checkpoint` holds the simulation from before its checkpoint and
  lets the falling body fall in stepped frames, so the roll back is checked to
  the height kept (to 0.1 mm, against 5 cm before), whatever the runner's speed.
  On a slow CI runner the agent took the checkpoint frames after the test read
  the height, and the check failed (#1225).

### Vulkan

- The device is the best that can draw and present: a discrete GPU, then an
  integrated one, a virtual one, any other, and a CPU rasterizer last,
  whatever order the loader lists them in (#1247). It used to be the first
  listed, a GPU first only where Mesa's device-select layer sorted them: with
  MoltenVK and lavapipe both loaded, lavapipe listed first was taken. Now the
  M1 is taken in either order. `AE3D_VK_DEVICE` names one by index or by a
  piece of its name; one that cannot draw or present stops the program with
  the list, rather than another taken in its place. A failed swapchain or
  present names the device, its kind and the window system.
- On Linux a window presents through Wayland where GLFW chose Wayland,
  through `VK_KHR_wayland_surface`, and through X11 otherwise (#1246). The
  engine finds GLFW's native functions when it runs, so a GLFW built for X11
  alone, for Wayland alone (Debian 12's `libglfw3-wayland`) or for both (3.4)
  all link and run. ChromeOS's Venus GPU presents through nothing else.

### Scripts

- A script rebuilt over the agent channel (`script.reload` with a source) runs
  its build through `bash` when the tool is a shell script, as
  `tools/drive_editor.ae` already did: Windows starts only a program, and
  `scripts/build_script.sh` handed to it failed to spawn, so
  `test_agent_script` failed its first build there (#1156).

### CI

- `ci.sh` says what the suites' runs cost, as it says the builds': `ran N in T s; slowest: ...`, each suite timed
  by itself (#1209). The builds' slowest were all a log said, and what a suite cost to run was nowhere.

### Scene tools

- `anim_showcase`'s movers look toward the camera's orbit at the simulation's own time, not at the camera drawn:
  `AE3D_WATCH`, or a camera flown by hand, turned their heads and changed the run (#1210). The orbit is one
  function of the clock for both. An audit of the examples and tools found no other simulation decision read from
  the drawn camera (the plaza's was fixed with #1205); `zombie_city`'s horde hunts the camera by design, the camera
  being the player, and `AE3D_HUNT=0` turns it off.
