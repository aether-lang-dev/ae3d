### The people plaza leaves its car to the engine's steering (#1078)

- The plaza no longer picks its walkers other goals to keep them off a car that has stopped or is going off (`crosses_car`): `character.obstacle_add` alone has them step round it. Over 48 layouts of 20 s, 8 people met the slow car, 9 with the workaround. The car waits longer for people in its way, 0.5 s a run and not 0.06.
- `plaza car slow` in its report counts the walkers against the car while it brakes, stands or goes off, and how long it was held for someone.
