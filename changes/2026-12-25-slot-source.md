### A slot's motion file stays outside the scene

- External character motions use a private scene. The slot reads its
  file once and takes consecutive spans from one retargeted motion.
  Jump states also share their input. The animator keeps the finished
  takes and the input is released on success or failure (#1859).
- The workbench in `test_use_files` now adds zero source actors, down
  from two. In a two-team pit stop the race kept 28 of these objects
  after both cars rejoined. It now keeps none. The two approach frames
  spent 45 and 46 ms updating the scene, down from 112 and 108 ms on
  the same Windows host. Both cars left and rejoined at the same times.
