### Short changes in engine load

- A generated car voice counts the load of every short physics step by the source frames it covers (#2297). With a 240 Hz car and a 44.1 kHz voice, all 96 single-step pulses reached the generator, up from 61. Mean load over the run was within 0.6% of the car's.
- The car test measures the smooth road's 15 bands once and takes the largest deviation from the two extremes. It finds the same 1.40862 dB deviation with 383,808,000 fewer Goertzel recurrence steps.
