// glossy_gather: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;

struct ae_Params {
    float2 size;
    float2 depth_w;
    float white;
    float focal;
    float most;
    float fresh;
    float4x4 last_from_now;
};
static_assert(sizeof(ae_Params) == 96, "ae_Params: std140");
static_assert(__builtin_offsetof(ae_Params, size) == 0, "ae_Params.size: std140");
static_assert(__builtin_offsetof(ae_Params, depth_w) == 8, "ae_Params.depth_w: std140");
static_assert(__builtin_offsetof(ae_Params, white) == 16, "ae_Params.white: std140");
static_assert(__builtin_offsetof(ae_Params, focal) == 20, "ae_Params.focal: std140");
static_assert(__builtin_offsetof(ae_Params, most) == 24, "ae_Params.most: std140");
static_assert(__builtin_offsetof(ae_Params, fresh) == 28, "ae_Params.fresh: std140");
static_assert(__builtin_offsetof(ae_Params, last_from_now) == 32, "ae_Params.last_from_now: std140");

struct ae_glossy_gather_in {
    float2 uv [[user(locn0)]];
};

struct ae_glossy_gather_frag_out {
    float4 FragColor [[color(0)]];
};

static bool ae3d_shaders_depth_camera_sky(float d) {
    if ((0.0) == 0.0) {
        return d <= 0.0;
    }
    return d >= 0.99999;
}

static float ae3d_shaders_upscaletime_keep_state(float z, float frames, float own) {
    float base = exp2(floor(log2(z)));
    float rung = clamp(floor((z / base - 1.0) * 32.0), 0.0, 32.0 - 1.0);
    float kept = base * (1.0 + (rung * 32.0 + clamp(frames, 0.0, 31.0) + 0.25) / 1024.0);
    if (own > 0.5) {
        return 0.0 - kept;
    }
    return kept;
}

static float ae3d_shaders_upscaletime_view_z(float d, float2 depth_w) {
    if (ae3d_shaders_depth_camera_sky(d)) {
        return 30000.0;
    }
    return clamp(1.0 / max(abs(depth_w.x * d + depth_w.y), 0.0000001), 0.0001, 30000.0);
}

static float ae3d_shaders_glossy_share_of(texture2d<float> ends, sampler ae_smp_ends, texture2d<float> found, sampler ae_smp_found, float2 here, float2 last, float away, float z, float loose) {
    float sum = 0.0;
    float n = 0.0;
    float k = 0.0;
    while (k < 9.0) {
        float down = floor(k / 3.0);
        float2 at = here + float2((k - down * 3.0) * 2.0 - 2.0, down * 2.0 - 2.0);
        k = k + 1.0;
        if (at.x < 0.0 || at.y < 0.0 || at.x > last.x || at.y > last.y) {
            continue;
        }
        if (abs(found.read(uint2(int2(at)), 0).w - z) > loose) {
            continue;
        }
        sum = sum + away / (away + max(ends.read(uint2(int2(at)), 0).x, 0.0));
        n = n + 1.0;
    }
    return sum / max(n, 1.0);
}

static float ae3d_shaders_glossy_lobe_tangent(float rough) {
    float a = clamp(rough * rough, 0.0, 0.9);
    return 2.0 * a / (1.0 - a * a);
}

static float ae3d_shaders_glossy_print_of(float rough, float share, float focal) {
    return ae3d_shaders_glossy_lobe_tangent(rough) * (1.0 - share) * focal;
}

static float2 ae3d_shaders_signal_likely(float mean, float spread, float n) {
    float z2 = 1.96 * 1.96;
    float share = 1.0 / (1.0 + z2 / n);
    return float2((mean + z2 / (2.0 * n)) * share, 1.96 * share * sqrt(max(spread, 0.0) / n + z2 / (4.0 * n * n)));
}

static float3 ae3d_shaders_upscaletime_last_place(float4x4 last_from_now, float2 uv, float z) {
    float4 c = (last_from_now * float4(float3(uv.x * 2.0 - 1.0, uv.y * 2.0 - 1.0, z), 1.0));
    float w = max(c.w, 0.0000001);
    return float3(c.x / w * 0.5 + 0.5, c.y / w * 0.5 + 0.5, w);
}

static float ae3d_shaders_glossy_seen_at(float rough) {
    float smooth_ = 1.0 - clamp(rough, 0.0, 1.0);
    return smooth_ * (sqrt(smooth_) + rough);
}

static float3 ae3d_shaders_upscaletime_read_state(float kept) {
    float size = max(abs(kept), 0.00006);
    float base = exp2(floor(log2(size) + 0.0001));
    float bits = clamp(floor((size / base - 1.0) * 1024.0 + 0.5), 0.0, 1023.0);
    float rung = floor(bits / 32.0);
    float own = 0.0;
    if (kept < 0.0) {
        own = 1.0;
    }
    return float3(base * (1.0 + (rung + 0.5) / 32.0), bits - rung * 32.0, own);
}

