// tv_coded: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;

struct Taps {
    float4 w[12];
};
static_assert(sizeof(Taps) == 192, "Taps: std140");
static_assert(__builtin_offsetof(Taps, w) == 0, "Taps.w: std140");

struct ae_Params {
    float4 size;
    float4 signal;
    Taps taps;
    float4 noise;
    float4 carrier;
};
static_assert(sizeof(ae_Params) == 256, "ae_Params: std140");
static_assert(__builtin_offsetof(ae_Params, size) == 0, "ae_Params.size: std140");
static_assert(__builtin_offsetof(ae_Params, signal) == 16, "ae_Params.signal: std140");
static_assert(__builtin_offsetof(ae_Params, taps) == 32, "ae_Params.taps: std140");
static_assert(__builtin_offsetof(ae_Params, noise) == 224, "ae_Params.noise: std140");
static_assert(__builtin_offsetof(ae_Params, carrier) == 240, "ae_Params.carrier: std140");

struct ae_tv_coded_in {
    float2 uv [[user(locn0)]];
};

struct ae_tv_coded_frag_out {
    float4 FragColor [[color(0)]];
};

static float2 ae3d_shaders_television_tv_at(float x, float line, float4 size) {
    return float2((x + 0.5) * size.z, (line + 0.5) * size.w);
}

static float ae3d_shaders_composite_haze_hash(float2 p) {
    float3 a = fract(float3(p.x, p.y, p.x) * 0.1031);
    float3 b = a + float3(dot(a, a.yzx + float3(33.33)));
    return fract((b.x + b.y) * b.z);
}

static float ae3d_shaders_television_tv_noise(float2 p) {
    return (ae3d_shaders_composite_haze_hash(p) + ae3d_shaders_composite_haze_hash(p + float2(71.7, 13.1)) - 1.0) * 2.449;
}

fragment ae_tv_coded_frag_out ae_tv_coded_fragment(
    ae_tv_coded_in ae_in [[stage_in]],
    constant ae_Params& ae_params [[buffer(0)]],
    texture2d<float> field_in [[texture(0)]], sampler ae_smp_field_in [[sampler(0)]]) {
    ae_tv_coded_frag_out ae_out;
    float2 uv = ae_in.uv;
    constant float4& size = ae_params.size;
    constant float4& signal = ae_params.signal;
    constant Taps& taps = ae_params.taps;
    constant float4& noise = ae_params.noise;
    constant float4& carrier = ae_params.carrier;
    float x = floor(uv.x * size.x);
    float line = floor(uv.y * size.y);
    float3 middle = field_in.sample(ae_smp_field_in, ae3d_shaders_television_tv_at(x, line, size)).xyz;
    float near = (field_in.sample(ae_smp_field_in, ae3d_shaders_television_tv_at(x, line - 1.0, size)).x + field_in.sample(ae_smp_field_in, ae3d_shaders_television_tv_at(x, line + 1.0, size)).x) * 0.5;
    float lift = (middle.x - near) * signal.y;
    float3 sum = middle * taps.w[0].xyz;
    int k = 1;
    while (k < 12) {
        float f = float(k);
        float3 both = field_in.sample(ae_smp_field_in, ae3d_shaders_television_tv_at(x + f, line, size)).xyz + field_in.sample(ae_smp_field_in, ae3d_shaders_television_tv_at(x - f, line, size)).xyz;
        sum = sum + both * taps.w[k].xyz;
        k = k + 1;
    }
    float y = clamp(sum.x + lift, 0.0, signal.z);
    float2 at = float2(x + signal.w * 17.0, line + signal.w * 31.0);
    float slope = 0.11 * pow((clamp(y, 0.081, 1.0) + 0.099) / 1.099, 0.0 - 1.2222);
    float grain = ae3d_shaders_television_tv_noise(at) * (noise.x * slope + noise.y);
    float cell = floor(x / 6.0);
    float spark = ae3d_shaders_composite_haze_hash(float2(cell + signal.w * 7.0, line + signal.w * 3.0));
    float hit = 1.0 - step(noise.z, spark);
    float way = step(0.5, ae3d_shaders_composite_haze_hash(float2(cell + 91.0, line + signal.w * 5.0)));
    float3 out_ = float3(y + grain, sum.y, sum.z);
    if (signal.x > 0.5) {
        float turns = fract(carrier.x + line * carrier.y + x * 0.25) * 6.283185307;
        float odd = line - 2.0 * floor(line * 0.5);
        float sign_b = carrier.z * (1.0 - 2.0 * odd * carrier.w);
        out_ = float3(out_.x + sum.y * sin(turns) + sum.z * sign_b * cos(turns), 0.0, 0.0);
    } else {
        out_ = float3(out_.x, out_.y + ae3d_shaders_television_tv_noise(at + float2(311.0, 7.0)) * noise.y, out_.z + ae3d_shaders_television_tv_noise(at + float2(7.0, 511.0)) * noise.y);
    }
    out_ = float3(mix(out_.x, way * 1.1 - 0.05, hit), out_.y * (1.0 - hit), out_.z * (1.0 - hit));
    if (noise.w > 0.5) {
        out_ = float3(0.4 + 0.3 * ae3d_shaders_television_tv_noise(at), 0.0, 0.0);
    }
    ae_out.FragColor = float4(out_, 1.0);
    return ae_out;
}
