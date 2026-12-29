### A flooded road takes no rubber, and tyres on it do not smoke (#2041)

- **`car.marks` and `car.smoke` go by the scene's wetness**
  (`engine.wetness`), as `car.spray` does. Rubber is worn off and heated where
  the tread touches the road, not where it rides on water: half wet, a mark is
  half as dark and the smoke half as thick; under a full film there is
  neither. Every car that slid on a flooded road left dry black rubber and
  smoke behind it.
- **On a road so wet that no mark on it could be seen** none is laid
  (`car.MARK_SEEN`, one step of an 8-bit picture over asphalt), and
  `car.mark_on` says no.
- **Marks laid dry and rained on** take the road's film like any other
  material: they are lit by the same shader, with no porosity.
- **Held by** `tests/test_car`: the same launch and lock-up dry, half wet and
  under a full film.
- **Not in it:** the lighter track a tread clears in the film for a few
  seconds.
