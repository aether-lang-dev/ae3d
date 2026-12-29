// upscale_time: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;

struct ae_Params {
    float2 nudge;
    float2 scene_size;
    float2 frame_size;
    float exposure;
    char ae_pad0[4];
    float2 depth_w;
    char ae_pad1[8];
    float4x4 last_from_now;
    float fresh;
    float usual;
    char ae_pad2[8];
};
static_assert(sizeof(ae_Params) == 128, "ae_Params: std140");
static_assert(__builtin_offsetof(ae_Params, nudge) == 0, "ae_Params.nudge: std140");
static_assert(__builtin_offsetof(ae_Params, scene_size) == 8, "ae_Params.scene_size: std140");
static_assert(__builtin_offsetof(ae_Params, frame_size) == 16, "ae_Params.frame_size: std140");
static_assert(__builtin_offsetof(ae_Params, exposure) == 24, "ae_Params.exposure: std140");
static_assert(__builtin_offsetof(ae_Params, depth_w) == 32, "ae_Params.depth_w: std140");
static_assert(__builtin_offsetof(ae_Params, last_from_now) == 48, "ae_Params.last_from_now: std140");
static_assert(__builtin_offsetof(ae_Params, fresh) == 112, "ae_Params.fresh: std140");
static_assert(__builtin_offsetof(ae_Params, usual) == 116, "ae_Params.usual: std140");

struct ae_upscale_time_in {
    float2 uv [[user(locn0)]];
};

struct ae_upscale_time_frag_out {
    float4 FragColor [[color(0)]];
};

static float3 ae3d_shaders_taa_to_ycocg(float3 c) {
    return float3(dot(c, float3(0.25, 0.5, 0.25)), dot(c, float3(0.5, 0.0, -0.5)), dot(c, float3(-0.25, 0.5, -0.25)));
}

static float3 ae3d_shaders_taa_fold(float3 c, float exposure) {
    return c / (1.0 + dot(c * exposure, float3(0.2126, 0.7152, 0.0722)));
}

static float ae3d_shaders_upscale_lobe_weight(float d) {
    if (d < 1.0) {
        return (1.5 * d - 2.5) * d * d + 1.0;
    }
    if (d < 2.0) {
        return ((-0.5 * d + 2.5) * d - 4.0) * d + 2.0;
    }
    return 0.0;
}

static bool ae3d_shaders_depth_camera_behind(float d, float surface, float tolerance) {
    if ((0.0) == 0.0) {
        return d < surface - tolerance;
    }
    return d > surface + tolerance;
}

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

static float3 ae3d_shaders_upscaletime_last_place(float4x4 last_from_now, float2 uv, float z) {
    float4 c = (last_from_now * float4(float3(uv.x * 2.0 - 1.0, uv.y * 2.0 - 1.0, z), 1.0));
    float w = max(c.w, 0.0000001);
    return float3(c.x / w * 0.5 + 0.5, c.y / w * 0.5 + 0.5, w);
}

static float3 ae3d_shaders_taa_unfold(float3 c, float exposure) {
    return c / max(1.0 - dot(c * exposure, float3(0.2126, 0.7152, 0.0722)), 0.0001);
}

