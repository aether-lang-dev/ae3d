// hotair: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;

struct HotAir {
    int count;
    char ae_pad0[12];
    float4 foot[32];
    float4 axis[32];
    float4 drift[32];
    float4 box[32];
};
static_assert(sizeof(HotAir) == 2064, "HotAir: std140");
static_assert(__builtin_offsetof(HotAir, count) == 0, "HotAir.count: std140");
static_assert(__builtin_offsetof(HotAir, foot) == 16, "HotAir.foot: std140");
static_assert(__builtin_offsetof(HotAir, axis) == 528, "HotAir.axis: std140");
static_assert(__builtin_offsetof(HotAir, drift) == 1040, "HotAir.drift: std140");
static_assert(__builtin_offsetof(HotAir, box) == 1552, "HotAir.box: std140");

struct ae_Params {
    float4x4 inv_view_projection;
    packed_float3 view_pos;
    char ae_pad0[4];
    float4 layer;
    float mirage;
    char ae_pad1[12];
    float4 look;
    float4 grain;
    float4 eddies;
    float2 texel;
    char ae_pad2[8];
    float4x4 view_projection;
    HotAir air;
};
static_assert(sizeof(ae_Params) == 2304, "ae_Params: std140");
static_assert(__builtin_offsetof(ae_Params, inv_view_projection) == 0, "ae_Params.inv_view_projection: std140");
static_assert(__builtin_offsetof(ae_Params, view_pos) == 64, "ae_Params.view_pos: std140");
static_assert(__builtin_offsetof(ae_Params, layer) == 80, "ae_Params.layer: std140");
static_assert(__builtin_offsetof(ae_Params, mirage) == 96, "ae_Params.mirage: std140");
static_assert(__builtin_offsetof(ae_Params, look) == 112, "ae_Params.look: std140");
static_assert(__builtin_offsetof(ae_Params, grain) == 128, "ae_Params.grain: std140");
static_assert(__builtin_offsetof(ae_Params, eddies) == 144, "ae_Params.eddies: std140");
static_assert(__builtin_offsetof(ae_Params, texel) == 160, "ae_Params.texel: std140");
static_assert(__builtin_offsetof(ae_Params, view_projection) == 176, "ae_Params.view_projection: std140");
static_assert(__builtin_offsetof(ae_Params, air) == 240, "ae_Params.air: std140");

struct ae_hotair_in {
    float2 uv [[user(locn0)]];
};

struct ae_hotair_frag_out {
    float4 FragColor [[color(0)]];
};

static float4 ae3d_shaders_depth_camera_unproject(float4x4 inv_view_projection, float2 uv, float depth) {
    return (inv_view_projection * float4(float3(uv.x * 2.0 - 1.0, uv.y * 2.0 - 1.0, depth), 1.0));
}

static float3 ae3d_shaders_ssao_world_at(float4x4 inv_view_projection, float2 uv, float depth) {
    float4 world = ae3d_shaders_depth_camera_unproject(inv_view_projection, uv, depth);
    return world.xyz / world.w;
}

static float ae3d_shaders_hotair_layer_length(float from, float to, float span, float height) {
    float a = max(from, 0.0) / height;
    float b = max(to, 0.0) / height;
    if (abs(b - a) < 0.001) {
        return span * exp(0.0 - a);
    }
    return span * (exp(0.0 - a) - exp(0.0 - b)) / (b - a);
}

static float ae3d_shaders_composite_haze_hash(float2 p) {
    float3 a = fract(float3(p.x, p.y, p.x) * 0.1031);
    float3 b = a + float3(dot(a, a.yzx + float3(33.33)));
    return fract((b.x + b.y) * b.z);
}

static float ae3d_shaders_composite_haze_noise(float2 p) {
    float2 i = floor(p);
    float2 f0 = fract(p);
    float2 f = f0 * f0 * (float2(3.0) - f0 * 2.0);
    return mix(mix(ae3d_shaders_composite_haze_hash(i), ae3d_shaders_composite_haze_hash(i + float2(1.0, 0.0)), f.x), mix(ae3d_shaders_composite_haze_hash(i + float2(0.0, 1.0)), ae3d_shaders_composite_haze_hash(i + float2(1.0, 1.0)), f.x), f.y);
}

