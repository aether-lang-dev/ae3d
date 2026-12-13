### OpenGL from a context a toolkit made on Linux; std.brotli's decoder linked

- **OpenGL entry points:** a context GLFW did not make (aether-ui's GPU view
  on GTK, a GtkGLArea over EGL or GLX) has its commands looked up through
  the toolkit's own library last: libEGL's `eglGetProcAddress`, else libGL's
  `glXGetProcAddressARB`, each only if the toolkit already opened it. GTK
  opens them privately, so the process lookup found only what some library
  exported (on Ubuntu 22.04's GTK 4.6, all but the 3.3 timer query) and
  GLFW's resolver answered nothing; the renderer refused the context with
  "1 OpenGL entry point(s) unavailable". Found porting Low Water to
  aether-ui on Linux, which now draws there on llvmpipe.
  `tests/test_gl_toolkit_proc.ae` opens libEGL as GTK does and finds a 3.3
  command through it with no GLFW started.
- **Windows runtime DLL:** the Aether runtime's undefined `BrotliDecoder*`
  (std.brotli's decoder) now links `-lbrotlidec`; only the encoder's
  libraries were named, and a program built against ae 0.974 or 0.977 on
  MSYS2 failed to link.
