### Ray shadows: the rays follow the sun when the cascades are skipped (#1421)

- The shadow rays took the sun's direction from the cascades' fit. Where the rays shade every caster, that fit is skipped (#492), so the rays kept the last map frame's sun. A scene the rays had whole from its first frame got no direction at all, and nothing cast.
- The renderer now takes the key light's direction every frame, whether the cascades are drawn or not.
- `test_ray_shadows` turns the sun with the rays alone shading and checks that the shadow turns with it.
