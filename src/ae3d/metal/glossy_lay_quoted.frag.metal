// glossy_lay: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;

struct ae_glossy_lay_in {
    float2 uv [[user(locn0)]];
};

struct ae_glossy_lay_frag_out {
    float4 FragColor [[color(0)]];
};

static float3 ae3d_shaders_upscaletime_read_state(float kept) {
    float size = max(abs(kept), 0.00006);
    float base = exp2(floor(log2(size) + 0.0001));
    float bits = clamp(floor((size / base - 1.0) * 1024.0 + 0.5), 0.0, 1023.0);
    float rung = floor(bits / 32.0);
    float own = 0.0;
    if (kept < 0.0) {
        own = 1.0;
    }
    return float3(base * (1.0 + (rung + 0.5) / 32.0), bits - rung * 32.0, own);
}

fragment ae_glossy_lay_frag_out ae_glossy_lay_fragment(
    ae_glossy_lay_in ae_in [[stage_in]],
    texture2d<float> signal [[texture(0)]], sampler ae_smp_signal [[sampler(0)]],
    texture2d<float> weight [[texture(1)]], sampler ae_smp_weight [[sampler(1)]]) {
    ae_glossy_lay_frag_out ae_out;
    float2 uv = ae_in.uv;
    float2 here = floor(uv * float2(float(signal.get_width()), float(signal.get_height())));
    float4 light = signal.read(uint2(int2(here)), 0);
    if (ae3d_shaders_upscaletime_read_state(light.w).y < 0.5) {
        ae_out.FragColor = float4(float3(0.0, 0.0, 0.0), 0.0);
        return ae_out;
    }
    float3 root = weight.read(uint2(int2(here)), 0).rgb;
    ae_out.FragColor = float4(light.rgb * root * root, 0.0);
    return ae_out;
}