static float ae3d_shaders_signal_unsure(float spread, float n) {
    float z2 = 1.96 * 1.96;
    float m = max(n, 1.0);
    return z2 * (max(spread, 0.0) + z2 / (4.0 * m)) / m;
}

fragment ae_glossy_gather_frag_out ae_glossy_gather_fragment(
    ae_glossy_gather_in ae_in [[stage_in]],
    constant ae_Params& ae_params [[buffer(0)]],
    texture2d<float> depth [[texture(0)]], sampler ae_smp_depth [[sampler(0)]],
    texture2d<float> found [[texture(1)]], sampler ae_smp_found [[sampler(1)]],
    texture2d<float> told [[texture(2)]], sampler ae_smp_told [[sampler(2)]],
    texture2d<float> ends [[texture(3)]], sampler ae_smp_ends [[sampler(3)]],
    texture2d<float> motion [[texture(4)]], sampler ae_smp_motion [[sampler(4)]],
    texture2d<float> history [[texture(5)]], sampler ae_smp_history [[sampler(5)]]) {
    ae_glossy_gather_frag_out ae_out;
    float2 uv = ae_in.uv;
    constant float2& size = ae_params.size;
    constant float2& depth_w = ae_params.depth_w;
    constant float& white = ae_params.white;
    constant float& focal = ae_params.focal;
    constant float& most = ae_params.most;
    constant float& fresh = ae_params.fresh;
    constant float4x4& last_from_now = ae_params.last_from_now;
    float2 last = size - float2(1.0, 1.0);
    float2 here = clamp(floor(uv * size), float2(0.0, 0.0), last);
    float d = depth.read(uint2(int2(here)), 0).x;
    if (ae3d_shaders_depth_camera_sky(d)) {
        ae_out.FragColor = float4(float3(0.0, 0.0, 0.0), ae3d_shaders_upscaletime_keep_state(30000.0, 0.0, 0.0));
        return ae_out;
    }
    float z = ae3d_shaders_upscaletime_view_z(d, depth_w);
    float slope = min(abs(dfdx(z)) + abs(dfdy(z)), z * 0.1);
    float4 own = found.read(uint2(int2(here)), 0);
    if (abs(own.w - z) > z * 0.0078125 + slope) {
        ae_out.FragColor = float4(float3(0.0, 0.0, 0.0), ae3d_shaders_upscaletime_keep_state(z, 0.0, 0.0));
        return ae_out;
    }
    float3 top = float3(white * 40.0, white * 40.0, white * 40.0);
    float3 now = min(own.rgb, top);
    float rough = told.read(uint2(int2(here)), 0).z;
    float3 off_axis = float3((here.x + 0.5 - size.x * 0.5) / focal, (here.y + 0.5 - size.y * 0.5) / focal, 1.0);
    float away = z * length(off_axis);
    float share = ae3d_shaders_glossy_share_of(ends, ae_smp_ends, found, ae_smp_found, here, last, away, z, z * 0.0625 + slope * 3.0);
    float wide = ae3d_shaders_glossy_print_of(rough, share, focal);
    float held_for = clamp(3.14159265 * wide * wide, 1.0, most);
    if (fresh > 0.5 || held_for <= 1.0) {
        ae_out.FragColor = float4(now, ae3d_shaders_upscaletime_keep_state(z, 1.0, 0.0));
        return ae_out;
    }
    float3 sum = float3(0.0, 0.0, 0.0);
    float3 squares = float3(0.0, 0.0, 0.0);
    float n = 0.0;
    float most_light = white;
    float y = -2.0;
    while (y <= 2.0) {
        float x = -2.0;
        while (x <= 2.0) {
            float2 at = here + float2(x, y);
            if (at.x >= 0.0 && at.y >= 0.0 && at.x <= last.x && at.y <= last.y) {
                float4 beside = found.read(uint2(int2(at)), 0);
                if (abs(beside.w - z) <= z * 0.0625 + slope * 3.0) {
                    float3 ray = min(beside.rgb, top);
                    sum = sum + ray;
                    squares = squares + ray * ray;
                    most_light = max(most_light, max(ray.x, max(ray.y, ray.z)));
                    n = n + 1.0;
                }
            }
            x = x + 1.0;
        }
        y = y + 1.0;
    }
    n = max(n, 1.0);
    float unit = 1.0 / most_light;
    float3 mean = sum * (unit / n);
    float3 varies = squares * (unit * unit / n) - mean * mean;
    float2 in_x = ae3d_shaders_signal_likely(mean.x, varies.x, n);
    float2 in_y = ae3d_shaders_signal_likely(mean.y, varies.y, n);
    float2 in_z = ae3d_shaders_signal_likely(mean.z, varies.z, n);
    float3 middle = float3(in_x.x, in_y.x, in_z.x);
    float3 reach = float3(in_x.y, in_y.y, in_z.y);
    float3 stood = ae3d_shaders_upscaletime_last_place(last_from_now, uv, d);
    float farther = (1.0 - ae3d_shaders_glossy_seen_at(rough) * (1.0 - share)) / z;
    float3 seen = ae3d_shaders_upscaletime_last_place(last_from_now, uv, (farther - depth_w.y) / depth_w.x);
    float2 own_at = uv - motion.read(uint2(int2(floor(uv * float2(float(motion.get_width()), float(motion.get_height()))))), 0).xy;
    float want = z * stood.z;
    float2 at_last = seen.xy;
    float shifted = length((at_last - stood.xy) * size);
    float loose = want * 0.03125 + slope * (1.0 + shifted);
    if (length((own_at - stood.xy) * size) > 1.0 && abs(ae3d_shaders_upscaletime_read_state(history.read(uint2(int2(here)), 0).w).x - z) <= z * 0.0625 + slope) {
        at_last = own_at;
        want = z;
        loose = want * 0.0625 + slope;
    }
    loose = min(loose, want * 0.25);
    float2 place = at_last * size - float2(0.5, 0.5);
    float2 base = floor(place);
    float2 part = place - base;
    float3 past = float3(0.0, 0.0, 0.0);
    float frames = 0.0;
    float got = 0.0;
    float j = 0.0;
    while (j < 4.0) {
        float down = floor(j * 0.5);
        float across = j - down * 2.0;
        j = j + 1.0;
        float2 q = base + float2(across, down);
        if (q.x < 0.0 || q.y < 0.0 || q.x > last.x || q.y > last.y) {
            continue;
        }
        float4 was = history.read(uint2(int2(q)), 0);
        float3 state = ae3d_shaders_upscaletime_read_state(was.w);
        if (state.y < 0.5 || abs(state.x - want) > loose) {
            continue;
        }
        float by = (1.0 - abs(across - part.x)) * (1.0 - abs(down - part.y));
        past = past + was.rgb * by;
        frames = frames + state.y * by;
        got = got + by;
    }
    if (got <= 0.01) {
        ae_out.FragColor = float4(now, ae3d_shaders_upscaletime_keep_state(z, 1.0, 0.0));
        return ae_out;
    }
    past = past * (1.0 / got);
    frames = frames / got;
    sum = past * frames;
    n = frames;
    float2 middle_at = floor(place + float2(0.5, 0.5));
    j = 0.0;
    while (j < 9.0) {
        float down = floor(j / 3.0);
        float across = j - down * 3.0;
        j = j + 1.0;
        if (across == 1.0 && down == 1.0) {
            continue;
        }
        float2 q = middle_at + float2(across * 2.0 - 2.0, down * 2.0 - 2.0);
        if (q.x < 0.0 || q.y < 0.0 || q.x > last.x || q.y > last.y) {
            continue;
        }
        float4 was = history.read(uint2(int2(q)), 0);
        float3 state = ae3d_shaders_upscaletime_read_state(was.w);
        if (state.y < 0.5 || abs(state.x - want) > loose + slope * 2.0) {
            continue;
        }
        sum = sum + was.rgb * state.y;
        n = n + state.y;
    }
    float3 said = sum * (unit / n);
    float3 wavers = float3(ae3d_shaders_signal_unsure(varies.x, n), ae3d_shaders_signal_unsure(varies.y, n), ae3d_shaders_signal_unsure(varies.z, n));
    reach = float3(sqrt(reach.x * reach.x + wavers.x), sqrt(reach.y * reach.y + wavers.y), sqrt(reach.z * reach.z + wavers.z));
    float3 held = clamp(said, middle - reach, middle + reach);
    float off = max(max(abs(said.x - held.x) / reach.x, abs(said.y - held.y) / reach.y), abs(said.z - held.z) / reach.z);
    float wrong = clamp(off, 0.0, 1.0);
    held = clamp(past + (held - said) * most_light, float3(0.0, 0.0, 0.0), top);
    held = held * (1.0 - wrong) + mean * (most_light * wrong);
    frames = min(frames * (1.0 - wrong), held_for - 1.0);
    float by = 1.0 / (frames + 1.0);
    ae_out.FragColor = float4(held * (1.0 - by) + now * by, ae3d_shaders_upscaletime_keep_state(z, clamp(floor(frames + 1.5), 1.0, most), 0.0));
    return ae_out;
}
