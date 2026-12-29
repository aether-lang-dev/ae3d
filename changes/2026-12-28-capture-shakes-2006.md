
### A limb that shakes for a frame or two in a capture is bridged as it is read

- CMU 140's get-ups have a hand or a foot that goes out and comes back within
  three frames of 120 a second, the turn shared along the limb so that no
  joint of it turns fast: 5.6 cm of a left hand in 140_04. Neither the glitch
  pass, which reads one joint at a time, nor the seam pass saw it.
  `bvh.take` now reads every bone's end over the ground for it and bridges
  the frames out for the whole body (#2006), until none is left.
- By a script with the same steps, the frames in which a bone's end pulses go
  from 114 to 44 over the six get-ups with one pass over their seams. Nothing
  moves more than 5.7 cm, the shake itself, and the fastest arm of 02_05's
  punches stays its own. 100STYLE's takes, at 60 frames a second, are read as
  before, bit for bit.
- `bvh.cleaned_at` reports one as `CLEAN_SHAKE`: the bone whose end went
  furthest, its first frame, its frames and how many metres.