static float2 ae3d_shaders_hotair_eddy_ripple(float2 at, float reach, float lens, float largest, float pixel, float2 gone) {
    float least = lens * 0.8;
    float level_ = log2(reach / least);
    float top = floor(level_);
    float cells = exp2(top + 1.0);
    float rise = level_ - top;
    float octave = top;
    float2 sum = float2(0.0, 0.0);
    float weight = 0.0;
    int j = 0;
    while (j < 12) {
        float size = reach / cells;
        float far = size / (largest * 0.175);
        if (far > 2.6 && j > 0) {
            break;
        }
        float share = rise * exp(log2(size / lens) * -0.2079 - far * far);
        float2 q = (at + float2(gone.x + gone.y * 0.35 * cos(octave * 2.4), gone.y)) * cells + float2(octave * 37.17);
        float seen = clamp(1.0 / (cells * pixel) - 1.0, 0.0, 1.0);
        float2 n = float2(ae3d_shaders_composite_haze_noise(q), ae3d_shaders_composite_haze_noise(q + float2(17.3, 5.9))) - float2(0.5);
        sum = sum + n * (sqrt(share) * seen);
        weight = weight + share;
        cells = cells * 0.5;
        rise = 1.0;
        octave = octave - 1.0;
        j = j + 1;
    }
    return sum / sqrt(max(weight, 0.000001));
}

static float2 ae3d_shaders_hotair_air_ripple(float2 q, float finer) {
    float2 coarse = float2(ae3d_shaders_composite_haze_noise(q), ae3d_shaders_composite_haze_noise(q + float2(17.3, 5.9)));
    float2 p = q * 2.0 + float2(41.7, 23.1);
    float2 fine = float2(ae3d_shaders_composite_haze_noise(p), ae3d_shaders_composite_haze_noise(p + float2(17.3, 5.9)));
    return coarse * (1.0 - finer) + fine * finer - float2(0.5);
}

static bool ae3d_shaders_depth_camera_sky(float d) {
    if ((0.0) == 0.0) {
        return d <= 0.0;
    }
    return d >= 0.99999;
}

