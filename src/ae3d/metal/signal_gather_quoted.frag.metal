// signal_gather: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;

struct ae_Params {
    float2 size;
    float2 depth_w;
    float fresh;
    char ae_pad0[12];
    float4x4 last_from_now;
    float most;
    char ae_pad1[12];
};
static_assert(sizeof(ae_Params) == 112, "ae_Params: std140");
static_assert(__builtin_offsetof(ae_Params, size) == 0, "ae_Params.size: std140");
static_assert(__builtin_offsetof(ae_Params, depth_w) == 8, "ae_Params.depth_w: std140");
static_assert(__builtin_offsetof(ae_Params, fresh) == 16, "ae_Params.fresh: std140");
static_assert(__builtin_offsetof(ae_Params, last_from_now) == 32, "ae_Params.last_from_now: std140");
static_assert(__builtin_offsetof(ae_Params, most) == 96, "ae_Params.most: std140");

struct ae_signal_gather_in {
    float2 uv [[user(locn0)]];
};

struct ae_signal_gather_frag_out {
    float4 FragColor [[color(0)]];
};

static bool ae3d_shaders_depth_camera_sky(float d) {
    if ((0.0) == 0.0) {
        return d <= 0.0;
    }
    return d >= 0.99999;
}

static float ae3d_shaders_upscaletime_view_z(float d, float2 depth_w) {
    if (ae3d_shaders_depth_camera_sky(d)) {
        return 30000.0;
    }
    return clamp(1.0 / max(abs(depth_w.x * d + depth_w.y), 0.0000001), 0.0001, 30000.0);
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

static float ae3d_shaders_signal_unsure(float spread, float n) {
    float z2 = 1.96 * 1.96;
    float m = max(n, 1.0);
    return z2 * (max(spread, 0.0) + z2 / (4.0 * m)) / m;
}

fragment ae_signal_gather_frag_out ae_signal_gather_fragment(
    ae_signal_gather_in ae_in [[stage_in]],
    constant ae_Params& ae_params [[buffer(0)]],
    texture2d<float> depth [[texture(0)]], sampler ae_smp_depth [[sampler(0)]],
    texture2d<float> raw [[texture(1)]], sampler ae_smp_raw [[sampler(1)]],
    texture2d<float> motion [[texture(2)]], sampler ae_smp_motion [[sampler(2)]],
    texture2d<float> history [[texture(3)]], sampler ae_smp_history [[sampler(3)]]) {
    ae_signal_gather_frag_out ae_out;
    float2 uv = ae_in.uv;
    constant float2& size = ae_params.size;
    constant float2& depth_w = ae_params.depth_w;
    constant float& fresh = ae_params.fresh;
    constant float4x4& last_from_now = ae_params.last_from_now;
    constant float& most = ae_params.most;
    float2 last = size - float2(1.0, 1.0);
    float2 here = clamp(floor(uv * size), float2(0.0, 0.0), last);
    float d = depth.read(uint2(int2(here)), 0).x;
    float z = ae3d_shaders_upscaletime_view_z(d, depth_w);
    float slope = min(abs(dfdx(z)) + abs(dfdy(z)), z * 0.1);
    if (ae3d_shaders_depth_camera_sky(d)) {
        ae_out.FragColor = float4(float3(0.0, 0.0, 0.0), ae3d_shaders_upscaletime_keep_state(30000.0, 0.0, 0.0));
        return ae_out;
    }
    float3 now = raw.read(uint2(int2(here)), 0).rgb;
    if (fresh > 0.5) {
        ae_out.FragColor = float4(now, ae3d_shaders_upscaletime_keep_state(z, 1.0, 0.0));
        return ae_out;
    }
    float3 sum = float3(0.0, 0.0, 0.0);
    float3 squares = float3(0.0, 0.0, 0.0);
    float n = 0.0;
    float y = -2.0;
    while (y <= 2.0) {
        float x = -2.0;
        while (x <= 2.0) {
            float2 at = here + float2(x, y);
            if (at.x >= 0.0 && at.y >= 0.0 && at.x <= last.x && at.y <= last.y) {
                float4 beside = raw.read(uint2(int2(at)), 0);
                if (abs(ae3d_shaders_upscaletime_read_state(beside.w).x - z) <= z * 0.0625 + slope * 3.0) {
                    sum = sum + beside.rgb;
                    squares = squares + beside.rgb * beside.rgb;
                    n = n + 1.0;
                }
            }
            x = x + 1.0;
        }
        y = y + 1.0;
    }
    if (n < 1.0) {
        sum = now;
        squares = now * now;
        n = 1.0;
    }
    float3 mean = sum * (1.0 / n);
    float3 wide = squares * (1.0 / n) - mean * mean;
    float2 in_x = ae3d_shaders_signal_likely(mean.x, wide.x, n);
    float2 in_y = ae3d_shaders_signal_likely(mean.y, wide.y, n);
    float2 in_z = ae3d_shaders_signal_likely(mean.z, wide.z, n);
    float3 middle = float3(in_x.x, in_y.x, in_z.x);
    float3 reach = float3(in_x.y, in_y.y, in_z.y);
    float3 stood = ae3d_shaders_upscaletime_last_place(last_from_now, uv, d);
    float2 still_at = stood.xy;
    float2 own_at = uv - motion.read(uint2(int2(floor(uv * float2(float(motion.get_width()), float(motion.get_height()))))), 0).xy;
    float first = 0.0;
    if (length((own_at - still_at) * size) > 1.0) {
        first = 1.0;
    }
    float same = 1.0;
    if (abs(ae3d_shaders_upscaletime_read_state(history.read(uint2(int2(here)), 0).w).x - z) > z * 0.0625 + slope) {
        same = 0.0;
    }
    float3 past = float3(0.0, 0.0, 0.0);
    float frames = 0.0;
    float found = 0.0;
    float2 place = float2(0.0, 0.0);
    float far = 0.0;
    float near = 0.0;
    float k = 0.0;
    while (k < 2.0) {
        float own = abs(first - k);
        k = k + 1.0;
        if (found > 0.01 || own > 0.5 && same < 0.5) {
            continue;
        }
        float2 at = still_at;
        float want = z * stood.z;
        float loose = want * 0.03125 + slope;
        if (own > 0.5) {
            at = own_at;
            want = z;
            loose = want * 0.0625 + slope;
        }
        place = at * size - float2(0.5, 0.5);
        float2 base = floor(place);
        float2 part = place - base;
        far = want;
        near = loose + slope * 2.0;
        past = float3(0.0, 0.0, 0.0);
        frames = 0.0;
        found = 0.0;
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
            float share = (1.0 - abs(across - part.x)) * (1.0 - abs(down - part.y));
            past = past + was.rgb * share;
            frames = frames + state.y * share;
            found = found + share;
        }
    }
    if (found <= 0.01) {
        ae_out.FragColor = float4(now, ae3d_shaders_upscaletime_keep_state(z, 1.0, 0.0));
        return ae_out;
    }
    past = past * (1.0 / found);
    frames = frames / found;
    sum = past * frames;
    n = frames;
    float2 middle_at = floor(place + float2(0.5, 0.5));
    float j = 0.0;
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
        if (state.y < 0.5 || abs(state.x - far) > near) {
            continue;
        }
        sum = sum + was.rgb * state.y;
        n = n + state.y;
    }
    float3 said = sum * (1.0 / n);
    float3 wavers = float3(ae3d_shaders_signal_unsure(wide.x, n), ae3d_shaders_signal_unsure(wide.y, n), ae3d_shaders_signal_unsure(wide.z, n));
    reach = float3(sqrt(reach.x * reach.x + wavers.x), sqrt(reach.y * reach.y + wavers.y), sqrt(reach.z * reach.z + wavers.z));
    float3 held = clamp(said, middle - reach, middle + reach);
    float off = max(max(abs(said.x - held.x) / reach.x, abs(said.y - held.y) / reach.y), abs(said.z - held.z) / reach.z);
    float wrong = clamp(off, 0.0, 1.0);
    held = clamp(past + held - said, float3(0.0, 0.0, 0.0), float3(1.0, 1.0, 1.0));
    held = held * (1.0 - wrong) + mean * wrong;
    frames = frames * (1.0 - wrong);
    float share = 1.0 / (frames + 1.0);
    ae_out.FragColor = float4(held * (1.0 - share) + now * share, ae3d_shaders_upscaletime_keep_state(z, min(floor(frames + 1.5), most), 0.0));
    return ae_out;
}
