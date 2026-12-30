### An overlap query asks a model of many copies as a whole first

`overlap.model` and `overlap.models` went over every copy of an instanced model, and
worked out where each point of a rain is, for a volume of any size anywhere (#2005).

- The sphere round all the copies is asked first: a query away from it costs one
  test, of 100 copies as of 120,000.
- Of a mesh's copies that a renderer has cut into clusters, only those in the
  clusters the volume touches are asked.
- The hits and their order are the same. `overlap.copies_asked(hits)` says how many
  copies the last query was put to.
