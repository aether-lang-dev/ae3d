# Held item kinds

What `ae3d.items` reads (#925): each a kind of thing a figure holds by its
handle. Lengths are metres and masses kilograms, from real ones; every
point is in the item's own frame, its handle along +y from the butt (or
the pommel) at the origin, its front (the edge's way, the muzzle's) +z.

| file | what | length | mass |
|---|---|---|---|
| `knife.item` | a kitchen knife: a 11 cm handle, a 15 cm blade | 0.26 | 0.15 |
| `sword.item` | an arming sword, one-handed: a 10 cm grip, a 76 cm blade | 0.93 | 1.1 |
| `longsword.item` | a longsword, two-handed: a 26 cm grip, a 94 cm blade | 1.22 | 1.5 |
| `axe.item` | a felling axe, two-handed: a 90 cm haft, a 2.2 kg head | 0.91 | 3.2 |
| `bat.item` | a baseball bat, two-handed | 0.84 | 0.9 |
| `pistol.item` | a 9 mm pistol, its grip raked 18 degrees, a trigger, a sight; aimed held out in both hands | 0.19 | 0.85 |
| `rifle.item` | an assault rifle: a pistol grip, a fore-end for the other hand, a trigger | 0.95 | 3.6 |
| `wheel_gun.item` | a racing wheel gun: a pistol grip, the second hand round its body, a trigger, a working end (its socket) | 0.21 | 8.2 |
| `bowl.item` | a soup bowl, 26 cm across, cradled from under its sides in both hands, a carry pose | 0.26 | 0.8 |

A kind declares:
- `mass`, and `centre` (of mass);
- `handle <from> <to> <radius>`: the part a hand closes round, a segment;
- `front <x y z>`: the way the fingers' knuckles face holding it;
- `grip main <from> <to>` and `grip off <from> <to>`: where along the
  handle (0 its from end, 1 its to end) the main hand's middle goes, and
  the stretch the second hand is free to slide along; a `grip off` on
  another part with its own `radius`, `segment <a> <b>` and `front` (the
  way that hand's knuckles face: a rifle's fore-end, held from under it);
  and `mirrored` where the second hand mirrors the main across the item
  (a bowl's, a tray's) rather than stacking on the handle with it (an
  axe's); either grip may end `roll <radians>`, how far the hand may turn
  round it to bring its elbow down with its wrist in its range (a rifle's
  round fore-end; none for a pistol grip, held as shaped);
- `butt <x y z>` and `sight <x y z>`: a shouldered weapon's butt plate's
  middle and a point on its sight line (the line along its front). Aimed,
  its butt goes in the main side's shoulder pocket, its sight line to the
  eye on that side (the head brought down onto the stock), the trunk turning
  that line onto the point (`items.aim`); at the ready it is pitched about
  the butt, muzzle down or up, the head level (`items.ready`);
- `trigger <x y z>`, for the index;
- `edge <from> <to>`: a blade's edge or a club's striking face;
- `socket <name> <joint> <offset> <up> <front>`: where it is carried, by a
  joint named as UE5's mannequin names it, offset from the joint and turned
  in the body's frame (x to its left, y up, z ahead), its handle along `up`
  and its front along `front`;
- `aim <joint> <offset> <up> <front>`: where it is held aimed
  (`items.aim`), read as a socket is: a rifle on the chest, its butt at the
  right shoulder, bladed across it. Aimed, it rides on that joint, the
  trunk turns the line from its main grip along its front onto the point,
  and both hands go on their grips. A kind with a `sight` and no `butt` (a
  pistol's) is held out instead: its sight line along the line from the
  main eye straight ahead (the aim's `front`), as far out as puts the main
  palm at the arm's soft reach, the main hand bringing it up from where it
  is and down again (the item never leaves the hand); the aim's offset is
  not read;
  At the ready (`items.ready`) a held-out kind stays in both hands: at the
  low ready its arms turn down straight at the shoulders, as far out as
  aimed, the muzzle up to 45 degrees under the aim's line as far as the arms
  stay clear of the chest; at the compressed high ready its sight line
  stays level along the aim's and the gun comes in toward the sternum as
  far as the wrists, the trunk and the other arm allow;
- `grip off ... aimed`: a second grip held only while the item is aimed or
  at a ready (a pistol's support hand), the item one-handed otherwise;
- `work <point> <way>`: a tool's working end and the way it works along (a
  socket's face and its axis, a drill's tip, a nozzle's mouth). Put to its
  work (`items.work`), that end goes on a point of the world along a way of
  the world, both hands on their grips; a second grip that is `aimed` is
  held then too;
- `carry neutral`: carried in the main hand, when not aimed, at a ready or
  swung, with the wrist straight (ikrig.hands_wrist_neutral): its front
  along the forearm, not where the take's relaxed wrist points it (a
  pistol's muzzle down by the thigh, not in at it);
- `carry front`: carried before the trunk on its `aim` frame, standing and
  at any gait, each hand on its grip, with no trunk aim and no look; for a
  two-handed tool whose grips are closer together than the arms hang apart.
  Without it such a tool rides at the side with its main hand and the second
  hand does not reach its grip (the wheel gun's was 36 mm off). Needs an
  `aim`. Aimed or put to its work, it goes there from the carry and back.
  With a `gait run low|high` as well, it is carried at that ready;
- `gait run low|high|carry`: how it is held while its holder runs (a gait
  whose feet are each down under half its cycle, read from the takes' foot
  contacts: `animator.running`) and it is not aimed: at the low ready
  (`low`) or the compressed high ready (`high`), both hands on it as at
  that ready, with no trunk aim and no look; or carried as at a walk
  (`carry`, the default). Needs an `aim`. An aim let go at a run goes on to
  that ready; the run ended, it is lowered as an aim is;
- `hold <animation>`: the pose its arms are held in while it is held
  between swings, that take's first frame (a sword's ready guard), on the
  main arm, and on both for a two-handed kind (a bowl's carry);
- `swing <animation>`: a take that swings it (its strike where the main
  hand goes fastest).
