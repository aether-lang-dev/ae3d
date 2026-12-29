### Distance levels for a few copies (#1992)

- A model of fewer than 32 instanced copies never took the distance levels it
  was given: they are chosen by the cluster, and a stream that small was not
  cut into clusters. One with levels is now, from one copy on. One without is
  left whole as before.
