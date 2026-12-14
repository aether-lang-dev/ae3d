### A car's engine heard from each exhaust outlet (#1477)

- `ae3d.audio`: a source sounds from a point on its object (`set_offset`, metres in the object's frame, turned with it; `offset`, `source_position`), so one object carries several sources where they are.
- `ae3d.car`: a recorded engine has outlets, each its own stream at its point on the car with its own voice or bank, made at the car's revs and load (`sound_outlet`, `sound_outlet_bank`, `sound_outlet_place`, `sound_outlets`, `outlet_sound_of`, `OUTLETS` 4). The first is the engine's sound as before; one outlet behaves as the single source did. The engine's level is the outlets' together, summed as unrelated sounds.
- Why: Paddock's paddock.exhaust makes each bank's tailpipe; summed to one stream a cross-plane V8's burble fell from 0.53 of a bank's sound to 0.00003, a flat-plane V8's figure.
- `tests/test_engine_voice`: two outlets 0.9 m apart on a car turned half round, heard 0.9 m apart and at their turned points (0 m off), panned -0.11 and 0.11 from behind, no underrun on either, each at 1/sqrt(2) of one outlet's volume, and every outlet's stream freed with the car.
