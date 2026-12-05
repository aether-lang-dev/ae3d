# Kernels: work for the GPU, or natively, from one quote

A kernel is a quote run once for each index of a range: it works out that
index's worth and writes it into buffers. It is written once, in Aether, and
runs on the GPU (Vulkan compute), natively on the CPU, or by `gpu.cpu_run`
over its tree, the same numbers each way.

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

Its buffers are `Floats`; its other captures (ints and floats) are its
params, read when it is dispatched. A loop is bounded by a constant, as a
GPU's must be, with a `break` at the real end.

## On the GPU

A generator beside the program makes the kernel's SPIR-V at its build, as
for a screen pass, and its native code with it:

```aether,fragment
g = quotegen.begin("layers_spirv.ae", "the network's kernels")
quotegen.add_kernel(g, "forward", layers.forward(f, f, f, f, 1, 1))
quotegen.finish(g)
```

`ae3d.vkcompute` runs it. A buffer from `vkcompute.buffer(n)` is memory the
host and the device both see: the program fills it and reads it through its
`Floats`, and a dispatch finds the device's buffer by it.

```aether,fragment
vkcompute.open()                       // a device of its own when there is no window
x = vkcompute.buffer(784 * 64)
...
s = layers.forward(x, w, b, a, 784, 128)
vkcompute.run_begin()
vkcompute.dispatch(s, layers_spirv.forward(), 0, 64 * 128)
vkcompute.dispatch(...)                // the next, after this one: a barrier between
vkcompute.run_wait()                   // one wait, at the end
```

The compute shader has 64 threads a workgroup, a thread an index; the range
is a push constant, the params a block at binding 0, the buffers std430 at
1 on, read only unless the kernel writes them. Vulkan only: OpenGL 4.1 has
no compute.

## Natively

`quotegen.native_add` writes a kernel as Aether, as it does a pixel shader
(see screen-pass.md): the program calls it for each index, its captures
first in the order the tree has them, then the index; or, simpler,
`layers_native.forward_run(s, from, to)`, which reads the captures from the
kernel `s` itself, as a dispatch does. It works in singles,
as the GPU does.

## Checked by

`tests/test_kernel.ae`: a dense layer forward and its update, chained,
three ways.