fragment ae_hotair_frag_out ae_hotair_fragment(
    ae_hotair_in ae_in [[stage_in]],
    constant ae_Params& ae_params [[buffer(0)]],
    texture2d<float> depth [[texture(0)]], sampler ae_smp_depth [[sampler(0)]]) {
    ae_hotair_frag_out ae_out;
    float2 uv = ae_in.uv;
    constant float4x4& inv_view_projection = ae_params.inv_view_projection;
    constant packed_float3& view_pos = ae_params.view_pos;
    constant float4& layer = ae_params.layer;
    constant float& mirage = ae_params.mirage;
    constant float4& look = ae_params.look;
    constant float4& grain = ae_params.grain;
    constant float4& eddies = ae_params.eddies;
    constant float2& texel = ae_params.texel;
    constant float4x4& view_projection = ae_params.view_projection;
    constant HotAir& air = ae_params.air;
    float d = depth.sample(ae_smp_depth, uv).x;
    float3 hit = ae3d_shaders_ssao_world_at(inv_view_projection, uv, max(d, 0.000001));
    float3 ray = hit - view_pos;
    float reach = min(length(ray), 4000.0);
    float3 dir = normalize(ray);
    float2 offset = float2(0.0, 0.0);
    float behind = reach * 0.5;
    if (layer.z > 0.0 || mirage > 0.0) {
        float start = view_pos.y - layer.x;
        float end = start + dir.y * reach;
        float hot = ae3d_shaders_hotair_layer_length(start, end, reach, layer.y);
        float2 angle = float2((uv.x * 2.0 - 1.0) * look.x + look.z, (1.0 - uv.y * 2.0) * look.y + look.w);
        float2 at = angle * grain.x;
        float graze = 0.0 - dir.y;
        float2 ripple = float2(0.0, 0.0);
        if (hot > layer.w || graze > 0.0 && graze < mirage * 1.3) {
            if (eddies.x > 0.0) {
                ripple = ae3d_shaders_hotair_eddy_ripple(angle, max(reach, 1.0), eddies.x, eddies.y, 2.0 * look.y * texel.y, float2(0.0 - eddies.z, 0.0 - eddies.w));
            } else {
                ripple = ae3d_shaders_hotair_air_ripple(float2(at.x * 0.5 - grain.w, at.y - grain.z), grain.y);
            }
        }
        float wander = layer.z * sqrt(max(hot - layer.w, 0.0) * 0.01) * 4.5;
        offset = float2(ripple.x * wander / (2.0 * look.x), ripple.y * wander / (2.0 * look.y));
        float low = layer.y * 0.1 + reach * look.y * texel.y;
        if (mirage > 0.0 && graze > 0.0 && graze < mirage * (1.0 + ripple.y * 0.6) && !ae3d_shaders_depth_camera_sky(d) && end < low) {
            float4 up = (view_projection * float4(float3(dir.x, graze, dir.z), 0.0));
            if (up.w > 0.0) {
                float2 seen = up.xy / up.w * 0.5 + float2(0.5);
                if (seen.y > 0.0 && seen.y < 1.0) {
                    float3 there = ae3d_shaders_ssao_world_at(inv_view_projection, seen, max(depth.sample(ae_smp_depth, seen).x, 0.000001));
                    if (length(there - view_pos) > reach) {
                        offset = offset + seen - uv;
                        behind = 0.0;
                    }
                }
            }
        }
    }
    int k = 0;
    while (k < 32) {
        int kk = k;
        k = k + 1;
        if (kk >= air.count) {
            break;
        }
        float4 box = air.box[kk];
        if (uv.x < box.x || uv.y < box.y || uv.x > box.z || uv.y > box.w) {
            continue;
        }
        float4 foot = air.foot[kk];
        float4 axis = air.axis[kk];
        float tall = max(length(axis.xyz), 0.0001);
        float3 u = axis.xyz / tall;
        float3 w = view_pos - foot.xyz;
        float slant = dot(dir, u);
        float t = (slant * dot(u, w) - dot(dir, w)) / max(1.0 - slant * slant, 0.0001);
        if (t <= 0.0 || t >= reach) {
            continue;
        }
        float along = (dot(u, w) + t * slant) / tall;
        if (along <= 0.0 || along >= 1.0) {
            continue;
        }
        float radius = foot.w * (1.0 + 0.6 * along);
        float3 aside = view_pos + dir * t - (foot.xyz + u * (along * tall));
        float across = length(aside) / max(radius, 0.0001);
        if (across >= 1.0) {
            continue;
        }
        float side = dot(aside, cross(dir, u)) < 0.0 ? 0.0 - across : across;
        float amount = axis.w * smoothstep(0.0, 0.08, along) * (1.0 - along) * (1.0 - across * across) * clamp((reach - t) / max(radius, 0.0001), 0.0, 1.0);
        float2 q = float2(side * 3.0 + air.drift[kk].y * 7.1, along * 7.0 - air.drift[kk].x) * 2.3;
        float2 n = float2(ae3d_shaders_composite_haze_noise(q), ae3d_shaders_composite_haze_noise(q + float2(17.3, 5.9))) - float2(0.5);
        offset = offset + n * (amount * radius / (t * look.x) * 0.5 * 0.18);
        behind = max(behind, t);
    }
    if (offset.x != 0.0 || offset.y != 0.0) {
        float3 there = ae3d_shaders_ssao_world_at(inv_view_projection, uv + offset, max(depth.sample(ae_smp_depth, (uv + offset)).x, 0.000001));
        if (length(there - view_pos) < behind) {
            offset = float2(0.0, 0.0);
        }
    }
    ae_out.FragColor = float4(float3(offset.x, offset.y, 0.0), 1.0);
    return ae_out;
}
