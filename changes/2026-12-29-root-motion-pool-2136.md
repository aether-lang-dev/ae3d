### People moved by their takes are posed on the workers too

A figure whose animator moves it by root motion (going onto a slot, sitting,
getting up, rolling) was evaluated on the main thread alone. Its graph and its
feet, look and hands are worked out on the engine's job pool now, and only the
root's own move is made in turn on the main thread. The poses are the same to
the bit. A figure at a slower rate with `animator.set_independent_lod` is too;
one under a parent keeps the main thread.
