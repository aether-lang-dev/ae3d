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
    return fract(sin(dot(p, float2(127.1, 311.7))) * 43758.5453);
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

static float ae3d_shaders_composite_haze_noise(float2 p) {
    float2 i = floor(p);
    float2 f0 = fract(p);
    float2 f = f0 * f0 * (float2(3.0) - f0 * 2.0);
    return mix(mix(ae3d_shaders_composite_haze_hash(i), ae3d_shaders_composite_haze_hash(i + float2(1.0, 0.0)), f.x), mix(ae3d_shaders_composite_haze_hash(i + float2(0.0, 1.0)), ae3d_shaders_composite_haze_hash(i + float2(1.0, 1.0)), f.x), f.y);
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
        float grain = ae3d_shaders_composite_haze_noise(p * 70.0) * 0.6 + ae3d_shaders_composite_haze_noise(float2(p.x * 0.8 - p.y * 0.6, p.x * 0.6 + p.y * 0.8) * 170.0) * 0.4;
        float smear = ae3d_shaders_composite_haze_noise(p * float2(6.0, 9.0) + float2(5.3));
        float thick = clamp(mark.y * 0.35 + 0.65 * clamp(2.0 * mark.y - 1.0 + grain * 0.6 + smear * 0.4, 0.0, 1.0), 0.0, 1.0);
        float3 scattered = far.sample(ae_smp_far, uv).rgb * 0.3;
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
