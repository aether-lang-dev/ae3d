// mb_own: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;

struct ae_Params {
    float2 nudge;
    char ae_pad0[8];
    float4x4 last_from_now;
    float camera;
    char ae_pad1[12];
};
static_assert(sizeof(ae_Params) == 96, "ae_Params: std140");
static_assert(__builtin_offsetof(ae_Params, nudge) == 0, "ae_Params.nudge: std140");
static_assert(__builtin_offsetof(ae_Params, last_from_now) == 16, "ae_Params.last_from_now: std140");
static_assert(__builtin_offsetof(ae_Params, camera) == 80, "ae_Params.camera: std140");

struct ae_mb_own_in {
    float4 ae_frag_coord [[position]];
};

struct ae_mb_own_frag_out {
    float4 FragColor [[color(0)]];
};

static float3 ae3d_shaders_upscaletime_last_place(float4x4 last_from_now, float2 uv, float z) {
    float4 c = (last_from_now * float4(float3(uv.x * 2.0 - 1.0, uv.y * 2.0 - 1.0, z), 1.0));
    float w = max(c.w, 0.0000001);
    return float3(c.x / w * 0.5 + 0.5, c.y / w * 0.5 + 0.5, w);
}

static bool ae3d_shaders_depth_camera_sky(float d) {
    if ((0.0) == 0.0) {
        return d <= 0.0;
    }
    return d >= 0.99999;
}

fragment ae_mb_own_frag_out ae_mb_own_fragment(
    ae_mb_own_in ae_in [[stage_in]],
    constant ae_Params& ae_params [[buffer(0)]],
    texture2d<float> velocity [[texture(0)]], sampler ae_smp_velocity [[sampler(0)]],
    texture2d<float> depth [[texture(1)]], sampler ae_smp_depth [[sampler(1)]]) {
    ae_mb_own_frag_out ae_out;
    float4 ae_frag_coord = ae_in.ae_frag_coord;
    constant float2& nudge = ae_params.nudge;
    constant float4x4& last_from_now = ae_params.last_from_now;
    constant float& camera = ae_params.camera;
    float2 p = floor(ae_frag_coord.xy);
    float2 moved = velocity.read(uint2(int2(p)), 0).xy;
    float2 size = float2(float(velocity.get_width()), float(velocity.get_height()));
    float2 stood = float2(0.0, 0.0);
    float2 least = float2(1000.0, 1000.0);
    float2 most = float2(0.0 - 1000.0, 0.0 - 1000.0);
    int k = 0;
    while (k < 5) {
        float2 aside = float2(0.0, 0.0);
        if (k == 1) {
            aside = float2(1.0, 0.0);
        }
        if (k == 2) {
            aside = float2(0.0 - 1.0, 0.0);
        }
        if (k == 3) {
            aside = float2(0.0, 1.0);
        }
        if (k == 4) {
            aside = float2(0.0, 0.0 - 1.0);
        }
        float2 q = clamp(p + aside, float2(0.0, 0.0), size - float2(1.0, 1.0));
        float d = depth.read(uint2(int2(q)), 0).x;
        float2 here = float2((q.x + 0.5) / size.x, (q.y + 0.5) / size.y);
        float2 goes = here - nudge - ae3d_shaders_upscaletime_last_place(last_from_now, here, d).xy;
        if (length(goes * size) < 0.004) {
            goes = float2(0.0, 0.0);
        }
        if (k == 0) {
            stood = goes;
        }
        least = float2(min(least.x, goes.x), min(least.y, goes.y));
        most = float2(max(most.x, goes.x), max(most.y, goes.y));
        if (ae3d_shaders_depth_camera_sky(d)) {
            least = float2(min(least.x, 0.0), min(least.y, 0.0));
            most = float2(max(most.x, 0.0), max(most.y, 0.0));
        }
        k = k + 1;
    }
    float2 near = float2(abs(moved.x) / 1024.0 + 0.004 / size.x, abs(moved.y) / 1024.0 + 0.004 / size.y);
    float2 left = moved - stood * (1.0 - camera);
    if (moved.x >= least.x - near.x && moved.x <= most.x + near.x && moved.y >= least.y - near.y && moved.y <= most.y + near.y) {
        left = moved * camera;
    }
    ae_out.FragColor = float4(float3(left.x, left.y, 0.0), 1.0);
    return ae_out;
}
