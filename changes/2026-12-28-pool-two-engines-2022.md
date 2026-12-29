### Two engines in one program share the job pool safely (#2022)

- The pool of worker threads is the program's, and freeing either of two engines
  ended it while the other's physics still stepped on it, which damaged the heap.
  It now ends when the last engine lets it go.
- A program that calls `jobs.start` itself calls `jobs.stop` as many times.
