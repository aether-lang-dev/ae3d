### Hear the approach pitch through a fast crossing (#2328)

- Enable `audio.set_emission_doppler(source, true)` to project both
  source and listener velocity along the arriving wave. The source
  position when it emitted that wave is estimated from its motion.
  For a pass at 80 m/s the tone still sounds 97 cents higher than its
  stationary pitch when the source is directly beside the listener.
- Existing sources keep their original behavior. The option also
  round-trips as a field on an Audio Source component.
