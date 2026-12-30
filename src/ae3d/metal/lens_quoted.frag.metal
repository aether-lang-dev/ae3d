// lens: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;
static inline float ae_mod(float x, float y) { return x - y * floor(x / y); }

struct ae_Params {
    float2 pane;
    char ae_pad0[8];
    float4 look;
    float4 dust;
    packed_float3 sun_light;
    char ae_pad1[4];
    packed_float3 sun;
    char ae_pad2[4];
};
static_assert(sizeof(ae_Params) == 80, "ae_Params: std140");
static_assert(__builtin_offsetof(ae_Params, pane) == 0, "ae_Params.pane: std140");
static_assert(__builtin_offsetof(ae_Params, look) == 16, "ae_Params.look: std140");
static_assert(__builtin_offsetof(ae_Params, dust) == 32, "ae_Params.dust: std140");
static_assert(__builtin_offsetof(ae_Params, sun_light) == 48, "ae_Params.sun_light: std140");
static_assert(__builtin_offsetof(ae_Params, sun) == 64, "ae_Params.sun: std140");

struct DropHere {
    float2 off;
    float radius;
    float steep;
    float share;
};

struct ae_lens_in {
    float2 uv [[user(locn0)]];
};

struct ae_lens_frag_out {
    float4 FragColor [[color(0)]];
};

static float4 ae3d_shaders_pane_drop_word(texture2d<float> drops, sampler ae_smp_drops, float at) {
    return drops.read(uint2(int2(float2(ae_mod(at, 256.0) + 0.5, floor(at / 256.0) + 0.5))), 0);
}

static float ae3d_shaders_pane_word(float low, float high) {
    return floor(low * 255.0 + 0.5) + 256.0 * floor(high * 255.0 + 0.5);
}

static DropHere ae3d_shaders_pane_drop_over(texture2d<float> drops, sampler ae_smp_drops, float2 uv, float across) {
    float2 p = float2(uv.x * across, uv.y);
    float2 off = float2(0.0, 0.0);
    float radius = 0.0;
    float steep = 0.87;
    float share = 1.0;
    float top = 0.0;
    float cell = 12288.0 + 4.0 * (min(floor(uv.y * 54.0), 53.0) * 96.0 + min(floor(uv.x * 96.0), 95.0));
    float4 two = float4(0.0);
    float k = 0.0;
    while (k < 8.0) {
        float one = 0.0;
        if (ae_mod(k, 2.0) < 0.5) {
            two = ae3d_shaders_pane_drop_word(drops, ae_smp_drops, cell + k * 0.5);
            one = ae3d_shaders_pane_word(two.x, two.y);
        } else {
            one = ae3d_shaders_pane_word(two.z, two.w);
        }
        if (one < 0.5) {
            break;
        }
        k = k + 1.0;
        float from = (one - 1.0) * 3.0;
        float4 place = ae3d_shaders_pane_drop_word(drops, ae_smp_drops, from);
        float4 size = ae3d_shaders_pane_drop_word(drops, ae_smp_drops, from + 1.0);
        float broad = ae3d_shaders_pane_word(size.x, size.y) * (0.5 / 65535.0);
        float reach = ae3d_shaders_pane_word(size.z, size.w) * (0.5 / 65535.0);
        float2 rel = p - float2((ae3d_shaders_pane_word(place.x, place.y) * (1.25 / 65535.0) - 0.125) * across, ae3d_shaders_pane_word(place.z, place.w) * (1.25 / 65535.0) - 0.125);
        if (broad <= 0.0 || dot(rel, rel) > reach * reach * 2.09) {
            continue;
        }
        float4 way = ae3d_shaders_pane_drop_word(drops, ae_smp_drops, from + 2.0);
        float heading = ae3d_shaders_pane_word(way.x, way.y) * (6.2831853 / 65536.0);
        float wx = cos(heading);
        float wy = sin(heading);
        float along = (rel.x * wx + rel.y * wy) / reach;
        float beside = (rel.y * wx - rel.x * wy) / (broad * (1.0 + 0.35 * along * (1.0 - broad / reach)));
        float round2 = max(along * along + beside * beside, 0.000001);
        float lobes = (fract(way.w * 37.0) * 2.0 - 1.0) * along * beside * 2.0 / round2 + (fract(way.w * 91.0) * 2.0 - 1.0) * along * (along * along - 3.0 * beside * beside) / (round2 * sqrt(round2));
        float told = floor(way.z * 255.0 + 0.5);
        bool running = told > 127.5;
        float stays = running ? (told - 128.0) / 127.0 : 1.0;
        float uneven = 1.0 + 0.26 * lobes * stays;
        float r2 = round2 * uneven;
        if (r2 < 1.0 && (1.0 - r2) * broad * stays > top) {
            top = (1.0 - r2) * broad * stays;
            off = float2(along * wx - beside * wy, along * wy + beside * wx) * sqrt(uneven);
            radius = broad;
            share = stays;
            float leans = running ? 1.0 : told / 127.0;
            steep = 0.87 + 0.1 * leans * along;
        }
    }
    return DropHere{off, radius, steep, share};
}

