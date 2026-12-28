# Held items

Things a figure holds by their handles: a knife, a sword, an axe, a bowl, a rifle, a pistol. The module is `ae3d.items` (#925); the hands, the wrist and the arms' room are ikrig's ([ikrig.md](ikrig.md#the-whole-body-aim-look-hands)). The program is [`examples/docs/held.ae`](../../examples/docs/held.ae). What an item is for (a weapon, a tool, a bowl of soup) is the game's; how a body holds, carries, aims and lowers it is the engine's ([engine-and-game.md](engine-and-game.md)).

## A kind is data

A kind is a file (`tests/fixtures/items/README.md` lists every line): its handle (a segment and a radius in the item's frame), where along it the main hand goes and the stretch a second hand may slide along, a trigger for the index, an edge, its mass and centre, the sockets it is carried at, an aim frame, a sight or a butt, and the takes that swing it. The kinds in the repository are a knife, an arming sword, a longsword, a felling axe, a baseball bat, a 9 mm pistol, an assault rifle, a racing wheel gun and a soup bowl, each with a real one's lengths and mass.

**The grips rule.** A thing is held by where it is gripped and by what it weighs, not by a pose made for it. The hand closes on the handle until the fingers touch it (`ikrig.hands_wrap`), the index lies on the trigger (`hands_trigger`), a second hand goes on its own grip, and the item rides on the main hand as on a socket. Its weight leans the trunk away from it (`ikrig.hands_load`), slows the walk by half its share of the body's mass (`character.laden_pace`) and slows its swings by the arm's and the item's inertia about the shoulder. So a heavy thing changes the gait and a light one barely does. `tests/test_hold_pistol.ae` prints the posture with the 0.85 kg pistol carried beside the same person with empty hands, on 2026-11-30 at `83958b0e`: walking, the chest leans 6.49 degrees against 6.61 and the right hand rides 2.06 cm under the pelvis against 2.34.

## Holding one

<!-- example: examples/docs/held.ae#hold -->
```aether
pistol = items.item_new(e, kind, engine.object(e, "Pistol", null))
held = items.hold(pistol, character.animator_of(hero), 1)   // in the right hand (1): carried with the wrist straight
```

`items.kind_read(path)` reads a kind, `items.item_new(e, kind, object)` makes one in the world, and then:
- `hold(it, a, side)` puts it in a hand at once (0 left, 1 right);
- `carry(it, a, socket)` puts it at a socket on the body (a hip, a thigh holster), and `draw` and `sheathe` take it to the hand and back over `REACH` (0.5 s) and `RETURN` (0.4 s), the item never jumping;
- `swing(it, n)` plays its kind's swing take, its edge swept against the world each step (`hits`, `hit_object`, `hit_ragdoll`);
- `aim(it, point, weight)`, `ready(it, how)` and `aim_off(it)`, below;
- `work(it, at, way, roll)` and `work_off(it)` put a tool to its work, below.

A kind with `carry neutral` (the pistol) is carried with the wrist straight, its front along the forearm (`ikrig.hands_wrist_neutral`): left on a walk's relaxed hand, a pistol grip's 18 degree rake pointed the muzzle in at the thigh (#1097).

A kind with `carry front` (the wheel gun) is carried before the trunk on its `aim` frame, standing and at any gait, both hands on their grips and no trunk aim: a two-handed tool whose grips are 14 cm apart has no place at the side that both arms of a walk reach, and its second hand was up to 36 mm off its grip there (#1805, `tests/test_tool_work`).

## Aiming

<!-- example: examples/docs/held.ae#aim -->
```aether
items.ready(pistol, how)                               // aimed, or at the low or the compressed high ready
items.aim(pistol, point, 1.0)                          // each step: the trunk turns its sight line onto the point
character.look(hero, point)
character.move(hero, core.vec3(0.0, 0.0, 0.0), ahead)  // standing, facing the point's way
engine.update(e, STEP)
```

`aim` is called every step, so the point can move. What it does depends on the kind:
- **Shouldered** (a kind with a `butt` and a `sight`: the rifle): the butt goes in the main side's shoulder pocket, the sight line to the eye on that side, the head brought down onto the stock, and the trunk turns that line onto the point.
- **Held out** (a `sight` and no `butt`: the pistol, #1092): the sight line goes on the main eye's line ahead, as far out as keeps each palm within its arm's soft reach (`SOFT_REACH`, 0.97 of the arm), both hands on the grip (the support hand's grip is `aimed`: held only while aimed or at a ready). The item stays in the main hand, which brings it up and down on the hands' spring; each arm's elbow is swivelled out of the trunk's flesh (the skin's vertices on the pelvis and spine) to no deeper than the hold's own pose has it.
- **Any other kind** with an `aim` frame rides on that joint.

**The readies** (`ready(it, READY_AIM | READY_LOW | READY_HIGH)`, #1010, #1097), eased between at a half-life of 0.12 s (`READY_HALF_LIFE`):
- shouldered, the weapon pitched about its butt, 37 degrees up or 32 down (`READY_UP`, `READY_DOWN`; TC 3-22.9's ready positions), the head level;
- held out, at the low ready the arms turn down straight at the main shoulder as far as both stay clear of the trunk and of each other, up to 45 degrees (police handgun courses' low ready); at the compressed high ready the sight line stays level along the aim's and the gun comes in toward the sternum as far as both wrists stay in their easy range and the arms clear of the trunk and each other. Each is fitted to the figure as it stands when asked.

**Letting go** (`aim_off`, #1098): the trunk's aim eases out on the point it was on, not the world's origin, and a held-out item is lowered by the hand that holds it. `character.aim_off` does the same for a character's aim offset, pitched at the point last aimed at and weighed as the ready layer is, so the two ease off together.

<!-- example: examples/docs/held.ae#lower -->
```aether
items.aim_off(pistol)                                  // lowered to the carry, the trunk let go on the point it was on
items.ready(pistol, items.READY_AIM)
character.look_ahead(hero)
```

## A tool at its work

A wheel gun on a nut, a drill on a hole, a nozzle in a filler: the point is a few centimetres from the grip, and an aim is the wrong tool for it, because turning the trunk moves the grip by as much as the point is away. `work(it, at, way, roll)` (#1803) places the tool from the work instead, as UE5 drives a two-handed tool from the tool with both hands' IK on its sockets. Its kind names its working end (`work <point> <way>`); that end goes on the world point `at`, along the world's `way`, turned `roll` radians about it.

- **The hands** both stay on their grips: the main hand brings the tool there, the second holds it where its kind says.
- **The trunk** helps only with what the arms do not reach alone (`ikrig.hands_hold_reach`): up to 60 degrees of bend and 35 of twist, spread up the spine.
- **Out of reach** of both, the tool stops short, still along its way and in both hands. `work_short(it)` says by how many metres, so the game can move the person.
- Call it every step to follow work that moves. Given other work, the hands take the tool there at 0.8 m/s on average (`WORK_PACE`). `work_off(it)` lets go, and the tool comes back to the carry. It is not aimed or swung while at its work.

`tests/test_tool_work.ae` (38 checks, 2026-12-24): the UE5 mannequin with an 8.2 kg wheel gun, its socket put on six points before it. At all six the socket is on its point and its way, and both palms on their grips, to under a thousandth of a millimetre. The furthest, 0.78 m ahead at 1.0 m high, brings the trunk over 21 degrees; within the arms' reach it stays as the take has it. Between works no hand passes 1.2 m/s, and no arm joint turns faster than the takes' own.

## What it is held to

`examples/docs/held.ae` on 2026-11-30 at `83958b0e` (built with 0 warnings, exit 0): carried at a walk, the muzzle 81.0 degrees under level; aimed, the barrel 0.14 degrees off its point; at the low ready the muzzle 30.9 degrees under level; at the high ready 0.03 degrees off level and 0.09 off the point; aimed again, 0.16 off; lowered, no longer aiming and still in hand. It exits 1 when the barrel is more than a degree off or the low ready is not under level.

`tests/test_hold_pistol.ae` (13 checks, 2026-11-30, `83958b0e`): the UE5 mannequin on 100STYLE's gaits with the pistol in its right hand, beside the same person with empty hands under the same commands, over a 30 s cycle of stand, walk, stop, run, stop, a turn on the spot, an aimed walk and stand, the low ready, the high ready, aimed again, the low ready again and lowered to the carry.

| | measured | held to |
|---|---|---|
| aimed: the barrel off its point; the support hand off its grip | 0.39 degrees; 0.10 mm | 1 degree; 5 mm |
| the arms' flesh in the trunk's, worst phase, pistol against empty hands | 1.30 against 1.38 cm (the stop) | no deeper than the empty hands' |
| the arms apart, aimed or at a ready | 0.51 cm at the least | not inside each other |
| low ready: the muzzle under level; a palm off its aimed reach | 30.5 to 30.9 degrees; 0.76 cm | 30 to 45 degrees; 3% of the arm |
| high ready: the muzzle off level; off the point's way; the gun from the trunk | 0.16 degrees; 0.013 degrees; 30.4 cm (aimed 38.4) | within a degree; drawn in from the aim |
| carried at a walker's pace: the muzzle off straight down; forward of it | 30.4 degrees at most; 0.3 to 30.1 | 45 degrees (`CARRY_CONE`); never behind |
| wrists aimed or at a ready: to the little finger; extended; an elbow | 28.5; 20.6; 128.5 degrees | 30; 70; 150 (AAOS 1965) |
| the fastest arm joint | 12.49 rad/s (the takes' own 14.66) | the takes' own |

`tests/test_aim_off.ae` (5 checks, 2026-11-30, `83958b0e`), the mannequin 15 m off the origin, aimed at a point 10 m ahead and let go: the trunk's aim point 0 m from the point aimed at once let go, the fastest joint lowering 0.84 rad/s by the trunk's aim and 4.70 by a character's aim (the takes' own 14.86). Before #1098 the trunk's aim eased out toward the world's origin and swung the trunk round to it.

`tests/test_rifle_ready.ae` holds the shouldered rifle (#1010) to a person shouldering one (Army FM 3-22.9's firing positions): the butt within 3 cm of the shoulder pocket, the eye within 2 cm of the sight line, the sight line within a degree of a point sweeping 35 degrees either way, each hand within 5 mm of its grip and each wrist within 35 degrees of straight, the elbows down, aimed and at either ready. On 2026-11-30 at `83958b0e` (12 checks): aimed at the sweep, the butt 0.04 cm off the shoulder pocket, the eye 1.04 cm off the sight line and the sight line 0.16 degrees off the point; at the low ready the muzzle 32.1 degrees under level, the butt 2.86 cm off the pocket; at the high ready 37.2 degrees over level, 2.56 cm (bounds 30 to 50 down, 30 to 45 up, 3 cm).

## Costs

A held item's cost is the hands' (the fingers closing, the arms kept out of the trunk) and the look's down the sights. `test_hold_pistol` prints a step of the two figures (the one holding, the one with empty hands) with the pistol aimed, at a ready and carried; the difference is the hold's, one figure. Built `-O2`, on 2026-11-30 at `83958b0e` on a shared machine: 103.6 µs a step aimed (raising it among that), 103.8 at a ready, 76.0 carried, so aiming or readying adds about 28 µs to the figure over carrying. The aimed hold was made cheaper with every pose the same (#1099): the rig made anew only under the joints a solver turned, and the trunk's flesh gathered once into balls tested before any point.

## Limits and known issues

- **Running with a pistol** (#1135, open): carried at a run, the muzzle follows the run's forearm up toward level, -2.9 to 93.3 degrees forward of straight down (the empty hands' forearm -2.4 to 92.6), where a person runs at the low ready or in a retention hold. The fix is a hold chosen by gait, from the item's data.
- The low ready reaches 31 degrees on the standing mannequin, short of the manuals' 45: the arms turn down only as far as they stay clear of the chest, and the arm solve does not bring the shoulders forward (`tests/test_hold_pistol.ae`'s `LOW_LEAST`).
- A palm hold never engages on a UE5-named rig without metacarpals (#931).
- Two-person holds (handing over, carrying, grappling): #909.
