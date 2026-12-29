// sky_fade: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;

struct ae_Params {
    float level_;
    float share;
    char ae_pad0[8];
};
static_assert(sizeof(ae_Params) == 16, "ae_Params: std140");
static_assert(__builtin_offsetof(ae_Params, level_) == 0, "ae_Params.level_: std140");
static_assert(__builtin_offsetof(ae_Params, share) == 4, "ae_Params.share: std140");

struct ae_sky_fade_in {
    float4 ae_frag_coord [[position]];
};

struct ae_sky_fade_frag_out {
    float4 FragColor [[color(0)]];
};

fragment ae_sky_fade_frag_out ae_sky_fade_fragment(
    ae_sky_fade_in ae_in [[stage_in]],
    constant ae_Params& ae_params [[buffer(0)]],
    texture2d<float> made [[texture(0)]], sampler ae_smp_made [[sampler(0)]]) {
    ae_sky_fade_frag_out ae_out;
    float4 ae_frag_coord = ae_in.ae_frag_coord;
    constant float& level_ = ae_params.level_;
    constant float& share = ae_params.share;
    float2 fc = ae_frag_coord.xy;
    ae_out.FragColor = float4(made.read(uint2(int2(float2(floor(fc.x), floor(fc.y)))), uint(int(level_))).rgb, share);
    return ae_out;
}
