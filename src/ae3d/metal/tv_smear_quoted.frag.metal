// tv_smear: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;

struct ae_Params {
    float4 rect;
    float white;
    char ae_pad0[12];
};
static_assert(sizeof(ae_Params) == 32, "ae_Params: std140");
static_assert(__builtin_offsetof(ae_Params, rect) == 0, "ae_Params.rect: std140");
static_assert(__builtin_offsetof(ae_Params, white) == 16, "ae_Params.white: std140");

struct ae_tv_smear_in {
    float2 uv [[user(locn0)]];
};

struct ae_tv_smear_frag_out {
    float4 FragColor [[color(0)]];
};

fragment ae_tv_smear_frag_out ae_tv_smear_fragment(
    ae_tv_smear_in ae_in [[stage_in]],
    constant ae_Params& ae_params [[buffer(0)]],
    texture2d<float> light [[texture(0)]], sampler ae_smp_light [[sampler(0)]]) {
    ae_tv_smear_frag_out ae_out;
    float2 uv = ae_in.uv;
    constant float4& rect = ae_params.rect;
    constant float& white = ae_params.white;
    float3 sum = float3(0.0, 0.0, 0.0);
    int k = 0;
    while (k < 270) {
        float v = (float(k) + 0.5) / 270.0;
        float3 c = light.sample(ae_smp_light, float2(rect.x + rect.z * uv.x, rect.y + rect.w * v)).rgb;
        sum = sum + max(c * white - float3(1.0), float3(0.0));
        k = k + 1;
    }
    ae_out.FragColor = float4(min(sum / 270.0, float3(1000.0)), 1.0);
    return ae_out;
}
