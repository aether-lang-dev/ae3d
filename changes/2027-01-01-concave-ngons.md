### Blender export

- Preserve UVs and split normals when tessellating concave n-gons (#2279). A mesh with 13 concave caps went from seven inverted triangles to none in Blender 5.2.1. Its other 68,814 triangles kept their previous corner order.
