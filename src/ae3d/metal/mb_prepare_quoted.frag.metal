// mb_prepare: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;

struct ae_Params {
    float2 screen_size;
    float scale;
    float max_px;
    float2 depth_w;
    char ae_pad0[8];
};
static_assert(sizeof(ae_Params) == 32, "ae_Params: std140");
static_assert(__builtin_offsetof(ae_Params, screen_size) == 0, "ae_Params.screen_size: std140");
static_assert(__builtin_offsetof(ae_Params, scale) == 8, "ae_Params.scale: std140");
static_assert(__builtin_offsetof(ae_Params, max_px) == 12, "ae_Params.max_px: std140");
static_assert(__builtin_offsetof(ae_Params, depth_w) == 16, "ae_Params.depth_w: std140");

struct ae_mb_prepare_in {
    float4 ae_frag_coord [[position]];
};

struct ae_mb_prepare_frag_out {
    float4 FragColor [[color(0)]];
};

static float2 ae3d_shaders_motionblur_streak(float2 v, float2 screen_size, float scale, float max_px) {
    float2 h = float2(v.x * screen_size.x, v.y * screen_size.y) * (scale * 0.5);
    float len = length(h);
    float most = max_px * 0.5;
    if (len > most) {
        return h * (most / len);
    }
    return h;
}

static bool ae3d_shaders_depth_camera_sky(float d) {
    if ((0.0) == 0.0) {
        return d <= 0.0;
    }
    return d >= 0.99999;
}

static float ae3d_shaders_motionblur_scene_depth(texture2d<float> depth, sampler ae_smp_depth, float2 p, float2 depth_w) {
    float d = depth.read(uint2(int2(p)), 0).x;
    if (ae3d_shaders_depth_camera_sky(d)) {
        return 60000.0;
    }
    return 1.0 / max(abs(depth_w.x * d + depth_w.y), 0.0000001);
}

fragment ae_mb_prepare_frag_out ae_mb_prepare_fragment(
    ae_mb_prepare_in ae_in [[stage_in]],
    constant ae_Params& ae_params [[buffer(0)]],
    texture2d<float> velocity [[texture(0)]], sampler ae_smp_velocity [[sampler(0)]],
    texture2d<float> depth [[texture(1)]], sampler ae_smp_depth [[sampler(1)]]) {
    ae_mb_prepare_frag_out ae_out;
    float4 ae_frag_coord = ae_in.ae_frag_coord;
    constant float2& screen_size = ae_params.screen_size;
    constant float& scale = ae_params.scale;
    constant float& max_px = ae_params.max_px;
    constant float2& depth_w = ae_params.depth_w;
    float2 p = floor(ae_frag_coord.xy);
    float len = length(ae3d_shaders_motionblur_streak(velocity.read(uint2(int2(p)), 0).xy, screen_size, scale, max_px));
    ae_out.FragColor = float4(float3(len, min(ae3d_shaders_motionblur_scene_depth(depth, ae_smp_depth, p, depth_w), 60000.0), 0.0), 1.0);
    return ae_out;
}
