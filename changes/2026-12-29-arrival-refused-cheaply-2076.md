### A figure too near its mark no longer pays for the asking (#2076)

A figure sent running onto a slot asks at every step whether it can plan its way there, until it can. Where it is too near for any plan, each of those steps worked every plan out again: 74 microseconds each. The ends of the curves are now kept in a table, and an ask that comes nowhere near to fitting is refused by it at 15 microseconds. The answers are the same: of 4,256 asks over speeds, distances and turns, the same 3,087 are taken up, the same way.
