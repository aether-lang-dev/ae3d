### Prepare the Linux memory checker with the other dependencies (#2326)

- The fifth Linux worker now gets Valgrind through its cached APT
  install, before the timed suite step. Both memory checks stay there
  when other suites are added. In run 53306525978 the first result
  followed a 763 s gap, including only 17 s under Valgrind. The old
  silent install prevents an exact breakdown of the remaining time.
- Move the drawn lighting hooks to the fourth Linux worker. Their Vulkan
  and OpenGL runs took 100 s combined in that run. The fourth finished
  with 852 s left.
- Move the motion warp scan from macos-4 to macos-3. In runs 53292033816,
  53293345715, 53305500720 and 53306525978 it took 101, 141, 128 and
  84 s respectively. The receiving Intel worker finished 488, 841, 322
  and 293 s sooner. Leak scans can overlap, so the saving in elapsed
  time will depend on scheduling.
