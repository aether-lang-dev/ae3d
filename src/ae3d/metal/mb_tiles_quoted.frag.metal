// mb_tiles: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;

struct ae_Params {
    float tile;
    char ae_pad0[12];
};
static_assert(sizeof(ae_Params) == 16, "ae_Params: std140");
static_assert(__builtin_offsetof(ae_Params, tile) == 0, "ae_Params.tile: std140");

struct ae_mb_tiles_in {
    float4 ae_frag_coord [[position]];
};

struct ae_mb_tiles_frag_out {
    float4 FragColor [[color(0)]];
};

fragment ae_mb_tiles_frag_out ae_mb_tiles_fragment(
    ae_mb_tiles_in ae_in [[stage_in]],
    constant ae_Params& ae_params [[buffer(0)]],
    texture2d<float> rows [[texture(0)]], sampler ae_smp_rows [[sampler(0)]]) {
    ae_mb_tiles_frag_out ae_out;
    float4 ae_frag_coord = ae_in.ae_frag_coord;
    constant float& tile = ae_params.tile;
    float2 fc = floor(ae_frag_coord.xy);
    float top = fc.y * tile;
    float last = float2(float(rows.get_width()), float(rows.get_height())).y - 1.0;
    float2 longest = float2(0.0, 0.0);
    float most = 0.0;
    float least = 1000000.0;
    float y = 0.0;
    while (y < tile) {
        float4 row = rows.read(uint2(int2(float2(fc.x, min(top + y, last)))), 0);
        float2 h = row.xy;
        float len = length(h);
        if (len > most) {
            most = len;
            longest = h;
        }
        least = min(least, row.z);
        y = y + 1.0;
    }
    ae_out.FragColor = float4(float3(longest.x, longest.y, least), 1.0);
    return ae_out;
}
