### One more figure of a loaded file

- `figure.from_scene` and `animator.attach` on a file already in memory take
  0.65 ms on the main thread where they took 3.2 to 3.9, and a person without
  gaits 4.2 to 5.1 where it took 5.9 to 8.2 (53 and 65 joints, i7-13700K,
  #2148). Finding which naming a skeleton follows compares its joints' names
  with those of eight tools, thousands of comparisons, and each made two strings
  in small letters; they are compared in place now.
