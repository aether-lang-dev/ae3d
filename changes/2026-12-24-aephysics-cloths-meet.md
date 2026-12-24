### Cloths that meet each other and are sewn together

- aephysics pinned at 652e0adc: two cloths with `meets` set, stepped in one
  `cloth.step_all`, lie on each other and catch each other (aephysics#537), and
  `cloth.sew` joins two of them along a seam (aephysics#540). What slept on a
  cloth or a soft solid that is let go wakes and falls. A cloth's saved state is
  version 14, so one saved before is not read. Start two sheets a `thickness`
  apart.
