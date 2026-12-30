### Drops on a pane made of two faces (#2157)

- `lens.on_glass` takes a pane with an outer and an inner face of the same U and
  V: its way out is the outer's, the one outside the bend. It was the mean of the
  two, which is nothing but rounding.
- `lens.on_glass_out(e, sheet, out)` has the weather's side from the caller, for a
  flat pane, whose faces are as large as one another. `on_glass` gives null there,
  and where the faces' pictures are each other's mirror.
- The drops are on the outer face and drawn once, on the face turned to the eye:
  from inside where the eye's ray, bent into the glass, comes to them. They were
  drawn on both faces, or on the inner where faces turned away are left out.
