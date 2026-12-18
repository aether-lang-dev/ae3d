# A program's own canvas

A program can draw meshes of its own with shaders of its own, written in
Aether with `quote`, into a canvas: a picture with depth, the program's,
drawn each frame before the frame's own passes and shown in a rectangle of
the frame as its shaders wrote it, through no tone curve. A world of the
program's making (terrain a vertex shader raises, say), or anything a
vertex and a pixel shader of its own draw better than ae3d's materials.
The same pair can draw a canvas on the CPU too, with no GPU
([On the CPU](#on-the-cpu-the-same-pair-native-over-every-core)).

```aether
canvas = engine.canvas_new(e, 480, 480)          // once the engine has started
globe = engine.mesh_new(e, mesh)                  // an ae3d.core mesh of the program's
...
_l = gpu.set_m4(vs, "lens", engine.canvas_lens(e, frustum))   // each frame
engine.canvas_begin(e, canvas, 0.1, 0.12, 0.2, 1.0)           // cleared to, and the last frame's draws off
engine.canvas_draw(e, canvas, vs, ps, globe_spirv.globe(), globe, true, false, null, 0)
engine.canvas_show(e, canvas, x, y, 480, 480)
```

## The pair

`vs` is a vertex shader, `ae3d.gpu`'s `vertex(name) quote | v: V | {...}`:
its parameter a struct of the mesh's vertex, fields named as ae3d's vertex
has them (`position`, `uv`, `normal`), and it returns a struct of its clip
`position` and its varyings. `ps` is a pixel shader whose parameter is that
struct. Each has its inputs, the parameters of the functions that make
them, set between frames with `gpu.set_float`, `set_vec3`, `set_vec4`, `set_m4` (an
`ae3d.shaderlib` `mat4`) and the rest. The pixel shader may sample
textures, given to the draw as the renderer's texture handles in its order:
an array of them, 8 bytes each, and how many.

## Pictures of the program's

`engine.texture_new(e, width, height, rgba)` makes a texture of RGBA bytes
the program has, from the top row: its bytes as they are, through no
colour curve, sampled nearest (the one texel a place falls in), repeating,
no mips. So a pixel shader reads exactly the bytes the program gave. The
program frees it with `engine.texture_free`.

A draw takes both shaders' inputs as they are when it is queued: the
program sets them again and queues the same pair for the next mesh, a draw
each. Draws are depth-tested and written, in the order queued, a mesh's
back faces culled when asked, and blended over what is there by its
pixel shader's alpha when asked (`over`, source-alpha blending, depth still
tested and written): queue see-through meshes after opaque ones, furthest
first. They stay queued, drawn every frame, until
`engine.canvas_begin` clears them; a program that changes nothing queues
nothing.

## Clip space

A canvas's vertex shader writes OpenGL's clip space on both renderers, y
up and z from -1 to 1 as a frustum makes it, when the matrix it multiplies
by has been through `engine.canvas_lens`: on OpenGL that is the matrix as
it is, on Vulkan its y turned over and its z halved into 0 to 1, as ae3d
does its own camera's (`vkdesc.clip_correct`).

## Vulkan: SPIR-V made at the program's build

As a screen pass's (`docs/screen-pass.md`), a pair's SPIR-V is made by a
small generator of the program's own, with `ae3d.quotegen.add_pair`, which
links the two by their varyings:

```aether
g = quotegen.begin("examples/lib/canvasglobe_spirv/module.ae", "examples/canvas.ae's pair")
quotegen.add_pair(g, "globe", canvasglobe.globe_vertex(ident(), ident()), canvasglobe.globe_lit(...))
os.exit(quotegen.finish(g))
```

Its hash is of both trees (`gpu.pair_hash`); a pair whose shaders have
changed since stops the program when it is first drawn, naming them.
OpenGL compiles the pair's GLSL the first time a pair of its shape is
queued.

## How it is drawn

On Vulkan a canvas is a colour image of the display's format and a depth
image, drawn by a render pass of its own (`ae3d.vkcanvas`) at the start of
the frame's commands, each pair a pass of its own made the first time it
is queued and grown as more of its draws are. On OpenGL it is an offscreen
target with depth, drawn at the start of the frame. Either way it is shown
through the view blit, as a view's picture is (`engine.view_blit`): its
colour written as it is and sampled through an sRGB view, so what was
written is what is shown.

## On the CPU: the same pair, native, over every core

A canvas can also be drawn with no GPU at all, by `ae3d.cpucanvas`: the
same pair, written out by `ae3d.quotegen.native_add_pair` as ordinary
Aether the program compiles with itself, run over a mesh's triangles into
a picture with depth in memory. The generator beside the program adds it
next to the SPIR-V:

```aether,fragment
n = quotegen.native_begin("examples/lib/canvasglobe_native/module.ae", "examples/canvas.ae's pair")
quotegen.native_add_pair(n, "globe", canvasglobe.globe_vertex(ident(), ident()), canvasglobe.globe_lit(...))
os.exit(quotegen.native_finish(n))
```

and the program draws with it as it would on the GPU:

```aether,fragment
jobs.start(0)                                              // the pool, once: a thread a core
c = cpucanvas.new(480, 480)
...
_l = gpu.set_m4(vs, "lens", cpucanvas.lens(frustum))      // each frame
cpucanvas.begin(c, 0.1, 0.12, 0.2, 1.0)
p = globe_native.globe_cpu(vs, ps)                         // the shaders' inputs as they are now
cpucanvas.draw(c, p, mesh, true, false)                    // the ae3d.core mesh itself, culled, not over
cpucanvas.pair_free(p)
rgba = cpucanvas.pixels(c)                                 // 480 * 480 * 4 bytes, row 0 the top
```

`globe_cpu(vs, ps)` reads both shaders' inputs (the captures `gpu.set_*`
sets) as they are when it is called, and is null when `vs` and `ps` are
not of the trees the module was written from (`globe_hash()`, as the
SPIR-V's). A draw is done when `draw` returns, and stays drawn until
`begin`.

It draws by the GPU canvas's rules, so the two pictures are one:

- **Clip space is Vulkan's** (y down, z 0 to 1), the space a quoted
  shader's native code works in (`screen_y_sign()` is -1 there):
  `cpucanvas.lens(m)` makes an OpenGL frustum that, as
  `engine.canvas_lens` does on Vulkan. Triangles are clipped to the near
  and far planes.
- **Pixel centres at a half, the top-left rule** at an edge two triangles
  share (a pixel on it is drawn once), corners snapped to 1/256 of a pixel.
- **The depth test less or equal**, written as a single, so the same mesh
  drawn again wins; **counter-clockwise in front**, the back culled when
  asked; `discard()` writes neither colour nor depth.
- **`over`** lays the colour on by the pixel shader's alpha and writes that
  alpha as it is; each colour is rounded to a byte as a UNORM target does.
- **Varyings interpolated as the perspective has them**, every float a
  single, as on a GPU.

The work is spread over `ae3d.jobs`'s pool when it has been started: the
vertices in blocks, then the picture's rows in strips, each strip every
triangle in the order given, each strip a worker's alone. The picture is the
same bytes on one thread or on twelve. `frag_coord()` and `vertex_index()`
are handed to the native shaders rather than read from shaderlib's globals,
so the workers can run them at once.

What it takes, so far: a vertex shader's mesh attributes `position`, `uv`,
`normal` and `occlusion`; varyings of `float`, `vec2`, `vec3` and `vec4`;
captures of `float`, `int`, `bool`, `vec2` to `vec4`, `mat4` and `Texture`;
a pixel shader returning one `vec4`. Not yet: a picture sampled as the
canvas samples one (shaderlib's `texture()` filters between texels on the
CPU, where the canvas reads the one texel a place falls in), derivatives
(`dfdx` and kin are 0, as `cpu_run` has them), instanced draws, and a helper
that reads `frag_coord()` (it would read the global).

**Shown in a window.** The picture goes to the GPU as a picture of the
program's: `engine.texture_new` once, `engine.texture_update` each frame it
changes (on Vulkan the bytes are copied then and reach the texture at the
start of the next frame, before the canvases are drawn), drawn over the
whole of the GPU canvas by a pair that reads it as it is.
`examples/canvas.ae` does this: C switches its globe between the GPU and
the CPU.

**How fast.** The globe of `examples/canvas.ae`, 2,304 triangles into a 480 x
480 canvas, on an Apple M6: 2.9 ms a frame on one thread, 0.71 ms on its
twelve (the mean of 200).

## Checked by

`tests/test_cpucanvas` checks sampling, colour interpolation and strip
scheduling without a graphics device. On graphics workers,
`tests/test_cpucanvas_drawn` draws seven scenes on the CPU and on the GPU's
canvas, OpenGL and Vulkan, and compares every pixel: the globe (culled), a
floor of checks from under the eye to the far distance (the varyings'
perspective, and triangles clipped where they pass the eye), one quad from
behind the eye to past the far plane (cut by both), cards in order at one
depth, a card facing away culled and not, a grid of half see-through
triangles over a card (each pixel laid on once), and stripes discarded. On
an Apple M6 no pixel of any scene is more than one step of 255 from the
GPU's, on either renderer; the test allows a few dozen at the edges for
another GPU's rounding of where a corner is. Each of these breaks of the
rasteriser fails it: the top-left rule taken out, varyings interpolated
straight across the screen, no clipping behind the eye, the front face the
wrong way, the depth test less than, `over`'s alpha blended, `discard`
ignored. It also holds the picture drawn on one thread to the picture drawn
on all of them, byte for byte, and a CPU picture shown through the canvas,
then given the next picture's bytes by `engine.texture_update`, to be every
byte the CPU's on both renderers.

`tests/test_canvas` holds a canvas to what is said here, on OpenGL and on
Vulkan, every pixel worked out by the test: a 4 x 4 picture read on a card
whose uv runs 0 to 2 is every texel its bytes exactly, nearest, repeating
and top row first; and draws with and without `over` laid on each other in
the order queued, a see-through card behind one drawn before it unseen.

`examples/canvas.ae` draws a turning globe, lit by the sun in bands of
latitude, into a 480 x 480 canvas in the middle of the frame: the same on
Vulkan and OpenGL to 1/255 at every pixel of 576,000, with nothing from
the Vulkan validation layer.

The canvas has also been used at a larger scale: a terrain grid of
128 x 128 cells raised by its vertex shader, a pair whose vertex shader has
no input (corners in clip space), a textured globe, and up to a hundred
draws a frame of one pair with its inputs set between them, some blended
with `over`, agreeing between Vulkan and OpenGL to within 2/255.

## A frame from a host: `ae3d.batch`

A host that is not Aether, a sae page running three.js, describes its frame
in one buffer a frame (`ae3d.batch`, its layout, version 13, in the module's
header): the eye's view and lens, its tone mapping (none, three.js's
NeutralToneMapping or its ACESFilmicToneMapping) and fog (its Fog or
FogExp2), the lights
(ambient, a hemisphere, up to four directional, two spot and three point
lights, two of them casting shadows or projecting maps), the textures that are new since
(image files, decoded by `ae3d.picture` in the batch's own process, or
RGBA pixels as they are, three.js's DataTexture and a CanvasTexture's
pixels; read flipped or held at their edges as three.js's flipY and
wrapping ask), each
draw's world matrix, material, map, alpha map and alpha test, normal,
roughness, metalness, occlusion and emissive maps, and shadow
flags, and the meshes that are
new or changed since, a mesh with its vertices' colours if it has them, or
drawn as lines. A draw can be instanced (three.js's InstancedMesh): it names
an instance set, a matrix and a colour an instance that the batch keeps till
it is freed and that the host sends again only when it changes, and draws
its mesh once an instance with one GL call
(`gl.renderer_canvas_draw_instances`), in the shadow maps too. The set's
matrices and colours go from the host's buffer to the GPU in one copy each,
with no work an instance.
`batch_submit` checks the buffer whole and refuses one that is malformed or
over the host's limits with its reason, changing nothing; it then queues a
canvas draw for each of the buffer's draws with ae3d's own pair for its
material (`ae3d.batchmaterials`: three.js's MeshNormalMaterial, its
MeshStandardMaterial lit by three.js's physical model with its DFG table,
its MeshLambertMaterial, its MeshPhongMaterial (material 6), and its
MeshBasicMaterial and LineBasicMaterial; the lit and basic ones with a
colour map and an alpha map at an alpha test; and one ShaderMaterial copied
by hand, the sky dome of three.js's webgl_lights_hemisphere example,
material 5), after each shadow map's pass into a data canvas of its own
(`gl.renderer_canvas_new_data`, sampled by the lit pair as three.js samples
a PCFShadowMap). A point light's shadow is its cube's six faces, each drawn
by a 90 degree camera into its square of one data canvas, three across and
two down, a pixel outside its face dropped; the lit pair reads it as
three.js reads its cube shadow map (five compares on a Vogel disk about the
direction, each between four texels of a face), but at a face's edge it
reads that face's last texels where a GPU's seamless filtering would read
the next face's. An alpha test drops a pixel from the shadow maps too, as
three.js's depth and distance materials drop it.

An environment (three.js's `PMREMGenerator.fromScene`, a page's
`scene.environment`) is a scene of its own in the batch: its lights and
draws, its cube's size, blur, near, far, position and clear colour. It is
made when it is taken, as three.js makes it: the scene drawn into a cube's
six faces in one float canvas (`gl.renderer_canvas_new_float`: 32-bit
floats, its levels made from its first, drawn only when
`gl.renderer_canvas_render` asks, never with the frame's canvases), linear
and unclamped; blurred by three.js's spherical Gaussian and mipmapped;
then filtered level by level into its PMREM, three.js's GGX sampling for
the sharp levels and its integration for the last three (quoted passes of
`ae3d.batchmaterials` over a quad, each into its rectangle of the canvas:
`gl.renderer_canvas_draw_viewport`). Only the PMREM is kept. The standard,
Lambert and Phong materials take the scene's environment as three.js's
lights_fragment_maps does: its irradiance from the last level, the
standard's radiance along its bent reflection at roughnessToMip, both
through the scene's environmentIntensity and environmentRotation. A cube
is kept in a 2D texture, six faces three across and two down, and read as
OpenGL reads a cube texture, seamlessly across its edges (at a corner it
reads one face's texel where OpenGL averages three). `batch_draw` draws the
canvases and `batch_pixels` reads the batch's back, rows top first, for a
host that composites the picture itself. OpenGL only so far.

Version 7 takes a glTF's standard material whole: a draw's normal map (in
tangent space, its frame made from the screen derivatives as three.js's
getTangentFrame makes it for a mesh without tangents), roughness and
metalness maps (green and blue), occlusion map (red, raised for the
bounces on the standard) and emissive map, each with its own uv matrix,
and the standard's roughness gains the geometry's, as three.js's has it.
A texture can be an Ultra HDR image (three.js's UltraHDRLoader's file: the
JPEG and its gain map, with the loader's metadata), decoded here into its
light as that loader decodes it and kept in floats; an environment can be
made of an equirectangular texture, a PMREM as
PMREMGenerator.fromEquirectangular makes it, or a plain mipmapped cube as
WebGLCubeRenderTarget.fromEquirectangularTexture makes one; and a
background (three.js's scene.background, a texture) is drawn first from
one, the PMREM at roughnessToMip of the blurriness or the cube at the
level a GPU would pick, through its intensity and rotation, tone mapped
unless its colours are sRGB.

Version 8 draws three.js's Points and blending. A mesh can be points
(each vertex a point, drawn as a square of its size in pixels, or with
sizeAttenuation its size times the scale over its distance, as
PointsMaterial draws one: the pixels whose centres it covers, a point whose
centre is outside the clip volume not drawn) and bare (no normals or uv
sent: a line's or a point's), which makes a geometry's drawRange cheap to
send each frame as the part drawn. A draw can be blended over what is
there by its alpha (three.js's NormalBlending on a transparent material) or
added to it (its AdditiveBlending, the basic material's). A canvas of bytes
clamps what a pixel shader writes, so a batch with a draw that adds is
drawn first on a float canvas of its size (`gl.renderer_canvas_new_float`),
where an adding draw writes its colour times its alpha over 2^-20 and
2^-20 as its alpha, blended over by that alpha (`gl`'s one blend mode): what
is there kept but for 2^-20 of it, the colour added; that canvas is then
copied onto the batch's, clamped to 0 to 1 there, which is what WebGL's
byte canvas does after each draw for colours that only add.

Version 9 takes three.js's cube textures and a material's own environment.
A texture can be a cube texture (a CubeTexture, as CubeTextureLoader makes
one: six image files, its faces, each read as OpenGL reads a cube's face,
flipY false), kept three faces across and two down in one texture; an
environment can be made of one, a PMREM as PMREMGenerator.fromCubemap
makes it (each texel the texture read along its direction with x turned
round, three.js's flipEnvMap -1 for a CubeTexture, between texels at its
first level, seamlessly), or a plain mipmapped cube; and a draw of the
standard material can name an environment of its own (three.js's
material.envMap, which WebGLCubeUVMaps makes a PMREM), with its
envMapIntensity and envMapRotation, taken in the scene's environment's
place.

Version 11 takes a Lambert's or Phong's own envMap, which three.js reads as
it is, not as a PMREM: a draw of the Lambert or Phong material names a
plain cube of a cube texture as its environment, with its mapping
(three.js's CubeReflectionMapping or CubeRefractionMapping), combine
(MultiplyOperation, MixOperation or AddOperation), reflectivity and
refractionRatio, and its envMapRotation less the turn round of x a
CubeTexture is given (the plain cube has it). As three.js's
envmap_fragment does, the view's direction to the pixel is reflected about
its normal or refracted through it, read from the cube at the level the
pixel's footprint asks, and combined with the material's outgoing light
(the cube's colour times it, mixed in at the reflectivity, or added at
it). The draw is not lit by it, nor by the scene's environment.

Version 12 takes a displacement map on the standard, Lambert and Phong
materials: a texture, its uv matrix (three.js's displacementMapTransform),
its scale and bias (displacementScale, displacementBias). As three.js's
displacementmap_vertex does, each vertex is moved along its unit normal by
the map's red, read at its first level, times the scale plus the bias, in
the object's space, and its normal is left as it is; the draw's shadow is
cast from where it is moved to. A pair's textures take their units in the
order each of its shaders reads them, from 0, so the lit and depth pixel
shaders name the displacement map first (`batch_unit_zero`): it is the
pair's first texture in both. Version 12 also lights by three point lights
(two before), and draws with an orthographic projection (its last row
(0, 0, 0, 1)) as three.js does for an OrthographicCamera: the view
direction the eye's own, (0, 0, 1), everywhere (its isOrthographic).
A texture's flags carry its anisotropy too (bits 16 to 20, three.js's
texture.anisotropy, at most 16): a mipmapped 2D texture is filtered across
that many texels at a slant, capped at the context's most.

Version 13 takes three.js's MeshPhysicalMaterial (material 7) with its
clearcoat, sheen and specular layers: draws grow to 166 words, the last 56
the physical material's (all 0 for any other). Its maps (the clearcoat's,
its roughness's and its normal map, the sheen's colour and roughness maps,
the specular's intensity and colour maps) are each read from one of four
slots a draw names, a texture and its uv matrix each, the maps of one
texture and one matrix (a glTF's) sharing one; it draws with a pixel shader
of its own (`batchmaterials.physical_pixel`, beside the lit vertex shader),
whose sixteen samplers are the standard's but for a spot light's projected
map, which does not reach a physical draw, and the four slots. As three.js's
meshphysical.glsl.js does: the specular colour from the index of refraction,
specularColor and specularIntensity, and F90 the intensity mixed to 1 by
the metalness; the clearcoat's GGX on each light and its EnvironmentBRDF on
the ambient, hemisphere and environment's radiance along its own normal (its
normal map in a frame of its own uv) at its own roughness, over the rest
times one less its Fresnel; the sheen's Charlie BRDF on each light and its
IBLSheenBRDF on the irradiance, the light below it scaled by their energy
compensation. The base under a clearcoat keeps its F0 against air, as
three.js's does (three.js does not remap it), so a batched physical draw
matches three.js's image; ae3d's own lit shader (`ae3d.shaders.lit`)
remaps it to the coat's index, as Filament's f0ClearCoatToSurface does,
and a coated surface there reads a little darker (#1419, #1422). The
transmission (its words were in version 13 from the
start, so it took no new version): a batch with a transmissive draw first
draws three.js's transmission target, a float canvas of its size with its
whole mip chain, holding the background and the opaque draws in linear
light (and, for a double-sided transmissive draw, its back faces, drawn into
a second canvas that reads the first: ae3d's canvases have no multisampling,
so the one three.js resolves from cannot be read while it is drawn into);
the draw refracts the view's direction through its normal at 1 / ior,
projects the exit point at its thickness (times the world matrix's scale)
to the target, reads it with three.js's bicubic filter at a level its
roughness and ior ask, and mixes its diffuse to that by the transmission,
with Beer's law for an attenuation colour and distance. The target takes
the fourth slot's unit, so a transmissive draw's maps have three. Its
edges are one sample's where three.js's target has four. A texture can be a
cube of pixels (a CubeTexture of DataTextures, HDRCubeTextureLoader's:
six square faces of RGBA bytes or half floats, flipY false), and a cube
texture read without mipmaps (three.js's LinearFilter with
generateMipmaps false) has a plain cube of its first level alone.

A host cannot send shader text: a batch names one of ae3d's own pairs.
Material 5 is the one ShaderMaterial ae3d has a copy of, that example's
sky (its GLSL ported by hand to `batchmaterials.sky_vertex` and
`sky_pixel`): three.js's AeRenderer sends it for a ShaderMaterial the page
marks `userData.aeShader = 'sky'` that has the sky's four uniforms, which
ride in the draw's colour (top), roughness (offset), metalness (exponent)
and emissive (bottom) words. It is written as the GLSL writes it, with no
tone mapping, colour-space or fog step. A general answer for a host's
shaders (a quote shader the host names, say) can replace the mark later.

```aether
b = batch.batch_new(renderer, 640, 480)          // a GLRenderer that is up, no window needed
batch.batch_set_limits(b, 256, 1000000, 4096)    // meshes, vertices, draws
batch.batch_set_instance_limit(b, 262144)        // live instances over every set
why = batch.batch_submit(b, data, bytes)         // "" or why it was refused
batch.batch_draw(b)
pixels = batch.batch_pixels(b)
```

`tests/test_batch` holds it to a cube's pose worked out by hand: its
normals, then the cube coloured a colour a face under an ambient and a
directional light, from three angles of the eye, each face's centre what
three.js's physical model makes of it (worked out on the CPU from the same
table) to 3/255; the standard material's indirect light alone (under an
ambient and a hemisphere light: three.js's indirect diffuse and its
indirect specular, getIndirectLightRadiance with no environment map) the
same way; and the sky from inside a cube, 25 pixels each the colour the
example's shader makes of the point it sees, unencoded. Instances: four
cubes of one set, each at its corner in its own colour times the
material's, their matrices sent again alone, their colours alone, two of
the four drawn; and the cube as one instance, its turn the instance's
matrix, drawing the same normals, lit faces and shadow as the cube posed
by its world. Environments: a room of one colour over 1, blurred, its
PMREM that colour at every texel of every level and the cube's standard
material lit by it alone as three.js's model says; a room of six coloured
walls, its PMREM's sharp level the walls and its last level three.js's
integration worked out on the CPU, and a white Lambert cube's faces each
its normal's irradiance, turned by an environmentRotation and seen with
the eye gone round. Version 7: the quad with each map, held to the quad
without it or to what the map says (a normal map turning the normal along
the tangent, the bitangent, the bitangent flipped by the normal scale;
roughness and metalness maps as their factors; an occlusion map halving a
Lambert's ambient light; an emissive map's colour), ACES Filmic worked out
on the CPU, an Ultra HDR image's light three.js's at every texel of a cube
of it (and its PMREM in half floats), an equirectangular image's faces
where three.js's equirectUv puts them, and backgrounds of a cube and a
PMREM. It draws three.js's README cube from the batches its
`AeRenderer` made on sae's engine, held by three.js's own maths to within
1/255.
