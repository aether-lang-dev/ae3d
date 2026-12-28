# Instance uploads: the copies changed, not the stream

An instanced model -- a field of crops, a street's props, a flock -- is one
stream of copies sent to the device. Before this, changing one copy (a crop
cut, a prop destroyed, a colour or a datum of the program's own changed) sent
the whole stream again: 4096 copies, 320 KB on Vulkan, for one crop; and a
still stream cut into clusters (#19) was taken out of its clusters to do it.

Now each per-copy setter marks the copy, and the renderers send only the
marked ranges:

| Setter | Marks |
|---|---|
| `model_set_instance_position`, `model_set_instance_transform`, `model_set_instance_extras`, `model_set_instance_stretch` | the copy, moved |
| `model_set_instance_color`, `model_set_instance_data`, `model_set_instance_alpha`, `model_set_instance_phase` | the copy |
| `model_set_instance_positions(_yaw)`, `_colors`, `_datas`, `_phases`, `_scales`, `_draw_count`, `model_remove_instance`, `model_enable_*` | the stream, whole |
| the first colour, datum or opacity of a stream (it turns them on for every copy) | the stream, whole |
| `model_set_instance_draw_count` with the number it already draws | nothing (#1698) |

The rays' records of a stream hold its copies' places and sizes alone, so
they are written again only after a setter that moves a copy or changes their
number (`Model.places_updated`), not after a phase, a colour or a datum.

Marks within 32 copies of a range join it; up to 64 ranges are kept, and past
that the two nearest are joined -- up to 64 joins, after which the stream goes
whole (scattered marks by the thousand cost less sent whole than joined). A program that writes a stream itself
through `geometry.inst_*` calls `core.model_instances_changed(m)` (the
engine's own modules that did so -- cells, particles, scatter, creatures, the
scene loader -- now do).

## On each renderer

**Vulkan** (`vkmesh.update_instance_ranges`). A changing stream lives in a
ring of host-visible buffers, one written per update. Each buffer of the ring
keeps the ranges it is behind by -- up to 128, merged when within 8 places --
and an update adds its ranges to every buffer and writes the next buffer's
own: the records (80 bytes a copy, 96 with data, packed as a whole send packs
them) for those places only. A buffer behind by more than it can hold, or
newly made, is written whole.

The buffer written is the one drawn longest ago, never the bound one, and
only once the last frame that drew it is done on the device. It used to be the
frame slot's, which, when a stream stood still for a frame and then changed,
was the buffer the frame before was still drawing from: a write under a frame
in flight. A stream written once a frame finds its buffer done in a ring of
two: the frame has already waited on that fence. One written for a view and
again for the window has a third and a fourth made, and past `RING_MOST` waits
for the frame that drew the oldest (#1746).

**OpenGL** (`send_ranges`). `glBufferSubData` of each stream's bytes for the
ranges: the matrices (or a point's 48 bytes), the colours, the data, a
crowd's phases. The driver orders the writes after the draws that read them.

**Clusters.** A still stream is sent in its clusters' order. A ranged change
that moves no copy is written at each copy's place in that order and the
clusters are kept; a moved copy leaves its cluster's sphere, so a move in a
clustered stream sends the stream whole in its own order, as before, until it
is still again. A stream that moves every frame is not clustered, and its
moves go as ranges.

The first change after a stream was sent whole goes whole into the ring's
other buffer on Vulkan (it is behind by everything); from then on each change
is its ranges and the ranges of the change before.

## Measured

`core.instance_upload_bytes()` counts the bytes of instance streams both
renderers send (`instance_upload_reset` zeroes it);
`core.set_ranged_instance_uploads(false)` sends every changed stream whole, as
before, which is what the test holds the ranged sends to.

`tests/test_instance_uploads.ae` on a field of 4096 cubes, clustered: every
frame after a ranged send -- ten copies recoloured, forty more, a copy moved,
one scaled to nothing, data turned on, one copy's data, forty ranges merged, a
new draw count -- is the frame a whole send draws, 0 channels different, on
OpenGL and on Vulkan; ten copies send a few kilobytes where the stream is
hundreds, and forty send more than ten.

## The bounds of the copies

A model's bounding sphere holds every copy where it is drawn: by the copy's own matrix alone, or for a point at its place
with the model's turn and scale. The model's own position moves no copy, and so does not move the sphere.

Every setter marks the sphere as behind, and each renderer brings it up to date as its frame starts, before the lamps, the
shadows and the cull read it. The ranges above say which copies moved: the sphere grows over those, and is worked out
whole once as many as a quarter of the copies have moved since it last was, so it closes again when they come home. With
one copy moving each frame that is about 0.07 microseconds a frame at 1,000 copies and at 100,000, where working out
100,000 whole takes 1.4 ms (Windows desktop).

A program that reads `bounding_center` or `bounding_radius` between frames calls `core.model_fresh_bounds(m)` first; the
rays, the overlap queries and the agent do. Copies written straight into the matrices (`geometry.inst_set_matrix`) are the
program's to announce, with `core.model_instances_changed(m)`.
