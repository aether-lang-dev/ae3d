### A reflection probe no longer carries the sun's glint of a wet road (#2070)

- A probe over a wet road, a polished floor or the sea took in the sun's
  highlight there, and its blurred levels laid it on everything in its box: a
  car carried with its probe read too bright on the side of the glint. In a
  probe's faces a light's highlight is a fully rough surface's now, on every
  surface and on water, so the light is kept and no longer a spike. What the
  window draws is the same as before.

| Under a probe, a low sun and a black sky | texels at white before | now | mean light before | now |
|---|---|---|---|---|
| polished metal | 14 | 0 | 0.024 | 0.041 |
| the same metal, rough | 0 | 0 | 0.041 | 0.041 |
| a wet road | 4 | 0 | 0.0096 | 0.0078 |
| the sea | 11 | 0 | 0.048 | 0.015 |

A capture holds no more than its format's white, so a spike lost part of its
light: polished and rough metal now give a box the same.
