### A wall holds a character that something pushes at it (#2145)

- A character controller pushed by a kinematic body, a vehicle or another
  character is no longer pushed into the static world. The push stops at the
  wall and slides along it, as a walk does. It was carried on at the body's
  speed, into the wall and out of its far side.
