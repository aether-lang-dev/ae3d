### The way ahead is read on across a loop's end (#998)

- `clips.root_delta` read a way past a looping take's end backwards, from its
  end to where the wrapped time falls. It goes on to the end and then from the
  start, turned as the take turns, for as many loops as the way is long. A
  motion matcher was told a walk's last second leads the other way.
