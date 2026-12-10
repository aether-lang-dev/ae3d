// mb_neighbour: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;

struct ae_mb_neighbour_in {
    float4 ae_frag_coord [[position]];
};

struct ae_mb_neighbour_frag_out {
    float4 FragColor [[color(0)]];
};

fragment ae_mb_neighbour_frag_out ae_mb_neighbour_fragment(
    ae_mb_neighbour_in ae_in [[stage_in]],
    texture2d<float> tiles [[texture(0)]], sampler ae_smp_tiles [[sampler(0)]]) {
    ae_mb_neighbour_frag_out ae_out;
    float4 ae_frag_coord = ae_in.ae_frag_coord;
    float2 fc = floor(ae_frag_coord.xy);
    float2 last = float2(float(tiles.get_width()), float(tiles.get_height())) - float2(1.0, 1.0);
    float2 longest = float2(0.0, 0.0);
    float most = 0.0;
    float least = 1000000.0;
    float y = -1.0;
    while (y <= 1.0) {
        float x = -1.0;
        while (x <= 1.0) {
            float4 t = tiles.read(uint2(int2(clamp(fc + float2(x, y), float2(0.0, 0.0), last))), 0);
            float2 h = t.xy;
            float len = length(h);
            if (len > most) {
                most = len;
                longest = h;
            }
            least = min(least, t.z);
            x = x + 1.0;
        }
        y = y + 1.0;
    }
    ae_out.FragColor = float4(float3(longest.x, longest.y, least), 1.0);
    return ae_out;
}
