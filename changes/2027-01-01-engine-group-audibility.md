### Engine voices at a distance

- `car.set_group_audibility(true)` lets a field of quiet engine outlets reach the existing RMS floor together (#2260). The loudest eligible outlets share the same voice budget. Playback gain and the default per-outlet policy are unchanged.