static float3 ae3d_shaders_taa_from_ycocg(float3 c) {
    return float3(c.x + c.y - c.z, c.x + c.z, c.x - c.y - c.z);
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

static float3 ae3d_shaders_upscaletime_cubic_read(texture2d<float> history, sampler ae_smp_history, float2 at, float2 size) {
    float2 t1 = floor(at - float2(0.5, 0.5)) + float2(0.5, 0.5);
    float2 f = at - t1;
    float2 w0 = f * (float2(-0.5, -0.5) + f * (float2(1.0, 1.0) - f * 0.5));
    float2 w1 = float2(1.0, 1.0) + f * f * (float2(-2.5, -2.5) + f * 1.5);
    float2 w2 = f * (float2(0.5, 0.5) + f * (float2(2.0, 2.0) - f * 1.5));
    float2 w3 = f * f * (float2(-0.5, -0.5) + f * 0.5);
    float2 w12 = w1 + w2;
    float2 px = float2(1.0 / size.x, 1.0 / size.y);
    float2 t0 = (t1 - float2(1.0, 1.0)) * px;
    float2 t3 = (t1 + float2(2.0, 2.0)) * px;
    float2 t12 = float2((t1.x + w2.x / w12.x) * px.x, (t1.y + w2.y / w12.y) * px.y);
    float k_up = w12.x * w0.y;
    float k_left = w0.x * w12.y;
    float k_mid = w12.x * w12.y;
    float k_right = w3.x * w12.y;
    float k_down = w12.x * w3.y;
    float3 cubic = history.sample(ae_smp_history, float2(t12.x, t0.y)).rgb * k_up + history.sample(ae_smp_history, float2(t0.x, t12.y)).rgb * k_left + history.sample(ae_smp_history, t12).rgb * k_mid + history.sample(ae_smp_history, float2(t3.x, t12.y)).rgb * k_right + history.sample(ae_smp_history, float2(t12.x, t3.y)).rgb * k_down;
    return max(cubic * (1.0 / (k_up + k_left + k_mid + k_right + k_down)), float3(0.0, 0.0, 0.0));
}

static float3 ae3d_shaders_taa_clip_toward(float3 p, float3 low, float3 high) {
    float3 middle = (low + high) * 0.5;
    float3 half_ = max((high - low) * 0.5, float3(0.00001, 0.00001, 0.00001));
    float3 off = p - middle;
    float out_ = max(abs(off.x) / half_.x, max(abs(off.y) / half_.y, abs(off.z) / half_.z));
    if (out_ > 1.0) {
        return middle + off * (1.0 / out_);
    }
    return p;
}

fragment ae_upscale_time_frag_out ae_upscale_time_fragment(
    ae_upscale_time_in ae_in [[stage_in]],
    constant ae_Params& ae_params [[buffer(0)]],
    texture2d<float> screen [[texture(0)]], sampler ae_smp_screen [[sampler(0)]],
    texture2d<float> depth [[texture(1)]], sampler ae_smp_depth [[sampler(1)]],
    texture2d<float> velocity [[texture(2)]], sampler ae_smp_velocity [[sampler(2)]],
    texture2d<float> history [[texture(3)]], sampler ae_smp_history [[sampler(3)]]) {
    ae_upscale_time_frag_out ae_out;
    float2 uv = ae_in.uv;
    constant float2& nudge = ae_params.nudge;
    constant float2& scene_size = ae_params.scene_size;
    constant float2& frame_size = ae_params.frame_size;
    constant float& exposure = ae_params.exposure;
    constant float2& depth_w = ae_params.depth_w;
    constant float4x4& last_from_now = ae_params.last_from_now;
    constant float& fresh = ae_params.fresh;
    constant float& usual = ae_params.usual;
    float2 aside = float2(nudge.x / scene_size.x, nudge.y / scene_size.y);
    float2 here = uv * scene_size + nudge;
    float2 first = floor(here);
    float2 edge = scene_size - float2(1.0, 1.0);
    float2 scale = float2(frame_size.x / scene_size.x, frame_size.y / scene_size.y);
    float front = (0.0);
    float2 front_at = clamp(first, float2(0.0, 0.0), edge);
    float3 low = float3(1000000.0, 1000000.0, 1000000.0);
    float3 high = float3(-1000000.0, -1000000.0, -1000000.0);
    float3 sum = float3(0.0, 0.0, 0.0);
    float3 squares = float3(0.0, 0.0, 0.0);
    float3 made = float3(0.0, 0.0, 0.0);
    float total = 0.0;
    float closest = 1000000.0;
    float y = -1.0;
    while (y <= 1.0) {
        float x = -1.0;
        while (x <= 1.0) {
            float2 at = first + float2(x, y);
            float2 off = at + float2(0.5, 0.5) - here;
            float2 texel = clamp(at, float2(0.0, 0.0), edge);
            float3 c = ae3d_shaders_taa_to_ycocg(ae3d_shaders_taa_fold(screen.read(uint2(int2(texel)), 0).rgb, exposure));
            float w = ae3d_shaders_upscale_lobe_weight(abs(off.x)) * ae3d_shaders_upscale_lobe_weight(abs(off.y));
            made = made + c * w;
            total = total + w;
            low = min(low, c);
            high = max(high, c);
            sum = sum + c;
            squares = squares + c * c;
            float span = length(off * scale);
            closest = min(closest, span * span);
            float d = depth.read(uint2(int2(texel)), 0).x;
            if (ae3d_shaders_depth_camera_behind(front, d, 0.0)) {
                front = d;
                front_at = texel;
            }
            x = x + 1.0;
        }
        y = y + 1.0;
    }
    float3 now = min(max(made * (1.0 / total), low), high);
    float knows = max(exp(-2.0 * closest), 0.000001);
    float z = ae3d_shaders_upscaletime_view_z(front, depth_w);
    float2 moved = velocity.read(uint2(int2(front_at)), 0).xy;
    float2 front_uv = float2((front_at.x + 0.5) / scene_size.x, (front_at.y + 0.5) / scene_size.y);
    float3 stood = ae3d_shaders_upscaletime_last_place(last_from_now, front_uv, front);
    float apart = length((front_uv - aside - stood.xy - moved) * scene_size);
    float own = 0.0;
    if (apart * 15.0 > 1.0 + length(moved * scene_size) * 15.0 / 1024.0) {
        own = 1.0;
    }
    float2 before = uv - moved;
    if (fresh > 0.5 || before.x < 0.0 || before.x > 1.0 || before.y < 0.0 || before.y > 1.0) {
        ae_out.FragColor = float4(max(ae3d_shaders_taa_unfold(ae3d_shaders_taa_from_ycocg(now), exposure), float3(0.0, 0.0, 0.0)), ae3d_shaders_upscaletime_keep_state(z, 1.0, own));
        return ae_out;
    }
    float2 old_at = clamp(floor(before * frame_size), float2(0.0, 0.0), frame_size - float2(1.0, 1.0));
    float old_state = history.read(uint2(int2(old_at)), 0).w;
    float3 old = ae3d_shaders_upscaletime_read_state(old_state);
    float could = min(z, clamp(z * stood.z, 0.0001, 30000.0));
    float nearer = clamp((could - old.x) / could * 32.0 - 1.0, 0.0, 1.0);
    float parted = 0.0;
    if (nearer > 0.0) {
        parted = 1.0;
        if (old.z < 0.5) {
            parted = 0.0;
            if (abs(depth_w.x) > 0.000000001) {
                float3 seen = ae3d_shaders_upscaletime_last_place(last_from_now, uv + aside, (1.0 / old.x - depth_w.y) / depth_w.x);
                parted = length((seen.xy - before) * scene_size);
            }
        }
    }
    float frames = old.y * (1.0 - nearer * clamp(parted, 0.0, 1.0));
    float3 past = ae3d_shaders_taa_to_ycocg(ae3d_shaders_taa_fold(ae3d_shaders_upscaletime_cubic_read(history, ae_smp_history, before * frame_size, frame_size), exposure));
    float3 mean = sum * (1.0 / 9.0);
    float3 spread = max(squares * (1.0 / 9.0) - mean * mean, float3(0.0, 0.0, 0.0));
    float3 sigma = float3(sqrt(spread.x), sqrt(spread.y), sqrt(spread.z));
    float3 reach = sigma * (3.0 - 2.0 * clamp(length(moved * frame_size), 0.0, 1.0));
    float3 held = ae3d_shaders_taa_clip_toward(past, max(low, mean - reach), min(high, mean + reach));
    float gone = abs(past.x - held.x) / (sigma.x + 0.04);
    float weight = clamp(knows / (knows + frames * usual) + clamp(gone * 0.18, 0.0, 0.65), 0.0, 1.0);
    float state = ae3d_shaders_upscaletime_keep_state(z, min(floor(frames + 1.5), 31.0), own);
    if (nearer >= 1.0 && old.z < 0.5 && parted * 15.0 < 1.0 && length(float2(past.x - held.x, past.y - held.y)) + abs(past.z - held.z) > 0.0001) {
        float2 limit = frame_size - float2(1.0, 1.0);
        float2 wide = scale * 2.0;
        float farther = abs(old_state) * (1.0 + 2.0 / 32.0);
        float left = abs(history.read(uint2(int2(clamp(old_at - float2(wide.x, 0.0), float2(0.0, 0.0), limit))), 0).w);
        float right = abs(history.read(uint2(int2(clamp(old_at + float2(wide.x, 0.0), float2(0.0, 0.0), limit))), 0).w);
        float up = abs(history.read(uint2(int2(clamp(old_at - float2(0.0, wide.y), float2(0.0, 0.0), limit))), 0).w);
        float down = abs(history.read(uint2(int2(clamp(old_at + float2(0.0, wide.y), float2(0.0, 0.0), limit))), 0).w);
        if (min(left, right) > farther || min(up, down) > farther) {
            held = past;
            frames = min(old.y, 15.0);
            weight = clamp(knows / (knows + frames * usual), 0.0, 1.0);
            state = ae3d_shaders_upscaletime_keep_state(old.x, frames + 1.0, 0.0);
        }
    }
    ae_out.FragColor = float4(max(ae3d_shaders_taa_unfold(ae3d_shaders_taa_from_ycocg(mix(held, now, weight)), exposure), float3(0.0, 0.0, 0.0)), state);
    return ae_out;
}