static float ae3d_shaders_pane_drop_bend(float lean) {
    return lean * (0.36 + 0.2 * lean * lean);
}

static float ae3d_shaders_composite_haze_hash(float2 p) {
    float3 a = fract(float3(p.x, p.y, p.x) * 0.1031);
    float3 b = a + float3(dot(a, a.yzx + float3(33.33)));
    return fract((b.x + b.y) * b.z);
}

static float2 ae3d_shaders_pane_grit(float2 p) {
    float2 id = floor(p + float2((p.x + p.y) * 0.3660254));
    float2 a = p - id + float2((id.x + id.y) * 0.2113249);
    float step_x = a.x > a.y ? 1.0 : 0.0;
    float2 next = float2(step_x, 1.0 - step_x);
    float2 b = a - next + float2(0.2113249);
    float2 c = a - float2(0.5773503);
    float na = ae3d_shaders_composite_haze_hash(id) * 6.2831853;
    float nb = ae3d_shaders_composite_haze_hash(id + next) * 6.2831853;
    float nc = ae3d_shaders_composite_haze_hash(id + float2(1.0)) * 6.2831853;
    float wa = max(0.5 - dot(a, a), 0.0);
    float wb = max(0.5 - dot(b, b), 0.0);
    float wc = max(0.5 - dot(c, c), 0.0);
    float2 sum = float2(cos(na) * a.x + sin(na) * a.y, cos(na) * a.y - sin(na) * a.x) * (wa * wa * wa * wa) + float2(cos(nb) * b.x + sin(nb) * b.y, cos(nb) * b.y - sin(nb) * b.x) * (wb * wb * wb * wb) + float2(cos(nc) * c.x + sin(nc) * c.y, cos(nc) * c.y - sin(nc) * c.x) * (wc * wc * wc * wc);
    return clamp(float2(0.5) + sum * 49.5, float2(0.0), float2(1.0));
}

static float4 ae3d_shaders_pane_smooth_read(texture2d<float> tex, sampler ae_smp_tex, float2 uv) {
    float2 size = float2(float(tex.get_width()), float(tex.get_height()));
    float2 at = uv * size - float2(0.5);
    float2 f = fract(at);
    float2 base = floor(at);
    float2 g = float2(1.0) - f;
    float2 w0 = g * g * g / 6.0;
    float2 w3 = f * f * f / 6.0;
    float2 w1 = float2(0.6666667) - f * f * (float2(1.0) - f * 0.5);
    float2 w2 = float2(1.0) - w0 - w1 - w3;
    float2 low = w0 + w1;
    float2 high = w2 + w3;
    float2 near = (base - float2(0.5) + w1 / low) / size;
    float2 past = (base + float2(1.5) + w3 / high) / size;
    return (tex.sample(ae_smp_tex, near) * low.x + tex.sample(ae_smp_tex, float2(past.x, near.y)) * high.x) * low.y + (tex.sample(ae_smp_tex, float2(near.x, past.y)) * low.x + tex.sample(ae_smp_tex, past) * high.x) * high.y;
}

static float ae3d_shaders_pane_ramp(float x, float apart) {
    if (x >= apart) {
        return x;
    }
    if (x <= -apart) {
        return 0.0;
    }
    return (x + apart) * (x + apart) / (4.0 * apart);
}

static bool ae3d_shaders_depth_camera_sky(float d) {
    if ((0.0) == 0.0) {
        return d <= 0.0;
    }
    return d >= 0.99999;
}

