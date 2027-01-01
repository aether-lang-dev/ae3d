"""Exercise the real loop data in Blender, without opening a window.

    blender -b -t 1 --factory-startup --python-exit-code 1 --python tools/blender/test_triangulation.py
"""

from pathlib import Path
import sys
import tempfile

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import ae3d_export as exporter


def fixture():
    # Both windings of a U (area 7). A fan from corner zero crosses the
    # notch. Interleave convex faces, sharing vertices but not their UVs.
    outline = [(0, 0), (3, 0), (3, 3), (2, 3), (2, 1), (1, 1), (1, 3), (0, 3)]
    vertices = [(x, y, z) for z in (0, 1) for x, y in outline]
    vertices.extend([(4, 0, 0), (6, 0, 0), (7, 1, 0), (6, 2, 0), (4, 2, 0)])
    vertices.extend([(8, 0, 0), (10, 0, 0), (11, 1, 0), (10, 2, 0)])
    faces = [
        (0, 1, 9, 8),                  # equal diagonals
        tuple(range(8)),
        (0, 8, 15),
        tuple(reversed(range(8, 16))),
        (16, 17, 18, 19, 20),          # convex fan
        (21, 22, 23, 24),              # second diagonal is shorter
    ]
    mesh = bpy.data.meshes.new("Caps")
    mesh.from_pydata(vertices, [], faces)
    uv = mesh.uv_layers.new()
    for i, loop in enumerate(uv.data):
        loop.uv = (i / 64, 0.5)
    obj = bpy.data.objects.new("Caps", mesh)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def check_triangles(mesh):
    warnings = []
    result = exporter.triangulate(mesh, warnings, mesh.name)
    assert result[:2] == [(0, 1, 2), (0, 2, 3)]
    assert result[8] == (12, 13, 14)
    assert result[15:18] == [(23, 24, 25), (23, 25, 26), (23, 26, 27)]
    assert result[18:] == [(29, 30, 31), (29, 31, 28)]
    for face, start in ((1, 2), (3, 9)):
        polygon = mesh.polygons[face]
        area = 0
        for tri in result[start:start + 6]:
            assert set(tri) <= set(polygon.loop_indices)
            a, b, c = (mesh.vertices[mesh.loops[i].vertex_index].co for i in tri)
            signed = (b - a).cross(c - a).dot(polygon.normal) / 2
            assert signed > 0, tri
            area += signed
        assert abs(area - 7) < 1e-6, area
    assert not warnings, warnings


def check_obj(obj):
    depsgraph = bpy.context.evaluated_depsgraph_get()
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / "caps.obj"
        exporter.write_obj(obj, depsgraph, path, None, [])
        first = path.read_bytes()
        exporter.write_obj(obj, depsgraph, path, None, [])
        assert first == path.read_bytes()
    # Each UV identifies a loop uniquely, even across a hard edge.
    mesh = obj.data
    tables = {"v": [], "vt": [], "vn": []}
    seen = set()
    for line in first.decode().splitlines():
        kind, *fields = line.split()
        if kind in tables:
            tables[kind].append(tuple(map(float, fields)))
        if kind == "f":
            for corner in fields:
                v, t, n = (int(index) - 1 for index in corner.split("/"))
                uv = tables["vt"][t]
                i = int(uv[0] * 64)
                assert uv == (i / 64, 0.5)
                loop = mesh.loops[i]
                seen.add(i)
                assert tables["v"][v] == exporter.to_y_up(*mesh.vertices[loop.vertex_index].co)
                assert tables["vn"][n] == tuple(round(x, 6) for x in exporter.to_y_up(*loop.normal))
    assert seen == set(range(len(mesh.loops)))


def check_occlusion(obj):
    # Put another mesh first to exercise the global vertex offset. A
    # twisted quad keeps the bake's historical first-corner split.
    mesh = bpy.data.meshes.new("Twisted")
    mesh.from_pydata([(-3, 0, 0), (-1, 0, 0), (-1, 2, 1), (-3, 2, 0)], [], [(0, 1, 2, 3)])
    quad = bpy.data.objects.new("Twisted", mesh)
    bpy.context.scene.collection.objects.link(quad)

    # Only the higher U is translucent. Its transmission must occupy
    # exactly the same slots as its BVH triangles.
    pane = bpy.data.materials.new("Pane")
    if pane.node_tree is None:
        pane.use_nodes = True
    if hasattr(pane, "surface_render_method"):
        pane.surface_render_method = "BLENDED"
    else:
        pane.blend_method = "BLEND"
    shader = next(n for n in pane.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    shader.inputs["Alpha"].default_value = 0.25
    obj.data.materials.append(bpy.data.materials.new("Solid"))
    obj.data.materials.append(pane)
    obj.data.polygons[3].material_index = 1

    tree = exporter.scene_bvh(bpy.context.evaluated_depsgraph_get(), [quad, obj])
    up = Vector((0, 0, 1))
    assert exporter.sky_passed(tree, Vector((1.5, 1.9, -0.5)), up) == 1.0
    assert exporter.sky_passed(tree, Vector((2.5, 2.3, -0.5)), up) == 0.0
    assert exporter.sky_passed(tree, Vector((2.5, 2.3, 0.5)), up) == 0.75
    hit = tree.tree.ray_cast(Vector((-2, 1, -0.25)), up, 1.0)
    assert hit[0] is not None and abs(hit[0].z - 0.5) < 1e-6


if __name__ == "__main__":
    obj = fixture()
    check_triangles(obj.data)
    check_obj(obj)
    check_occlusion(obj)
    print("Blender triangulation checks passed")
