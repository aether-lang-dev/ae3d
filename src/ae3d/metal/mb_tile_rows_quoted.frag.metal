// mb_tile_rows: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;

struct ae_Params {
    float tile;
    char ae_pad0[4];
    float2 screen_size;
    float max_px;
    float scale;
    char ae_pad1[8];
};
static_assert(sizeof(ae_Params) == 32, "ae_Params: std140");
static_assert(__builtin_offsetof(ae_Params, tile) == 0, "ae_Params.tile: std140");
static_assert(__builtin_offsetof(ae_Params, screen_size) == 8, "ae_Params.screen_size: std140");
static_assert(__builtin_offsetof(ae_Params, max_px) == 16, "ae_Params.max_px: std140");
static_assert(__builtin_offsetof(ae_Params, scale) == 20, "ae_Params.scale: std140");

struct ae_mb_tile_rows_in {
    float4 ae_frag_coord [[position]];
};

struct ae_mb_tile_rows_frag_out {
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

fragment ae_mb_tile_rows_frag_out ae_mb_tile_rows_fragment(
    ae_mb_tile_rows_in ae_in [[stage_in]],
    constant ae_Params& ae_params [[buffer(0)]],
    texture2d<float> velocity [[texture(0)]], sampler ae_smp_velocity [[sampler(0)]]) {
    ae_mb_tile_rows_frag_out ae_out;
    float4 ae_frag_coord = ae_in.ae_frag_coord;
    constant float& tile = ae_params.tile;
    constant float2& screen_size = ae_params.screen_size;
    constant float& max_px = ae_params.max_px;
    constant float& scale = ae_params.scale;
    float2 fc = floor(ae_frag_coord.xy);
    float left = fc.x * tile;
    float last = screen_size.x - 1.0;
    float2 longest = float2(0.0, 0.0);
    float most = 0.0;
    float least = max_px;
    float x = 0.0;
    while (x < tile) {
        float2 h = ae3d_shaders_motionblur_streak(velocity.read(uint2(int2(float2(min(left + x, last), fc.y))), 0).xy, screen_size, scale, max_px);
        float len = length(h);
        if (len > most) {
            most = len;
            longest = h;
        }
        least = min(least, len);
        x = x + 1.0;
    }
    ae_out.FragColor = float4(float3(longest.x, longest.y, least), 1.0);
    return ae_out;
}
