### An emitter moved once a frame leaves a true trail

`particles.set_trail` spreads births along the way the emitter went, but it did so a fixed step at a time. An emitter placed once a frame, from where its object is drawn, moves all of the frame's way before the first of its steps: that step's births were spread and the other steps' were born in one heap at the end. The steps of the frame now share the way out between them, so eighteen births in a frame of three steps and 1.8 m lie 0.1 m apart. An emitter placed in a fixed step is as it was.

`engine.steps_left(e)` is new: how many fixed steps the frame has still to take, the one being taken counted, 0 outside them.
