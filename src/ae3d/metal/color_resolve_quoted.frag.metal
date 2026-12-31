// color_resolve: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;

struct ae_Params {
    int samples;
    float exposure;
    int film;
    char ae_pad0[4];
};
static_assert(sizeof(ae_Params) == 16, "ae_Params: std140");
static_assert(__builtin_offsetof(ae_Params, samples) == 0, "ae_Params.samples: std140");
static_assert(__builtin_offsetof(ae_Params, exposure) == 4, "ae_Params.exposure: std140");
static_assert(__builtin_offsetof(ae_Params, film) == 8, "ae_Params.film: std140");

struct ae_color_resolve_in {
    float4 ae_frag_coord [[position]];
};

struct ae_color_resolve_frag_out {
    float4 FragColor [[color(0)]];
};

static float ae3d_shaders_film_film_holds(float alpha) {
    if (alpha < 1.5) {
        return clamp(alpha, 0.0, 1.0);
    }
    return min(floor(log2(alpha)), 15.0) / 15.0;
}

static float ae3d_shaders_film_film_share(float alpha) {
    if (alpha < 1.5) {
        return 0.0;
    }
    return clamp((alpha * exp2(0.0 - floor(log2(alpha))) - 1.002) / 0.996, 0.0, 1.0);
}

static float ae3d_shaders_film_film_pack(float holds, float share) {
    float level_ = floor(clamp(holds, 0.0, 1.0) * 15.0 + 0.5);
    if (level_ < 1.0) {
        return 0.0;
    }
    return exp2(level_) * (1.002 + 0.996 * clamp(share, 0.0, 1.0));
}

fragment ae_color_resolve_frag_out ae_color_resolve_fragment(
    ae_color_resolve_in ae_in [[stage_in]],
    constant ae_Params& ae_params [[buffer(0)]],
    texture2d_ms<float> colour [[texture(0)]]) {
    ae_color_resolve_frag_out ae_out;
    float4 ae_frag_coord = ae_in.ae_frag_coord;
    constant int& samples = ae_params.samples;
    constant float& exposure = ae_params.exposure;
    constant int& film = ae_params.film;
    float4 sum = float4(float3(0.0, 0.0, 0.0), 0.0);
    float weights = 0.0;
    float holds = 0.0;
    float mirrored = 0.0;
    int s = 0;
    while (s < samples) {
        float4 raw = colour.read(uint2(int2(ae_frag_coord.xy)), uint(s));
        float4 c = float4(max(raw.rgb, float3(0.0)), raw.w);
        float light = dot(c.rgb, float3(0.2126, 0.7152, 0.0722));
        float w = 1.0 / (1.0 + light * exposure);
        sum = sum + c * w;
        weights = weights + w;
        if (film != 0) {
            holds = holds + ae3d_shaders_film_film_holds(c.w) * w;
            mirrored = mirrored + ae3d_shaders_film_film_share(c.w) * light * w;
        }
        s = s + 1;
    }
    float4 mean = sum / max(weights, 0.000001);
    if (film == 0) {
        ae_out.FragColor = mean;
        return ae_out;
    }
    float light_of = dot(sum.rgb, float3(0.2126, 0.7152, 0.0722));
    ae_out.FragColor = float4(mean.rgb, ae3d_shaders_film_film_pack(holds / max(weights, 0.000001), mirrored / max(light_of, 0.000001)));
    return ae_out;
}
