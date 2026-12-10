### Vulkan takes an Android window, ready for an Android build

- `vulkan.set_native_window` takes kind 6, Android's `ANativeWindow`, as
  aether-ui's panel hands it out there and contrib.vulkan (Aether 0.979.0)
  makes its surface. It is taken where Linux is, since a `when` sees Android
  as `"linux"`, and contrib.vulkan has the last word: a build without
  `VK_KHR_android_surface` does not start over it. Windows and macOS refuse
  it. `tests/test_vk_native_window.ae` checks both (11 checks).
- Ae3D does not build for Android yet (GLFW, and `build.sh` builds for its
  own machine), so the kind is accepted but unproven there;
  `docs/rendering.md` says what an Android build needs.
