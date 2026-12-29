### Fixed

- **A dry road's tyres are as loud as asked** (#2106). `car.road_wave` was 3 dB low at 800 Hz and 5 dB high at the top against LR 601's spectrum, and lost 7.3 dB to the A weighting where `car.road_level` gave back 6.4, so a road was heard 0.9 dB(A) too quiet. The wave is within 1.5 dB of the spectrum now and the level gives back the 6.9 dB it loses.
