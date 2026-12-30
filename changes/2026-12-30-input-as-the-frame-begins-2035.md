### A capped frame reads its input as it begins

`engine.set_frame_cap` holds a frame back on the window's events until 2 ms before
its time and then on the clock alone. What a hand did in those 2 ms was left for
the frame after, a whole period later: one key press in eight at 60 frames a
second. The events are read once more as the wait ends, so the frame that begins
there has them (#2035).

- `platform.events_read_at` says when the window's events were last read.
