// tv_camera: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;

struct ae_Params {
    float4 size;
    float2 field;
    char ae_pad0[8];
    float4 rect;
    float4 curve;
    float4 colour;
};
static_assert(sizeof(ae_Params) == 80, "ae_Params: std140");
static_assert(__builtin_offsetof(ae_Params, size) == 0, "ae_Params.size: std140");
static_assert(__builtin_offsetof(ae_Params, field) == 16, "ae_Params.field: std140");
static_assert(__builtin_offsetof(ae_Params, rect) == 32, "ae_Params.rect: std140");
static_assert(__builtin_offsetof(ae_Params, curve) == 48, "ae_Params.curve: std140");
static_assert(__builtin_offsetof(ae_Params, colour) == 64, "ae_Params.colour: std140");

struct ae_tv_camera_in {
    float2 uv [[user(locn0)]];
};

struct ae_tv_camera_frag_out {
    float4 FragColor [[color(0)]];
};

fragment ae_tv_camera_frag_out ae_tv_camera_fragment(
    ae_tv_camera_in ae_in [[stage_in]],
    constant ae_Params& ae_params [[buffer(0)]],
    texture2d<float> frame [[texture(0)]], sampler ae_smp_frame [[sampler(0)]],
    texture2d<float> columns [[texture(1)]], sampler ae_smp_columns [[sampler(1)]]) {
    ae_tv_camera_frag_out ae_out;
    float2 uv = ae_in.uv;
    constant float4& size = ae_params.size;
    constant float2& field = ae_params.field;
    constant float4& rect = ae_params.rect;
    constant float4& curve = ae_params.curve;
    constant float4& colour = ae_params.colour;
    float line = floor(uv.y * size.y);
    float row = line * 2.0 + field.x + 0.5;
    float3 sum = float3(0.0, 0.0, 0.0);
    int k = 0;
    while (k < 4) {
        float v = (row + (float(k) - 1.5) * 0.5) / field.y;
        float y = rect.y + rect.w * v;
        sum = sum + frame.sample(ae_smp_frame, float2(rect.x + rect.z * (uv.x - 0.25 * size.z), y)).rgb + frame.sample(ae_smp_frame, float2(rect.x + rect.z * (uv.x + 0.25 * size.z), y)).rgb;
        k = k + 1;
    }
    float3 c = sum * (0.125 * curve.x);
    if (curve.w > 0.0) {
        float3 s = columns.sample(ae_smp_columns, float2(uv.x, 0.5)).rgb * curve.w;
        c = float3(sqrt(c.x * c.x + s.x), sqrt(c.y * c.y + s.y), sqrt(c.z * c.z + s.z));
    }
    float3 over = max(c - float3(curve.y), float3(0.0));
    c = min(c - over * (1.0 - curve.z), float3(1.0));
    float y = dot(c, float3(0.299, 0.587, 0.114));
    float blue = c.z - y;
    float red = c.x - y;
    ae_out.FragColor = float4(float3(y, colour.x * blue + colour.y * red, colour.z * blue + colour.w * red), 1.0);
    return ae_out;
}
