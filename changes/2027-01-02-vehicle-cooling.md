### Vehicle cooling hardware

- A car can keep its radiator when its engine changes (#2302). Set
  `VehicleSpec.radiator_conductance`, `thermostat`, `coolant_capacity`
  and `ram_speed` independently. Zero keeps each default. In the damage
  suite the same fitted radiator sheds 120 kW ten degrees above opening
  before and after a 50% increase in peak engine power.
