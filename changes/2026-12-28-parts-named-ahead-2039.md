### A game names what it may switch on later, before the start (#2039)

- `engine.prepare(e, engine.PART_UPSCALER | engine.PART_DENOISER)` has the parts
  of a vendor's runtime loaded that a menu may switch on while the game runs:
  the upscaler, the denoiser, low latency, frame generation. It switches nothing
  on, and asked again the parts add up.
- A game that asked for the runtime itself (`vulkan.request_dlss`) before
  `engine.run` lost the denoiser, since the runtime was loaded there and then,
  and what is wanted beside DLSS was only said inside the run. It is loaded as
  Vulkan starts now, with everything named by then, in either order.
