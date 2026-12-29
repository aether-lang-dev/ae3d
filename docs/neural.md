# Small networks in shaders

`ae3d.neural` (#2001) is a few dense layers with their weights as an asset,
worked out on the CPU and in any shader, on any card. It is one form for what
such networks are used for in a frame:

- **a material**: a layered surface's answer to one light, from a few cosines;
- **a texture set**: all the maps of a surface from a few latents at a texel;
- **a filter**: a pixel from its neighbours.

What is not here: the training. A network comes with its weights.

```aether
n, why = neural.read("paint.aann")
if n == null { println(why); return }
nets = neural.vec4s(n)                    // its weights, as a shader reads them
```

```aether
gpu.fragment("paint") quote | uv: vec2 | {
    x = vec4(vec3(ndotv, ndotl, vdoth), ndoth)
    y = through8(nets, 0, 1, 2, 1, 0.0, eight(x, splat4(0.0)))
    ...                                   // y.a holds what comes out
}
```

## Its shape

`inputs` numbers go through 1 to 8 hidden layers of `width`, 8, 16 or 32, each
a matrix, a bias and a rectifier, then through a last matrix and bias to
`outputs`. Neither the inputs nor the outputs are more than the width: 32 takes
the 27 numbers of 3 by 3 colours in, and gives eight maps of four channels.

The rectifier is `max(v, slope * v)`: a plain one at a slope of 0, a leaky one
up to 1. Nothing is done to what goes in or comes out. A logarithm for a
highlight's range, or a clamp for an albedo, is worked out around the call.

`neural.new(inputs, width, hidden, outputs, slope)` gives a network of zeros,
filled by `set_weight(n, layer, output, input, v)` and `set_bias(n, layer,
output, v)`; `neural.refusal` says why a shape is none.

## In a shader

`through8`, `through16` and `through32` take

```
through16(nets, at, ins, hidden, outs, slope, x)
```

where `at` is the vec4 the network begins at, `ins` and `outs` are its inputs
and outputs in fours, rounded up, and `x` is made by `eight`, `sixteen` or
`thirty_two` from that many vec4s, zeros where there is no input. Written as
literals, the shape is known when the shader is compiled. Captured ints work as
well, for a shader that takes networks of several shapes.

It is plain arithmetic: no extension and no vendor's library, on Vulkan and in
Metal's language alike. `neural.is_shaped` says whether an asset has the shape
a shader was written for: ask before handing it over.

**Several networks** go into one buffer: `neural.pack_into(n, into, at)` puts
one at a vec4, `neural.fours(n)` says how many it takes, and each call says
where its own begins. One shader's calls all read the one buffer.

A pass of its own (`ae3d.vkpass`) puts the buffer where its shader reads it. To
write such a shader's text yourself, call `gpu.place_lists` first.

What a network costs can be counted before it is drawn: a layer of 16 from 16
is 16 matrix by vector products, one of 32 is 64, and a network of 4 to 16 to
16 to 3 reads 105 vec4s, 1,680 bytes.

## The same numbers

A shader's sums are not the CPU's to the bit: Vulkan lets a card round either
way, add in any order, fuse a product with its sum, and take a number too small
to be normal as 0. How far that can go follows from the weights:

```aether
ok = neural.within(n, input, output, bounds)       // float[] each
```

gives what the network gives, worked in doubles, and for each output how far a
card's can be from it. For a neuron of `n` products and a bias, with `u` =
2^-23 and `g(m) = m u / (1 - m u)`, each term goes through `n + 1` operations
at the most, so it is off by at most

```
sum |w| e + g(n + 1) (sum |w| (|x| + e) + |b|)
```

where `e` is how far off its inputs are; the rectifier adds its own product's
error, and the layers carry it on. It is a bound for those inputs and that
network, and not a tolerance to tune. Inputs a shader works out itself are off
too: `within` takes by how much. `false` means a number could pass the largest
float, so there is no bound.

`neural.evaluate` is the same without the bounds.

## The file

`neural.write(n, path)` and `neural.read(path)`; `encode` and `decode` for the
bytes alone. Little-endian:

| At | What |
| --- | --- |
| 0 | `AANN`, then the version, 1 |
| 8 | inputs, width, hidden layers, outputs, 32 bits each |
| 24 | the slope, a 32-bit float |
| 28 | how many numbers follow |
| 32 | each layer in turn, 32-bit floats: a row of its inputs' weights for each output, then a bias for each output |

That is the order trainers keep a dense layer in, so writing one out is a loop
over its layers. A file is refused, and why is said, when its shape is none,
its length is not its shape's, or a weight is no number.

## Tests

`tests/test_neural.ae` holds all of it without a card: a network and a bound
worked by hand, the file, and three shaders (a material of width 8, three maps
of 16, a filter of 32) run on the CPU within their bounds.
`tests/test_neural_drawn.ae` draws the same three with Vulkan and holds the
card to the same bounds.
