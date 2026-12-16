### test_frame_cap: frames judged against the cap's cadence (#1550)

- The cap keeps its cadence through a frame late by less than a period, so the frame after a late one starts that much sooner than a period after it. The test stamped each frame after its draw and judged intervals alone. On a shared runner, one frame 3 ms late (36.3 ms) and the next back on time (29.05 ms) failed, and a draw's jitter read as the cap's.
- Each frame is now placed by the loop's own measure of its start (`engine_real_delta_time`, taken right after the cap's wait). It is checked against its deadline on the cap's cadence: a period after the last deadline, restarted from a frame more than a period late, as `engine_set_frame_cap` documents. The bound is unchanged at 2 ms.
- It passes on a loaded machine with frames from 6 to 183 ms, never early by more than a microsecond. It fails with a cap that waits only 90 percent of its period (146.7 ms early at 30).
