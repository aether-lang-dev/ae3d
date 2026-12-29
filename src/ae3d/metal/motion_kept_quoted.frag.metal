// motion_kept: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;

struct ae_motion_kept_in {
    float2 uv [[user(locn0)]];
};

struct ae_motion_kept_frag_out {
    float4 FragColor [[color(0)]];
};

fragment ae_motion_kept_frag_out ae_motion_kept_fragment(
    ae_motion_kept_in ae_in [[stage_in]],
    texture2d<float> velocity [[texture(0)]], sampler ae_smp_velocity [[sampler(0)]]) {
    ae_motion_kept_frag_out ae_out;
    float2 uv = ae_in.uv;
    float4 moved = velocity.read(uint2(int2(floor(uv * float2(float(velocity.get_width()), float(velocity.get_height()))))), 0);
    ae_out.FragColor = float4(float3(moved.x, moved.y, 0.0), 1.0);
    return ae_out;
}
