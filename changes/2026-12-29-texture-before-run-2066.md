### Fixed

- `engine.load_texture` and `engine.load_data_texture` before `engine.run` give
  0 and say why, as documented. They ended the program in the driver (#2066).
