### People moved by their takes are posed on the workers too

A figure whose animator moves it by root motion (going onto a slot, sitting,
getting up, rolling) was evaluated on the main thread alone. Its graph and its
feet, look and hands are worked out on the engine's job pool now, and only the
root's own move is made in turn on the main thread. The poses are the same to
the bit. A figure at a slower rate with `animator.set_independent_lod` is too;
one under a parent keeps the main thread.

Ms a step of the processor's time, people on their way to stools, two runs, on
a 12-core machine with other work on it: 10 people 0.93 and 0.85 on one thread,
0.31 and 0.43 on the pool; 40 people 5.8 and 4.9, 1.1 and 0.9; 80 people 10.9
and 10.6, 2.3 and 2.7.
