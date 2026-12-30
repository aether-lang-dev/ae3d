// tv_shown: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;

struct ae_Params {
    float4 rect;
    float sides;
    char ae_pad0[12];
    float4 tube;
    float4 size;
};
static_assert(sizeof(ae_Params) == 64, "ae_Params: std140");
static_assert(__builtin_offsetof(ae_Params, rect) == 0, "ae_Params.rect: std140");
static_assert(__builtin_offsetof(ae_Params, sides) == 16, "ae_Params.sides: std140");
static_assert(__builtin_offsetof(ae_Params, tube) == 32, "ae_Params.tube: std140");
static_assert(__builtin_offsetof(ae_Params, size) == 48, "ae_Params.size: std140");

struct ae_tv_shown_in {
    float2 uv [[user(locn0)]];
};

struct ae_tv_shown_frag_out {
    float4 FragColor [[color(0)]];
};

fragment ae_tv_shown_frag_out ae_tv_shown_fragment(
    ae_tv_shown_in ae_in [[stage_in]],
    constant ae_Params& ae_params [[buffer(0)]],
    texture2d<float> frame [[texture(0)]], sampler ae_smp_frame [[sampler(0)]],
    texture2d<float> even [[texture(1)]], sampler ae_smp_even [[sampler(1)]],
    texture2d<float> odd [[texture(2)]], sampler ae_smp_odd [[sampler(2)]]) {
    ae_tv_shown_frag_out ae_out;
    float2 uv = ae_in.uv;
    constant float4& rect = ae_params.rect;
    constant float& sides = ae_params.sides;
    constant float4& tube = ae_params.tube;
    constant float4& size = ae_params.size;
    float2 at = float2((uv.x - rect.x) / rect.z, (uv.y - rect.y) / rect.w);
    if (at.x < 0.0 || at.x > 1.0 || at.y < 0.0 || at.y > 1.0) {
        ae_out.FragColor = float4(frame.sample(ae_smp_frame, uv).rgb * sides, 1.0);
        return ae_out;
    }
    float row = at.y * tube.x - 0.5;
    float first = floor(row) - 1.0;
    float3 sum = float3(0.0, 0.0, 0.0);
    int k = 0;
    while (k < 4) {
        float r = first + float(k);
        k = k + 1;
        if (r < 0.0 || r >= tube.x) {
            continue;
        }
        float line = floor(r * 0.5);
        float2 p = float2(at.x, (line + 0.5) * size.w);
        float2 between = float2(at.x, clamp(r * 0.5 + 0.5, 0.5, tube.x * 0.5 - 0.5) * size.w);
        float off = (r - row) / tube.y;
        float w = exp(0.0 - 0.5 * off * off) * 0.39894228 / tube.y;
        if (r - 2.0 * line < 0.5) {
            float3 c = even.sample(ae_smp_even, p).rgb;
            float3 own = c * c;
            if (tube.z < 1.0) {
                float3 o = odd.sample(ae_smp_odd, between).rgb;
                own = own * tube.z + o * o * (1.0 - tube.z);
            }
            sum = sum + own * w;
        } else {
            float3 c = odd.sample(ae_smp_odd, p).rgb;
            float3 own = c * c;
            if (tube.w < 1.0) {
                float3 o = even.sample(ae_smp_even, between).rgb;
                own = own * tube.w + o * o * (1.0 - tube.w);
            }
            sum = sum + own * w;
        }
    }
    ae_out.FragColor = float4(float3(sqrt(min(sum.x, 1.0)), sqrt(min(sum.y, 1.0)), sqrt(min(sum.z, 1.0))), 1.0);
    return ae_out;
}
