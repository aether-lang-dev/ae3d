### Stable pitch when drawing between physics steps (#2330)

- Place sources and object listeners at the drawn pose. A steady source
  moving at 60 m/s in a 120 Hz simulation could lose its Doppler shift
  for whole frames at 144 FPS and then regain it on the next frame.
  Microphones moving with the source now stay at the same pitch throughout.
