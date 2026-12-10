// mb_gather: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;

struct ae_Params {
    float2 screen_size;
    float2 motion_scale;
    float tile;
    float samples;
    char ae_pad0[8];
};
static_assert(sizeof(ae_Params) == 32, "ae_Params: std140");
static_assert(__builtin_offsetof(ae_Params, screen_size) == 0, "ae_Params.screen_size: std140");
static_assert(__builtin_offsetof(ae_Params, motion_scale) == 8, "ae_Params.motion_scale: std140");
static_assert(__builtin_offsetof(ae_Params, tile) == 16, "ae_Params.tile: std140");
static_assert(__builtin_offsetof(ae_Params, samples) == 20, "ae_Params.samples: std140");

struct ae_mb_gather_in {
    float4 ae_frag_coord [[position]];
};

struct ae_mb_gather_frag_out {
    float4 FragColor [[color(0)]];
};

static float2 ae3d_shaders_motionblur_motion_pixel(float2 p, float2 motion_scale) {
    return floor(float2((p.x + 0.5) * motion_scale.x, (p.y + 0.5) * motion_scale.y));
}

static float ae3d_shaders_ssao_dither(float2 pixel) {
    return fract(52.9829189 * fract(dot(pixel, float2(0.06711056, 0.00583715))));
}

static float ae3d_shaders_motionblur_in_front(float a, float b) {
    return clamp(1.0 - (a - b) / (0.01 * max(max(a, b), 0.0001)), 0.0, 1.0);
}

static float ae3d_shaders_motionblur_cover(float dist, float reach, float span) {
    if (dist < 0.5) {
        return 0.0;
    }
    return clamp(reach - dist + 0.5, 0.0, 1.0) * span / max(2.0 * reach, span);
}

fragment ae_mb_gather_frag_out ae_mb_gather_fragment(
    ae_mb_gather_in ae_in [[stage_in]],
    constant ae_Params& ae_params [[buffer(0)]],
    texture2d<float> screen [[texture(0)]], sampler ae_smp_screen [[sampler(0)]],
    texture2d<float> neighbour [[texture(1)]], sampler ae_smp_neighbour [[sampler(1)]],
    texture2d<float> pixels [[texture(2)]], sampler ae_smp_pixels [[sampler(2)]]) {
    ae_mb_gather_frag_out ae_out;
    float4 ae_frag_coord = ae_in.ae_frag_coord;
    constant float2& screen_size = ae_params.screen_size;
    constant float2& motion_scale = ae_params.motion_scale;
    constant float& tile = ae_params.tile;
    constant float& samples = ae_params.samples;
    float2 px = floor(ae_frag_coord.xy);
    float4 own = screen.read(uint2(int2(px)), 0);
    float2 last = screen_size - float2(1.0, 1.0);
    float2 tiles_last = float2(float(neighbour.get_width()), float(neighbour.get_height())) - float2(1.0, 1.0);
    float2 mx = ae3d_shaders_motionblur_motion_pixel(px, motion_scale);
    float4 near = neighbour.read(uint2(int2(clamp(floor(mx * (1.0 / tile)), float2(0.0, 0.0), tiles_last))), 0);
    bool alike = near.z >= length(near.xy) * 0.9;
    float2 reach = float2(near.x / motion_scale.x, near.y / motion_scale.y);
    float reach_len = length(reach);
    if (reach_len < 0.5) {
        ae_out.FragColor = own;
        return ae_out;
    }
    float turn = ae3d_shaders_ssao_dither(px + float2(0.5, 0.5)) - 0.5;
    if (alike) {
        float3 even = float3(0.0, 0.0, 0.0);
        float j = 0.0;
        while (j < samples) {
            float t = -1.0 + 2.0 * (j + 0.5 + turn) / samples;
            even = even + screen.read(uint2(int2(clamp(floor(px + float2(0.5, 0.5) + reach * t), float2(0.0, 0.0), last))), 0).rgb;
            j = j + 1.0;
        }
        ae_out.FragColor = float4(even * (1.0 / samples), own.w);
        return ae_out;
    }
    float4 mine = pixels.read(uint2(int2(mx)), 0);
    float len_x = mine.x;
    float z_x = mine.y;
    float span = 2.0 * reach_len / samples;
    float3 sum = float3(0.0, 0.0, 0.0);
    float seen = 0.0;
    float i = 0.0;
    while (i < samples) {
        float t = -1.0 + 2.0 * (i + 0.5 + turn) / samples;
        float2 p = clamp(floor(px + float2(0.5, 0.5) + reach * t), float2(0.0, 0.0), last);
        float dist = length(p - px);
        float4 theirs = pixels.read(uint2(int2(ae3d_shaders_motionblur_motion_pixel(p, motion_scale))), 0);
        float front = ae3d_shaders_motionblur_in_front(theirs.y, z_x);
        float w = front * ae3d_shaders_motionblur_cover(dist, theirs.x, span) + (1.0 - front) * ae3d_shaders_motionblur_cover(dist, len_x, span);
        sum = sum + screen.read(uint2(int2(p)), 0).rgb * w;
        seen = seen + w;
        i = i + 1.0;
    }
    if (seen > 1.0) {
        sum = sum * (1.0 / seen);
        seen = 1.0;
    }
    ae_out.FragColor = float4(sum + own.rgb * (1.0 - seen), own.w);
    return ae_out;
}
