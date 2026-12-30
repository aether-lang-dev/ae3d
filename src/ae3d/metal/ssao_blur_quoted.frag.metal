// ssao_blur: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;

struct ae_Params {
    float2 screen_size;
    char ae_pad0[8];
};
static_assert(sizeof(ae_Params) == 16, "ae_Params: std140");
static_assert(__builtin_offsetof(ae_Params, screen_size) == 0, "ae_Params.screen_size: std140");

struct ae_ssao_blur_in {
    float4 ae_frag_coord [[position]];
};

struct ae_ssao_blur_frag_out {
    float4 FragColor [[color(0)]];
};

fragment ae_ssao_blur_frag_out ae_ssao_blur_fragment(
    ae_ssao_blur_in ae_in [[stage_in]],
    constant ae_Params& ae_params [[buffer(0)]],
    texture2d<float> raw [[texture(0)]], sampler ae_smp_raw [[sampler(0)]]) {
    ae_ssao_blur_frag_out ae_out;
    float4 ae_frag_coord = ae_in.ae_frag_coord;
    constant float2& screen_size = ae_params.screen_size;
    float2 fc = ae_frag_coord.xy;
    float4 here = raw.read(uint2(int2(fc)), 0);
    float near = here.y * 0.05;
    float4 sum = float4(0.0);
    float count = 0.0;
    float y = 0.0 - 1.0;
    while (y < 1.5) {
        float x = 0.0 - 1.0;
        while (x < 1.5) {
            float2 at = float2(fc.x + x, fc.y + y);
            if (at.x >= 0.0 && at.y >= 0.0 && at.x < screen_size.x && at.y < screen_size.y) {
                float4 t = raw.read(uint2(int2(at)), 0);
                if (abs(t.y - here.y) <= near) {
                    sum = sum + t;
                    count = count + 1.0;
                }
            }
            x = x + 1.0;
        }
        y = y + 1.0;
    }
    ae_out.FragColor = float4(float3(sum.x / count, here.y, sum.z / count), sum.w / count);
    return ae_out;
}
