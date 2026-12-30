### A view no longer lends the window its contact shading

With `engine.set_ssao` on and a view drawn (a mirror, a monitor), the window's
scene read the view's occlusion map, so shapes of the view's picture stood as
ghosts in the window's; once the view was freed the window had none. Each camera
reads its own now. Vulkan.
