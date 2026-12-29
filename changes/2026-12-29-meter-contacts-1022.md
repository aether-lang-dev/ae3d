### A take played as it is reads its own contacts, not its height (#1022)

- `metrics.meter_contacts(m, left, right)` tells a meter which feet stand this
  frame. A walk whose soles sink 29 mm into the floor read 166 mm of skating,
  the start and the end of each swing taken for standing. `tools/anim_viewer`
  tells its meters the takes' contacts.
- A knee's way out or in is read against the way the rig's toes point: one whose
  left and right are named the other way round read 178 degrees out.
