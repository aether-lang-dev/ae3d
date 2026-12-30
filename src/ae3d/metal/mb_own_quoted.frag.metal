// mb_own: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;

struct ae_Params {
    float camera;
    char ae_pad0[4];
    float2 nudge;
    float4x4 last_from_now;
};
static_assert(sizeof(ae_Params) == 80, "ae_Params: std140");
static_assert(__builtin_offsetof(ae_Params, camera) == 0, "ae_Params.camera: std140");
static_assert(__builtin_offsetof(ae_Params, nudge) == 8, "ae_Params.nudge: std140");
static_assert(__builtin_offsetof(ae_Params, last_from_now) == 16, "ae_Params.last_from_now: std140");

struct ae_mb_own_in {
    float4 ae_frag_coord [[position]];
};

struct ae_mb_own_frag_out {
    float4 FragColor [[color(0)]];
};

static bool ae3d_shaders_depth_camera_sky(float d) {
    if ((0.0) == 0.0) {
        return d <= 0.0;
    }
    return d >= 0.99999;
}

static float3 ae3d_shaders_upscaletime_last_place(float4x4 last_from_now, float2 uv, float z) {
    float4 c = (last_from_now * float4(float3(uv.x * 2.0 - 1.0, uv.y * 2.0 - 1.0, z), 1.0));
    float w = max(c.w, 0.0000001);
    return float3(c.x / w * 0.5 + 0.5, c.y / w * 0.5 + 0.5, w);
}

fragment ae_mb_own_frag_out ae_mb_own_fragment(
    ae_mb_own_in ae_in [[stage_in]],
    constant ae_Params& ae_params [[buffer(0)]],
    texture2d<float> velocity [[texture(0)]], sampler ae_smp_velocity [[sampler(0)]],
    texture2d<float> depth [[texture(1)]], sampler ae_smp_depth [[sampler(1)]]) {
    ae_mb_own_frag_out ae_out;
    float4 ae_frag_coord = ae_in.ae_frag_coord;
    constant float& camera = ae_params.camera;
    constant float2& nudge = ae_params.nudge;
    constant float4x4& last_from_now = ae_params.last_from_now;
    float2 p = floor(ae_frag_coord.xy);
    float2 moved = velocity.read(uint2(int2(p)), 0).xy;
    float d = depth.read(uint2(int2(p)), 0).x;
    if (ae3d_shaders_depth_camera_sky(d)) {
        ae_out.FragColor = float4(float3(moved.x * camera, moved.y * camera, 0.0), 1.0);
        return ae_out;
    }
    float2 size = float2(float(velocity.get_width()), float(velocity.get_height()));
    float2 here = float2((p.x + 0.5) / size.x, (p.y + 0.5) / size.y);
    float2 stood = here - nudge - ae3d_shaders_upscaletime_last_place(last_from_now, here, d).xy;
    float2 left = moved - stood * (1.0 - camera);
    ae_out.FragColor = float4(float3(left.x, left.y, 0.0), 1.0);
    return ae_out;
}
