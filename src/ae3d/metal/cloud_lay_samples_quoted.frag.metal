// cloud_lay_samples: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;

struct ae_Params {
    float2 depth_w;
    char ae_pad0[8];
};
static_assert(sizeof(ae_Params) == 16, "ae_Params: std140");
static_assert(__builtin_offsetof(ae_Params, depth_w) == 0, "ae_Params.depth_w: std140");

struct Over {
    float4 colour;
    float4 velocity;
};

struct ae_cloud_lay_samples_in {
    float4 ae_frag_coord [[position]];
};

struct ae_cloud_lay_samples_frag_out {
    float4 out_colour [[color(0)]];
    float4 out_velocity [[color(1)]];
};

static float ae3d_shaders_cloudlay_same_surface(float here, float there) {
    float apart = abs(there - here) / max(min(abs(there), abs(here)), 0.000001) * 20.0;
    float off = 1.0 + apart * apart;
    return 1.0 / (off * off);
}

static float4 ae3d_shaders_skydome_of_most(float2 v, float cover) {
    return float4(float3(v.x, v.y, 0.0), cover > 0.5 ? 1.0 : 0.0);
}

static Over ae3d_shaders_cloudlay_laid_over(texture2d<float> cloud, sampler ae_smp_cloud, texture2d<float> motion, sampler ae_smp_motion, texture2d<float> small, sampler ae_smp_small, float2 depth_w, float2 at, float away) {
    float2 from = at * 0.5 - float2(0.5);
    float2 corner = floor(from);
    float2 part = from - corner;
    float2 last = float2(float(small.get_width()), float(small.get_height())) - float2(1.0);
    float4 sum = float4(float3(0.0, 0.0, 0.0), 0.0);
    float total = 0.0;
    float most = 0.0;
    float2 moved = float2(0.0, 0.0);
    for (int i = 0; i < 4; i += 1) {
        float2 off = float2(float((i & 1)), float((i >> 1)));
        float2 texel = clamp(corner + off, float2(0.0), last);
        float wx = (i & 1) == 0 ? 1.0 - part.x : part.x;
        float wy = i < 2 ? 1.0 - part.y : part.y;
        float there = 1.0 / (small.read(uint2(int2(texel)), 0).x * depth_w.x + depth_w.y);
        float weight = (wx * wy + 0.001) * ae3d_shaders_cloudlay_same_surface(away, there);
        sum = sum + cloud.read(uint2(int2(texel)), 0) * weight;
        total = total + weight;
        if (weight > most) {
            most = weight;
            moved = motion.read(uint2(int2(texel)), 0).xy;
        }
    }
    float4 mean = sum / max(total, 0.000000000001);
    float4 motion_out = ae3d_shaders_skydome_of_most(moved, moved.x < 500.0 ? 1.0 - mean.w : 0.0);
    return Over{float4(mean.rgb, 1.0 - mean.w), motion_out * motion_out.w};
}

fragment ae_cloud_lay_samples_frag_out ae_cloud_lay_samples_fragment(
    ae_cloud_lay_samples_in ae_in [[stage_in]],
    constant ae_Params& ae_params [[buffer(0)]],
    texture2d_ms<float> depth [[texture(0)]],
    texture2d<float> cloud [[texture(1)]], sampler ae_smp_cloud [[sampler(1)]],
    texture2d<float> motion [[texture(2)]], sampler ae_smp_motion [[sampler(2)]],
    texture2d<float> small [[texture(3)]], sampler ae_smp_small [[sampler(3)]],
    uint ae_sample_id [[sample_id]]) {
    ae_cloud_lay_samples_frag_out ae_out;
    float4 ae_frag_coord = ae_in.ae_frag_coord;
    constant float2& depth_w = ae_params.depth_w;
    float2 pixel = floor(ae_frag_coord.xy) + float2(0.5);
    float away = 1.0 / (depth.read(uint2(int2(pixel)), uint(int(ae_sample_id))).x * depth_w.x + depth_w.y);
    Over laid = ae3d_shaders_cloudlay_laid_over(cloud, ae_smp_cloud, motion, ae_smp_motion, small, ae_smp_small, depth_w, pixel, away);
    if (laid.colour.w + laid.colour.x + laid.colour.y + laid.colour.z < 0.0005) {
        discard_fragment();
    }
    ae_out.out_colour = laid.colour;
    ae_out.out_velocity = laid.velocity;
    return ae_out;
}
