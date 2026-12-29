// motion_resolve: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;

struct ae_Params {
    int samples;
    char ae_pad0[12];
};
static_assert(sizeof(ae_Params) == 16, "ae_Params: std140");
static_assert(__builtin_offsetof(ae_Params, samples) == 0, "ae_Params.samples: std140");

struct ae_motion_resolve_in {
    float4 ae_frag_coord [[position]];
};

struct ae_motion_resolve_frag_out {
    float4 FragColor [[color(0)]];
};

static bool ae3d_shaders_depth_camera_behind(float d, float surface, float tolerance) {
    if ((0.0) == 0.0) {
        return d < surface - tolerance;
    }
    return d > surface + tolerance;
}

fragment ae_motion_resolve_frag_out ae_motion_resolve_fragment(
    ae_motion_resolve_in ae_in [[stage_in]],
    constant ae_Params& ae_params [[buffer(0)]],
    texture2d_ms<float> depth [[texture(0)]],
    texture2d_ms<float> motion [[texture(1)]]) {
    ae_motion_resolve_frag_out ae_out;
    float4 ae_frag_coord = ae_in.ae_frag_coord;
    constant int& samples = ae_params.samples;
    float nearest = depth.read(uint2(int2(ae_frag_coord.xy)), uint(0)).x;
    float4 moved = motion.read(uint2(int2(ae_frag_coord.xy)), uint(0));
    int s = 1;
    while (s < samples) {
        float d = depth.read(uint2(int2(ae_frag_coord.xy)), uint(s)).x;
        if (ae3d_shaders_depth_camera_behind(nearest, d, 0.0)) {
            nearest = d;
            moved = motion.read(uint2(int2(ae_frag_coord.xy)), uint(s));
        }
        s = s + 1;
    }
    ae_out.FragColor = moved;
    return ae_out;
}
