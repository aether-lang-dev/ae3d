// tv_decoded: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;

struct Taps {
    float4 w[12];
};
static_assert(sizeof(Taps) == 192, "Taps: std140");
static_assert(__builtin_offsetof(Taps, w) == 0, "Taps.w: std140");

struct ae_Params {
    float4 size;
    float4 tear;
    float4 set;
    float4 carrier;
    Taps taps;
    float4 back;
};
static_assert(sizeof(ae_Params) == 272, "ae_Params: std140");
static_assert(__builtin_offsetof(ae_Params, size) == 0, "ae_Params.size: std140");
static_assert(__builtin_offsetof(ae_Params, tear) == 16, "ae_Params.tear: std140");
static_assert(__builtin_offsetof(ae_Params, set) == 32, "ae_Params.set: std140");
static_assert(__builtin_offsetof(ae_Params, carrier) == 48, "ae_Params.carrier: std140");
static_assert(__builtin_offsetof(ae_Params, taps) == 64, "ae_Params.taps: std140");
static_assert(__builtin_offsetof(ae_Params, back) == 256, "ae_Params.back: std140");

struct ae_tv_decoded_in {
    float2 uv [[user(locn0)]];
};

struct ae_tv_decoded_frag_out {
    float4 FragColor [[color(0)]];
};

static float ae3d_shaders_composite_haze_hash(float2 p) {
    float3 a = fract(float3(p.x, p.y, p.x) * 0.1031);
    float3 b = a + float3(dot(a, a.yzx + float3(33.33)));
    return fract((b.x + b.y) * b.z);
}

static float2 ae3d_shaders_television_tv_at(float x, float line, float4 size) {
    return float2((x + 0.5) * size.z, (line + 0.5) * size.w);
}

fragment ae_tv_decoded_frag_out ae_tv_decoded_fragment(
    ae_tv_decoded_in ae_in [[stage_in]],
    constant ae_Params& ae_params [[buffer(0)]],
    texture2d<float> signal_in [[texture(0)]], sampler ae_smp_signal_in [[sampler(0)]]) {
    ae_tv_decoded_frag_out ae_out;
    float2 uv = ae_in.uv;
    constant float4& size = ae_params.size;
    constant float4& tear = ae_params.tear;
    constant float4& set = ae_params.set;
    constant float4& carrier = ae_params.carrier;
    constant Taps& taps = ae_params.taps;
    constant float4& back = ae_params.back;
    float x = floor(uv.x * size.x);
    float line = floor(uv.y * size.y);
    if (tear.x > 0.0) {
        float shift = 0.0;
        int b = 0;
        while (b < 2) {
            float band = floor(line / 24.0) - float(b);
            float torn = 1.0 - step(tear.x, ae3d_shaders_composite_haze_hash(float2(band + 5.0, set.w * 3.0 + 1.0)));
            float far = ae3d_shaders_composite_haze_hash(float2(band + 47.0, set.w * 7.0 + 2.0)) * 2.0 - 1.0;
            shift = shift + torn * far * tear.y * exp(0.0 - (line - band * 24.0) / tear.z);
            b = b + 1;
        }
        x = x + floor(shift + 0.5);
    }
    if (x < 0.0 || x >= size.x) {
        ae_out.FragColor = float4(float3(0.0, 0.0, 0.0), 1.0);
        return ae_out;
    }
    float y = 0.0;
    float a = 0.0;
    float b2 = 0.0;
    if (set.x > 0.5) {
        int r = 0;
        while (r < 2) {
            float here = max(line - float(r), 0.0);
            float turns = fract(carrier.x + here * carrier.y + x * 0.25) * 6.283185307;
            float odd = here - 2.0 * floor(here * 0.5);
            float sign_b = carrier.z * (1.0 - 2.0 * odd * carrier.w);
            float mid = signal_in.sample(ae_smp_signal_in, ae3d_shaders_television_tv_at(x, here, size)).x;
            float bright = mid * taps.w[0].x;
            float p = mid * taps.w[0].y;
            float q = 0.0;
            float even = taps.w[0].y;
            float ck = 0.0;
            float sk = 1.0;
            int k = 1;
            while (k < 12) {
                float f = float(k);
                float after = signal_in.sample(ae_smp_signal_in, ae3d_shaders_television_tv_at(x + f, here, size)).x;
                float before = signal_in.sample(ae_smp_signal_in, ae3d_shaders_television_tv_at(x - f, here, size)).x;
                bright = bright + (after + before) * taps.w[k].x;
                p = p + (after + before) * ck * taps.w[k].y;
                even = even + 2.0 * ck * taps.w[k].y;
                q = q + (after - before) * sk * taps.w[k].y;
                float turned = 0.0 - sk;
                sk = ck;
                ck = turned;
                k = k + 1;
            }
            p = p - bright * even;
            float part = set.y > 0.5 ? 0.5 : 1.0;
            a = a + (sin(turns) * p + cos(turns) * q) * 2.0 * part;
            b2 = b2 + (cos(turns) * p - sin(turns) * q) * 2.0 * sign_b * part;
            if (r == 0) {
                y = bright;
            }
            r = r + 1;
            if (set.y < 0.5) {
                break;
            }
        }
    } else {
        float3 c = signal_in.sample(ae_smp_signal_in, ae3d_shaders_television_tv_at(x, line, size)).xyz;
        y = c.x;
        a = c.y;
        b2 = c.z;
    }
    a = a * set.z;
    b2 = b2 * set.z;
    float blue = back.x * a + back.y * b2;
    float red = back.z * a + back.w * b2;
    float green = 0.0 - (0.299 * red + 0.114 * blue) / 0.587;
    float3 c = float3(clamp(y + red, 0.0, 1.0), clamp(y + green, 0.0, 1.0), clamp(y + blue, 0.0, 1.0));
    ae_out.FragColor = float4(c, 1.0);
    return ae_out;
}
