### A view beside the window no longer makes it wait for the device twice (#1746)

- **A frame with a view waits once.** A view drawn from an update had one of
  the window's two frame slots, so the window's next frame waited for its last
  one to finish and the processor got no frame ahead of the device. Views now
  have two slots of their own on Vulkan, and wait for what the window's frame
  would have. With 400 models before the window's camera and a small view that
  hides them, a frame at 2560x1440 took 7.4 ms in place of 10.6 (7.0 with no
  view), at 1920x1080 8.1 in place of 9.8.
- **What the device may still read is known, not counted.** Buffers and images
  let go of, an instance stream's ring and the rays' records go by the last
  frame whose fence has passed, so a view drawn several times a frame is as
  safe as one drawn once. An instance stream written for each camera of a
  frame has up to four buffers in place of two.
- **A software driver's slow frame is waited for (#1846).** A frame's fence was
  given up after 30 s, and a first frame that compiles its shaders on the
  processor can take longer on a slow machine; every check of its picture then
  failed. While the process is seen at work the wait goes on, for two minutes
  at most, and a device that is stuck is still said after 30 s.