fragment ae_lens_frag_out ae_lens_fragment(
    ae_lens_in ae_in [[stage_in]],
    constant ae_Params& ae_params [[buffer(0)]],
    texture2d<float> drops [[texture(0)]], sampler ae_smp_drops [[sampler(0)]],
    texture2d<float> marks [[texture(1)]], sampler ae_smp_marks [[sampler(1)]],
    texture2d<float> far [[texture(2)]], sampler ae_smp_far [[sampler(2)]],
    texture2d<float> near [[texture(3)]], sampler ae_smp_near [[sampler(3)]],
    texture2d<float> depth [[texture(4)]], sampler ae_smp_depth [[sampler(4)]]) {
    ae_lens_frag_out ae_out;
    float2 uv = ae_in.uv;
    constant float2& pane = ae_params.pane;
    constant float4& look = ae_params.look;
    constant float4& dust = ae_params.dust;
    constant packed_float3& sun_light = ae_params.sun_light;
    constant packed_float3& sun = ae_params.sun;
    float2 p = float2(uv.x * pane.x, uv.y);
    DropHere here = ae3d_shaders_pane_drop_over(drops, ae_smp_drops, uv, pane.x);
    float2 out_ = here.off;
    float radius = here.radius;
    float steep = here.steep;
    float share = here.share;
    float4 mark = marks.sample(ae_smp_marks, uv);
    float3 light = float3(0.0, 0.0, 0.0);
    float kept = 1.0;
    if (mark.x > 0.0) {
        float veil = mark.x * 0.3;
        light = far.sample(ae_smp_far, uv).rgb * veil;
        kept = 1.0 - veil;
    }
    if (radius > 0.0) {
        float r = length(out_);
        float lean = r * steep;
        float turn = ae3d_shaders_pane_drop_bend(lean) / max(r, 0.0001);
        float2 seen = clamp(uv - float2(out_.x * turn / (2.0 * look.x), out_.y * turn / (2.0 * look.y)), float2(0.004), float2(0.996));
        float shrunk = 0.45 / (look.y * radius);
        float down = clamp(log2(shrunk * 0.25) * 0.5, 0.0, 1.0);
        float3 behind = mix(near.sample(ae_smp_near, seen).rgb, far.sample(ae_smp_far, seen).rgb, down);
        float facing = sqrt(max(1.0 - lean * lean, 0.0));
        float through = 0.98 * (1.0 - pow(1.0 - facing, 5.0));
        float cover = share * (1.0 - smoothstep(max(1.0 - (1.5 * pane.y + dust.w) / radius, 0.0), 1.0, r));
        light = light * (1.0 - cover) + behind * (through * cover);
        kept = kept * (1.0 - cover);
    }
    if (mark.y > 0.0) {
        float own = floor(mark.z * 255.0 + 0.5);
        float2 coarse = ae3d_shaders_pane_grit(float2(p.x * 0.8776 - p.y * 0.4794, p.x * 0.4794 + p.y * 0.8776) * 70.0 + float2(3.7 + own * 5.31, 11.1 + own * 3.17));
        float2 fine = ae3d_shaders_pane_grit(float2(-0.3233 * p.x - 0.9463 * p.y, 0.9463 * p.x - 0.3233 * p.y) * 190.0 + float2(27.3 + own * 2.73, 8.9 + own * 7.19));
        float2 patch_ = ae3d_shaders_pane_grit(float2(p.x * 0.4536 - p.y * 0.8912, p.x * 0.8912 + p.y * 0.4536) * 7.0 + float2(5.3 + own * 4.57, 2.1 + own * 6.83));
        float seen_coarse = exp(-(dust.w * dust.w * 4900.0));
        float seen_fine = exp(-(dust.w * dust.w * 36100.0));
        float seen_patch = exp(-(dust.w * dust.w * 49.0));
        float2 ragged = (coarse - float2(0.5)) * (0.016 * seen_coarse) + (fine - float2(0.5)) * (0.004 * seen_fine);
        float held_dirt = ae3d_shaders_pane_smooth_read(marks, ae_smp_marks, uv + float2(ragged.x / pane.x, ragged.y)).y;
        float grains = 2.0 * held_dirt - 0.5 + (coarse.x - 0.5) * (0.35 * seen_coarse) + (fine.x - 0.5) * (0.25 * seen_fine) + (patch_.x - 0.5) * (0.4 * seen_patch);
        float lost = 0.175 * (1.0 - seen_coarse) + 0.125 * (1.0 - seen_fine) + 0.2 * (1.0 - seen_patch);
        float thick = clamp(held_dirt * 0.35 + 0.65 * (ae3d_shaders_pane_ramp(grains, lost) - ae3d_shaders_pane_ramp(grains - 1.0, lost)), 0.0, 1.0);
        float3 scattered = ae3d_shaders_pane_smooth_read(far, ae_smp_far, uv).rgb * 0.3;
        if (sun_light.x + sun_light.y + sun_light.z > 0.0) {
            float2 at = float2(look.z, look.w);
            float open = 0.0;
            if (ae3d_shaders_depth_camera_sky(depth.sample(ae_smp_depth, at).x)) {
                open = open + 0.4;
            }
            if (ae3d_shaders_depth_camera_sky(depth.sample(ae_smp_depth, (at + float2(0.006, 0.0))).x)) {
                open = open + 0.15;
            }
            if (ae3d_shaders_depth_camera_sky(depth.sample(ae_smp_depth, (at - float2(0.006, 0.0))).x)) {
                open = open + 0.15;
            }
            if (ae3d_shaders_depth_camera_sky(depth.sample(ae_smp_depth, (at + float2(0.0, 0.01))).x)) {
                open = open + 0.15;
            }
            if (ae3d_shaders_depth_camera_sky(depth.sample(ae_smp_depth, (at - float2(0.0, 0.01))).x)) {
                open = open + 0.15;
            }
            float3 ray = normalize(float3((uv.x * 2.0 - 1.0) * look.x, (1.0 - uv.y * 2.0) * look.y, 1.0));
            float phase = 0.0286479 / pow(max(1.64 - 1.6 * dot(ray, sun), 0.0001), 1.5);
            scattered = scattered + sun_light * (phase * open);
        }
        light = light * (1.0 - thick) + scattered * dust.xyz * thick;
        kept = kept * (1.0 - thick);
    }
    ae_out.FragColor = float4(light, kept);
    return ae_out;
}
