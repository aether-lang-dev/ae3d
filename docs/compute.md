# Kernels: work for the GPU, or natively, from one quote

A kernel is a quote run once for each index of a range: it works out that
index's worth and writes it into buffers. It is written once, in Aether, and
runs three ways: on the GPU (Vulkan compute), natively on the CPU (the quote
written out as an ordinary Aether function), and by `gpu.cpu_run` over its
tree. Native code and `cpu_run` give the same numbers to the bit; the GPU is
within a few units in the last place of a single (see
[How close the three are](#how-close-the-three-are)).

```aether,fragment
import ae3d.gpu (GpuShader, kernel)
import ae3d.shaderlib (Floats, floats_at_i, floats_set, tanh)

// a = tanh(b + W x), an index for each output of each sample
forward(x: Floats, w: Floats, b: Floats, a: Floats, ins: int, outs: int) -> *GpuShader {
    return kernel("forward") quote | i: int | {
        s = i / outs
        j = i - s * outs
        acc = floats_at_i(b, j)
        k = 0
        while k < 8192 {
            if k >= ins { break }
            acc = acc + floats_at_i(w, j * ins + k) * floats_at_i(x, s * ins + k)
            k = k + 1
        }
        floats_set(a, i, tanh(acc))
    }
}
```

## What a kernel is

- **One int parameter, the index.** The quote takes the index it is run
  for and returns nothing: what it works out goes into its buffers. A
  `return` with no value ends that index early; a `return` with one is
  refused.
- **Buffers.** The `Floats` (32-bit floats) and `Ints` (32-bit ints) it
  captures are its buffers: `floats_at_i(b, k)` and `ints_at_i(b, k)` read
  them, `floats_set(b, k, v)` and `ints_set(b, k, v)` write them. A buffer
  the kernel never writes is bound read only on the GPU.
- **Params.** Every other value it captures (ints, floats, vectors) is a
  param, read as its variable is when the kernel is dispatched or run. Ints
  of a kernel are 32 bits, as GLSL's.
- **Each index is its own.** A thread runs one index and sees no other
  thread's work: there is no shared memory, no atomics and no order among
  the indices of one dispatch. A sum across many values is a loop inside
  one index (as `forward` above sums its inputs), or a second kernel
  dispatched after the first.
- **Loops are bounded by a constant**, as a GPU's must be, with a `break` at
  the real end (`while k < 8192 { if k >= ins { break } ... }`).
- **Its library is `ae3d.shaderlib`**, as a pixel shader's is: `exp`,
  `tanh`, `log`, `pow`, `sqrt`, `sin`, `cos`, `min`, `max`, `clamp`,
  `floor`, `int_of`, `float_of` and the rest. A kernel reads buffers, not
  textures: a texture in one is refused.

## On the GPU

A generator beside the program makes the kernel's SPIR-V at its build, as
for a screen pass ([screen-pass.md](screen-pass.md)). It needs only the
kernel's tree, so it builds the kernel with placeholder buffers:

```aether,fragment
g = quotegen.begin("layers_spirv.ae", "the network's kernels")
quotegen.add_kernel(g, "forward", layers.forward(f, f, f, f, 1, 1))
quotegen.finish(g)
```

`ae3d.vkcompute` runs it:

```aether,fragment
if !vkcompute.open() { println(vkcompute.last_error()) }   // no Vulkan: run it natively
x = vkcompute.buffer(784 * 64)         // Floats the host and the device both see
w = vkcompute.buffer(784 * 128)
...
s = layers.forward(x, w, b, a, 784, 128)
vkcompute.run_begin()
vkcompute.dispatch(s, layers_spirv.forward(), 0, 64 * 128)
vkcompute.dispatch(...)                // the next, after this one: a barrier between
vkcompute.run_wait()                   // one wait, at the end
// a's values are the kernel's now
```

| Call | What it does |
|---|---|
| `open() -> bool` | With ae3d's window open, uses its device; with none (a test, a 2D program), makes a device of its own. False, and `last_error()` says why, when there is no Vulkan device. |
| `opened() -> bool` | Whether `open` has been called and the device is there. |
| `close()` | Waits for the device, frees every buffer and pipeline made here, and closes the device if `open` made it. |
| `buffer(n) -> Floats` | `n` floats in memory the host and the device both see: the program fills and reads it through the `Floats`, and a dispatch finds the device's buffer by its data. Opens the device if it is not open. Empty (`data` null) if it could not be made. |
| `ints(n) -> Ints` | The same, for ints. |
| `buffer_free(f)`, `ints_free(b)` | The buffer gone; its `Floats` or `Ints` must not be read again. |
| `run_begin() -> bool` | Starts recording a run. One run at a time. |
| `dispatch(s, spirv, from, to) -> bool` | The kernel `s` for indices `from` to `to - 1`, after the dispatches before it in the run. Its params are copied as they are now. Refused, with `last_error()` naming the kernel, when its SPIR-V was made from another tree (run the generator again), or when a buffer it captures is not one of `buffer`'s or `ints`'s. |
| `run_wait()` | Gives the run to the device's queue and waits for it once. What the kernels wrote is in the buffers when it returns. |
| `last_error() -> string` | Why the last call failed. |
| `record_begin(commands, slot) -> bool`, `record_end()` | Dispatches recorded into a frame's command buffer (`commands`, on frame slot `slot`) instead of a run of their own: the frame gives them to the queue with its draws and waits for none of them. Outside any render pass; the first waits for what earlier frames read as vertices, and `record_end` makes what they wrote the vertex stage's and the host's. A module records them from a frame's begin hook (`vkframe.add_begin_hook`), as `ae3d.particles` does ([gpu-particles.md](gpu-particles.md)). |
| `device_buffer(f) -> ptr` | The VkBuffer behind one of `buffer()`'s, which is a vertex stream as well as storage: what a kernel writes may be drawn from as it is. |

How it runs:

- **Chained in order.** The dispatches of a run go to one queue in the
  order given, with a barrier between each, so a kernel reads what the one
  before it wrote: a layer forward, the next layer forward, the loss, the
  error back, the update, in one run and one wait.
- **Up to 1024 dispatches a run** (or a frame's recording). The 1025th is
  refused; begin another run after `run_wait`. Their params go in one
  arena of 256 KB, a run's or a frame slot's, each at the device's uniform
  alignment.
- **A pipeline a kernel**, made the first time it is dispatched and kept
  until `close`.
- **The compute shader** has 64 threads a workgroup (`gpu.KERNEL_GROUP`), a
  thread an index. The range is a push constant of two ints, the params a
  block at binding 0, the buffers std430 at bindings 1 on.
- **One device a process.** `vkcompute` keeps its device, buffers and run
  for the whole process: one run is recorded at a time, on one thread.
- **`run_wait` blocks its thread** until the device is done. A program with
  a window keeps its kernels off the thread that draws it: in a worker
  thread, or in a process of its own that the window talks to (`std.ipc`
  frames over `os.run_stdio`'s pipes, say), so its frames never wait on a
  run.
- **Vulkan only.** OpenGL 4.1 has no compute; on a machine with no Vulkan,
  `open` fails and the program runs its kernels natively.

## Natively

`quotegen.native_add` writes a kernel out as Aether, as it does a pixel
shader ([screen-pass.md](screen-pass.md#on-the-cpu-the-same-shader-native)):

```aether,fragment
g = quotegen.native_begin("layers_native.ae", "the network's kernels")
quotegen.native_add(g, "forward", layers.forward(f, f, f, f, 1, 1))
os.exit(quotegen.native_finish(g))
```

The program then calls it in one of two ways:

- `layers_native.forward_run(s, from, to)` runs the kernel `s` for every
  index of the range, reading its buffers and params from `s` itself, as a
  dispatch does. This is the usual one.
- `layers_native.forward(...)` runs one index: the quote's captures first,
  in the order the tree first reads them (the module's signature says), then
  the index.

`layers_native.forward_hash()` is the hash of the tree it was written from,
to compare with `gpu.shader_hash(s)` and know the module is the kernel's as
it is now.

The native code works in singles, as the GPU and `cpu_run` do: each scalar
float is rounded to a single as it is made. Without that, a value that
takes the last bit of a single a long way (a hash of `sin`, as noise
shaders use) is far from what the GPU gives.

## By cpu_run

`gpu.cpu_new(s)`, then `gpu.cpu_run(cx, gpu.v1(i * 1.0))` for each index,
runs a kernel's tree with nothing generated. It is the reference the native
code is held to, and slow: see the next section.

## How close the three are

`tests/test_kernel.ae` runs a dense layer's forward and its update,
chained, with no activation, ReLU, sigmoid and tanh, and a gather of
int-indexed samples, all three ways:

| Comparison | Worst difference |
|---|---|
| native against `cpu_run`, every kernel | 0: the same bits |
| `forward_run` against the native function an index at a time | 0 |
| GPU against native, forward | 9.5e-7 (no activation), 4.8e-7 (ReLU), 1.2e-7 (sigmoid), 3.0e-7 (tanh) |
| GPU against native, the update after the GPU's own forward | 3.3e-7 |
| GPU against native, the gather (an integer division in it) | 6.0e-8 |

The order of the arithmetic is the same on both. The GPU's differences are
what Vulkan allows it: a multiply and an add may be fused into one rounding,
and division, `exp` and `tanh` are within a few units in the last place.
`tests/test_quote_native.ae` holds a pixel shader's native code to
`cpu_run` within 3.0e-8 on every pixel of three cases.

How much faster native is: the pixel shader of `tests/test_quote_native.ae`
(fractal noise of 3, 5 and 7 octaves), a frame of 96 x 64 on an Apple M6,
took 0.37, 0.78 and 1.13 ms natively against 0.28 to 0.60 s by `cpu_run`:
520 to 810 times as fast.

## Checked by

- `tests/test_kernel.ae`: the table above; a kernel's SPIR-V and native
  module are its tree's as it is now; SPIR-V of another kernel is refused.
- `tests/test_quote_native.ae`: a pixel shader's native module against
  `cpu_run`, and its hash.
