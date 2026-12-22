### A tyre's slope and peak by formula

- **#1650.** The slip's relaxation took the tyre force's slope from four Magic
  Formula evaluations, and the peak's slip from 40 halvings, for every wheel in
  every step. The slope is now the formula's own derivative, one evaluation. The
  peak is Newton's method from a start it cannot step past: 5 or 6 rounds as a
  rule, 11 at the most over 200,000 tyres, within 5e-13 of the halving's.
- `tests/test_tyre` holds the relaxation to the force's own slope (within 1e-8)
  and the peak to a scan of the force at four curvatures.
