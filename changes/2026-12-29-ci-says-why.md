### CI: a busy runner no longer fails the figure cost test, and the editor's drive says why it stopped

- `test_motion_cost` times its five counts in turn, five times round. One busy
  spell of a macOS runner took all five tries of one count: 123 us a figure at
  sixteen beside 71 at thirty-two.
- The editor's interactive drive ends after a press that is not answered in
  120 s, with the reason, and notes an answer that came late. It ran into its
  900 s limit once with nothing in its log (#2052).
  A drive still going after 420 s has its own threads read, since three hung
  before their first line, and is stopped after 600 s: it takes 100 to 136 s.
