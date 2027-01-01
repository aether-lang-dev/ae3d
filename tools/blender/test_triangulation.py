"""Exercise the real loop data in Blender, without opening a window.

    blender -b -t 1 --factory-startup --python-exit-code 1 --python tools/blender/test_triangulation.py
"""

from pathlib import Path
import sys
import tempfile

import bpy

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


if __name__ == "__main__":
    obj = fixture()
    check_triangles(obj.data)
    check_obj(obj)
    print("Blender triangulation checks passed")
