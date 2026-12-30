// half_depth: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;

struct ae_half_depth_in {
    float4 ae_frag_coord [[position]];
};

struct ae_half_depth_frag_out {
    float ae_depth [[depth(any)]];
};

static bool ae3d_shaders_depth_camera_behind(float d, float surface, float tolerance) {
    if ((0.0) == 0.0) {
        return d < surface - tolerance;
    }
    return d > surface + tolerance;
}

fragment ae_half_depth_frag_out ae_half_depth_fragment(
    ae_half_depth_in ae_in [[stage_in]],
    texture2d<float> depth [[texture(0)]], sampler ae_smp_depth [[sampler(0)]]) {
    ae_half_depth_frag_out ae_out;
    float4 ae_frag_coord = ae_in.ae_frag_coord;
    float2 here = floor(ae_frag_coord.xy);
    float2 last = float2(float(depth.get_width()), float(depth.get_height())) - float2(1.0);
    float near = depth.read(uint2(int2(clamp(here * 2.0, float2(0.0), last))), 0).x;
    float far = near;
    for (int i = 1; i < 4; i += 1) {
        float d = depth.read(uint2(int2(clamp(here * 2.0 + float2(float((i & 1)), float((i >> 1))), float2(0.0), last))), 0).x;
        if (ae3d_shaders_depth_camera_behind(d, far, 0.0)) {
            far = d;
        }
        if (ae3d_shaders_depth_camera_behind(near, d, 0.0)) {
            near = d;
        }
    }
    if ((int(here.x) + int(here.y) & 1) == 0) {
        ae_out.ae_depth = near;
        return ae_out;
    }
    ae_out.ae_depth = far;
    return ae_out;
}
