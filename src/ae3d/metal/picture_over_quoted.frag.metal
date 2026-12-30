// picture_over: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;

struct ae_Params {
    float turned;
    float opacity;
    char ae_pad0[8];
};
static_assert(sizeof(ae_Params) == 16, "ae_Params: std140");
static_assert(__builtin_offsetof(ae_Params, turned) == 0, "ae_Params.turned: std140");
static_assert(__builtin_offsetof(ae_Params, opacity) == 4, "ae_Params.opacity: std140");

struct ae_picture_over_in {
    float2 uv [[user(locn0)]];
};

struct ae_picture_over_frag_out {
    float4 FragColor [[color(0)]];
};

fragment ae_picture_over_frag_out ae_picture_over_fragment(
    ae_picture_over_in ae_in [[stage_in]],
    constant ae_Params& ae_params [[buffer(0)]],
    texture2d<float> picture [[texture(0)]], sampler ae_smp_picture [[sampler(0)]]) {
    ae_picture_over_frag_out ae_out;
    float2 uv = ae_in.uv;
    constant float& turned = ae_params.turned;
    constant float& opacity = ae_params.opacity;
    ae_out.FragColor = picture.sample(ae_smp_picture, float2(uv.x, uv.y + turned * (1.0 - 2.0 * uv.y))) * opacity;
    return ae_out;
}
