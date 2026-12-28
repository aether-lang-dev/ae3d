// lens: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;
static inline float ae_mod(float x, float y) { return x - y * floor(x / y); }

struct LensDrops {
    float4 at[255];
    float4 way[255];
    float4 cells[240];
};
static_assert(sizeof(LensDrops) == 12000, "LensDrops: std140");
static_assert(__builtin_offsetof(LensDrops, at) == 0, "LensDrops.at: std140");
static_assert(__builtin_offsetof(LensDrops, way) == 4080, "LensDrops.way: std140");
static_assert(__builtin_offsetof(LensDrops, cells) == 8160, "LensDrops.cells: std140");

struct ae_Params {
    float4 pane;
    LensDrops drops;
    float4 look;
    float4 dust;
    packed_float3 sun_light;
    char ae_pad0[4];
    packed_float3 sun;
    char ae_pad1[4];
};
static_assert(sizeof(ae_Params) == 12080, "ae_Params: std140");
static_assert(__builtin_offsetof(ae_Params, pane) == 0, "ae_Params.pane: std140");
static_assert(__builtin_offsetof(ae_Params, drops) == 16, "ae_Params.drops: std140");
static_assert(__builtin_offsetof(ae_Params, look) == 12016, "ae_Params.look: std140");
static_assert(__builtin_offsetof(ae_Params, dust) == 12032, "ae_Params.dust: std140");
static_assert(__builtin_offsetof(ae_Params, sun_light) == 12048, "ae_Params.sun_light: std140");
static_assert(__builtin_offsetof(ae_Params, sun) == 12064, "ae_Params.sun: std140");

struct Bead {
    float2 out_;
    float radius;
};

struct ae_lens_in {
    float2 uv [[user(locn0)]];
};

struct ae_lens_frag_out {
    float4 FragColor [[color(0)]];
};

static float ae3d_shaders_composite_haze_hash(float2 p) {
    float3 a = fract(float3(p.x, p.y, p.x) * 0.1031);
    float3 b = a + float3(dot(a, a.yzx + float3(33.33)));
    return fract((b.x + b.y) * b.z);
}

static Bead ae3d_shaders_pane_bead_at(texture2d<float> marks, sampler ae_smp_marks, float2 p, float cell, float wide, float salt) {
    float2 id = floor(p / cell);
    float a = ae3d_shaders_composite_haze_hash(id + float2(salt));
    float b = ae3d_shaders_composite_haze_hash(id + float2(salt + 31.7));
    float c = ae3d_shaders_composite_haze_hash(id + float2(salt + 73.1));
    float2 centre = (id + float2(0.5) + float2(a - 0.5, b - 0.5) * 0.35) * cell;
    float water = marks.sample(ae_smp_marks, float2(centre.x / wide, centre.y)).x;
    float radius = cell * 0.4 * sqrt(clamp((water - c) * 3.0, 0.0, 1.0)) * (0.55 + 0.45 * a);
    float2 rel = p - centre;
    if (radius <= 0.0 || dot(rel, rel) >= radius * radius) {
        return Bead{float2(0.0, 0.0), 0.0};
    }
    return Bead{rel / radius, radius};
}

static float ae3d_shaders_pane_drop_bend(float lean) {
    return lean * (0.36 + 0.2 * lean * lean);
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
    texture2d<float> marks [[texture(0)]], sampler ae_smp_marks [[sampler(0)]],
    texture2d<float> near [[texture(1)]], sampler ae_smp_near [[sampler(1)]],
    texture2d<float> far [[texture(2)]], sampler ae_smp_far [[sampler(2)]],
    texture2d<float> depth [[texture(3)]], sampler ae_smp_depth [[sampler(3)]]) {
    ae_lens_frag_out ae_out;
    float2 uv = ae_in.uv;
    constant float4& pane = ae_params.pane;
    constant LensDrops& drops = ae_params.drops;
    constant float4& look = ae_params.look;
    constant float4& dust = ae_params.dust;
    constant packed_float3& sun_light = ae_params.sun_light;
    constant packed_float3& sun = ae_params.sun;
    float2 p = float2(uv.x * pane.x, uv.y);
    float2 out_ = float2(0.0, 0.0);
    float radius = 0.0;
    float steep = 0.8;
    float top = 0.0;
    float cx = min(floor(uv.x * 40.0), 39.0);
    float cy = min(floor(uv.y * 24.0), 23.0);
    float cell = cy * 40.0 + cx;
    float held = drops.cells[int(floor(cell * 0.25))][int(ae_mod(cell, 4.0))];
    int k = 0;
    while (k < 3) {
        k = k + 1;
        float one = ae_mod(held, 256.0);
        if (one < 0.5) {
            break;
        }
        held = floor(held / 256.0);
        float4 d = drops.at[int(one) - 1];
        float4 w = drops.way[int(one) - 1];
        float2 rel = p - d.xy;
        float along = (rel.x * w.x + rel.y * w.y) / d.w;
        float beside = (rel.y * w.x - rel.x * w.y) / (d.z * (1.0 + 0.35 * along * (1.0 - d.z / d.w)));
        float r2 = along * along + beside * beside;
        if (r2 < 1.0 && (1.0 - r2) * d.z > top) {
            top = (1.0 - r2) * d.z;
            out_ = float2(along * w.x - beside * w.y, along * w.y + beside * w.x);
            radius = d.z;
            steep = w.z;
        }
    }
    float4 mark = marks.sample(ae_smp_marks, uv);
    if (radius <= 0.0 && mark.x > 0.0) {
        Bead big = ae3d_shaders_pane_bead_at(marks, ae_smp_marks, p, pane.z, pane.x, 3.0);
        out_ = big.out_;
        radius = big.radius;
        if (radius <= 0.0) {
            Bead small = ae3d_shaders_pane_bead_at(marks, ae_smp_marks, p, pane.w, pane.x, 11.0);
            out_ = small.out_;
            radius = small.radius;
        }
    }
    float3 light = float3(0.0, 0.0, 0.0);
    float kept = 1.0;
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
        float cover = 1.0 - smoothstep(max(1.0 - (1.5 * pane.y + dust.w) / radius, 0.0), 1.0, r);
        light = behind * (through * cover);
        kept = 1.0 - cover;
    }
    if (mark.y > 0.0) {
        float2 coarse = ae3d_shaders_pane_grit(float2(p.x * 0.8776 - p.y * 0.4794, p.x * 0.4794 + p.y * 0.8776) * 70.0 + float2(3.7, 11.1));
        float2 fine = ae3d_shaders_pane_grit(float2(-0.3233 * p.x - 0.9463 * p.y, 0.9463 * p.x - 0.3233 * p.y) * 190.0 + float2(27.3, 8.9));
        float2 patch_ = ae3d_shaders_pane_grit(float2(p.x * 0.4536 - p.y * 0.8912, p.x * 0.8912 + p.y * 0.4536) * 7.0 + float2(5.3, 2.1));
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
