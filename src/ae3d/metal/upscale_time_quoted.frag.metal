// upscale_time: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;

struct ae_Params {
    float2 scene_size;
    float2 frame_size;
    float2 nudge;
    float fresh;
    float exposure;
    float usual;
    char ae_pad0[4];
    float2 depth_w;
    float4x4 last_from_now;
    float learned;
    char ae_pad1[12];
};
static_assert(sizeof(ae_Params) == 128, "ae_Params: std140");
static_assert(__builtin_offsetof(ae_Params, scene_size) == 0, "ae_Params.scene_size: std140");
static_assert(__builtin_offsetof(ae_Params, frame_size) == 8, "ae_Params.frame_size: std140");
static_assert(__builtin_offsetof(ae_Params, nudge) == 16, "ae_Params.nudge: std140");
static_assert(__builtin_offsetof(ae_Params, fresh) == 24, "ae_Params.fresh: std140");
static_assert(__builtin_offsetof(ae_Params, exposure) == 28, "ae_Params.exposure: std140");
static_assert(__builtin_offsetof(ae_Params, usual) == 32, "ae_Params.usual: std140");
static_assert(__builtin_offsetof(ae_Params, depth_w) == 40, "ae_Params.depth_w: std140");
static_assert(__builtin_offsetof(ae_Params, last_from_now) == 48, "ae_Params.last_from_now: std140");
static_assert(__builtin_offsetof(ae_Params, learned) == 112, "ae_Params.learned: std140");

struct Told {
    float3 curve;
    float3 near;
    float3 past;
    float3 held;
    float knows;
    float frames;
    float lost;
    float filled;
    float z;
    float own;
    float stays;
    float4 a;
    float4 b;
    float4 c;
    float4 d;
};

struct Sixteen {
    float4 a;
    float4 b;
    float4 c;
    float4 d;
};

struct ae_upscale_time_in {
    float4 ae_frag_coord [[position]];
    float2 uv [[user(locn0)]];
};

struct ae_upscale_time_frag_out {
    float4 FragColor [[color(0)]];
};

static float3 ae3d_shaders_taa_to_ycocg(float3 c) {
    return float3(dot(c, float3(0.25, 0.5, 0.25)), dot(c, float3(0.5, 0.0, -0.5)), dot(c, float3(-0.25, 0.5, -0.25)));
}

static float3 ae3d_shaders_taa_fold(float3 c, constant float& exposure) {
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

static bool ae3d_shaders_depth_camera_sky(float d) {
    if ((0.0) == 0.0) {
        return d <= 0.0;
    }
    return d >= 0.99999;
}

static float ae3d_shaders_upscaletime_view_z(float d, constant float2& depth_w) {
    if (ae3d_shaders_depth_camera_sky(d)) {
        return 30000.0;
    }
    return clamp(1.0 / max(abs(depth_w.x * d + depth_w.y), 0.0000001), 0.0001, 30000.0);
}

static bool ae3d_shaders_depth_camera_behind(float d, float surface, float tolerance) {
    if ((0.0) == 0.0) {
        return d < surface - tolerance;
    }
    return d > surface + tolerance;
}

static float3 ae3d_shaders_upscaletime_last_place(float2 uv, float z, constant float4x4& last_from_now) {
    float4 c = (last_from_now * float4(float3(uv.x * 2.0 - 1.0, uv.y * 2.0 - 1.0, z), 1.0));
    float w = max(c.w, 0.0000001);
    return float3(c.x / w * 0.5 + 0.5, c.y / w * 0.5 + 0.5, w);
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

static float ae3d_shaders_upscaletime_frames_kept(float2 at) {
    float2 t = at + float2(0.5, 0.5);
    t = t - floor(t);
    float x = 4.0 * t.x * (1.0 - t.x);
    float y = 4.0 * t.y * (1.0 - t.y);
    return 1.0 / max(x * x + y * y, 1.0 / 31.0);
}

static float3 ae3d_shaders_upscaletime_cubic_read(float2 at, texture2d<float> history, sampler ae_smp_history, constant float2& frame_size) {
    float2 t1 = floor(at - float2(0.5, 0.5)) + float2(0.5, 0.5);
    float2 f = at - t1;
    float2 w0 = f * (float2(-0.5, -0.5) + f * (float2(1.0, 1.0) - f * 0.5));
    float2 w1 = float2(1.0, 1.0) + f * f * (float2(-2.5, -2.5) + f * 1.5);
    float2 w2 = f * (float2(0.5, 0.5) + f * (float2(2.0, 2.0) - f * 1.5));
    float2 w3 = f * f * (float2(-0.5, -0.5) + f * 0.5);
    float2 w12 = w1 + w2;
    float2 px = float2(1.0 / frame_size.x, 1.0 / frame_size.y);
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

static float ae3d_shaders_upscaletime_brightness(float2 at, texture2d<float> history, sampler ae_smp_history, constant float& exposure) {
    float3 c = ae3d_shaders_taa_fold(history.sample(ae_smp_history, at).rgb, exposure);
    return c.x * 0.25 + c.y * 0.5 + c.z * 0.25;
}

static Told ae3d_shaders_upscaletime_told(float2 uv, texture2d<float> screen, sampler ae_smp_screen, texture2d<float> depth, sampler ae_smp_depth, texture2d<float> velocity, sampler ae_smp_velocity, texture2d<float> history, sampler ae_smp_history, constant float2& scene_size, constant float2& frame_size, constant float2& nudge, constant float& fresh, constant float& exposure, constant float& usual, constant float2& depth_w, constant float4x4& last_from_now) {
    float2 aside = float2(nudge.x / scene_size.x, nudge.y / scene_size.y);
    float2 here = uv * scene_size + nudge;
    float2 first = floor(here);
    float2 edge = scene_size - float2(1.0, 1.0);
    float2 scale = float2(frame_size.x / scene_size.x, frame_size.y / scene_size.y);
    float4 none4 = float4(float3(0.0, 0.0, 0.0), 0.0);
    float front = (0.0);
    float2 front_at = clamp(first, float2(0.0, 0.0), edge);
    float back = 0.0;
    float3 low = float3(1000000.0, 1000000.0, 1000000.0);
    float3 high = float3(-1000000.0, -1000000.0, -1000000.0);
    float3 sum = float3(0.0, 0.0, 0.0);
    float knows = 0.0;
    float3 made = float3(0.0, 0.0, 0.0);
    float total = 0.0;
    float area = 0.0;
    float area_of = 0.0;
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
            float span = length(off * scale);
            float near = exp(-3.0 * span * span);
            sum = sum + c * near;
            knows = knows + near;
            float wide = exp(0.0 - off.x * off.x - off.y * off.y);
            area = area + c.x * wide;
            area_of = area_of + wide;
            float d = depth.read(uint2(int2(texel)), 0).x;
            back = max(back, ae3d_shaders_upscaletime_view_z(d, depth_w));
            if (ae3d_shaders_depth_camera_behind(front, d, 0.0)) {
                front = d;
                front_at = texel;
            }
            x = x + 1.0;
        }
        y = y + 1.0;
    }
    float3 curve = min(max(made * (1.0 / total), low), high);
    knows = max(knows, 0.000001);
    float3 mean = sum * (1.0 / knows);
    float z = ae3d_shaders_upscaletime_view_z(front, depth_w);
    float2 moved = velocity.read(uint2(int2(front_at)), 0).xy;
    float2 front_uv = float2((front_at.x + 0.5) / scene_size.x, (front_at.y + 0.5) / scene_size.y);
    float3 stood = ae3d_shaders_upscaletime_last_place(front_uv, front, last_from_now);
    float apart = length((front_uv - aside - stood.xy - moved) * scene_size);
    float own = 0.0;
    if (apart * 15.0 > 1.0 + length(moved * scene_size) * 15.0 / 1024.0) {
        own = 1.0;
    }
    float2 before = uv - moved;
    if (fresh > 0.5 || before.x < 0.0 || before.x > 1.0 || before.y < 0.0 || before.y > 1.0) {
        return Told{curve, mean, curve, curve, knows, 0.0, 0.0, 0.0, z, own, 0.0, none4, none4, none4, none4};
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
                float3 seen = ae3d_shaders_upscaletime_last_place(uv + aside, (1.0 / old.x - depth_w.y) / depth_w.x, last_from_now);
                parted = length((seen.xy - before) * scene_size);
            }
        }
    }
    float kept = ae3d_shaders_upscaletime_frames_kept(before * frame_size);
    float frames = min(old.y * (1.0 - nearer * clamp(parted, 0.0, 1.0)), kept);
    float3 past = ae3d_shaders_taa_to_ycocg(ae3d_shaders_taa_fold(ae3d_shaders_upscaletime_cubic_read(before * frame_size, history, ae_smp_history, frame_size), exposure));
    float3 held = ae3d_shaders_taa_clip_toward(past, low, high);
    float stays = 1.0;
    if (nearer >= 1.0 && old.z < 0.5 && parted * 15.0 < 1.0 && length(float2(past.x - held.x, past.y - held.y)) + abs(past.z - held.z) > 0.0001) {
        float2 limit = frame_size - float2(1.0, 1.0);
        float2 beside = scale * 2.0;
        float farther = abs(old_state) * (1.0 + 2.0 / 32.0);
        float left = abs(history.read(uint2(int2(clamp(old_at - float2(beside.x, 0.0), float2(0.0, 0.0), limit))), 0).w);
        float right = abs(history.read(uint2(int2(clamp(old_at + float2(beside.x, 0.0), float2(0.0, 0.0), limit))), 0).w);
        float up = abs(history.read(uint2(int2(clamp(old_at - float2(0.0, beside.y), float2(0.0, 0.0), limit))), 0).w);
        float down = abs(history.read(uint2(int2(clamp(old_at + float2(0.0, beside.y), float2(0.0, 0.0), limit))), 0).w);
        if (min(left, right) > farther || min(up, down) > farther) {
            held = past;
            frames = min(old.y, 15.0);
            z = old.x;
            own = 0.0;
            stays = 2.0;
        }
    }
    float filled = clamp(frames / (4.0 * scale.x * scale.y), 0.0, 1.0);
    float wx = 0.7 / scene_size.x;
    float wy = 0.7 / scene_size.y;
    float was = ae3d_shaders_upscaletime_brightness(before + float2(wx, wy), history, ae_smp_history, exposure) + ae3d_shaders_upscaletime_brightness(before + float2(wx, 0.0 - wy), history, ae_smp_history, exposure) + ae3d_shaders_upscaletime_brightness(before + float2(0.0 - wx, wy), history, ae_smp_history, exposure) + ae3d_shaders_upscaletime_brightness(before + float2(0.0 - wx, 0.0 - wy), history, ae_smp_history, exposure);
    float changed = was * 0.25 - area / area_of;
    float range = high.x - low.x;
    float room = range + 0.02;
    return Told{curve, mean, past, held, knows, frames, clamp((31.0 - 1.0 - kept) / (31.0 - 1.0), 0.0, 1.0), filled, z, own, stays, float4(float3(1.0 / (1.0 + frames), old.y / 31.0, 1.0 / kept * 0.5), filled), float4(float3(min(knows / usual, 4.0) * 0.25, 1.0 / (scale.x * scale.y), min(length(moved * frame_size), 16.0) * 0.0625), own), float4(float3(range, min(length(float2(past.x - held.x, past.y - held.y)) + abs(past.z - held.z), room * 2.0) / (room * 2.0), clamp((past.x - curve.x) / room, -1.0, 1.0)), clamp((mean.x - curve.x) / room, -1.0, 1.0)), float4(float3(abs(held.x - curve.x), nearer, clamp(back / z - 1.0, 0.0, 1.0)), clamp(changed / room, -1.0, 1.0))};
}

static float4 ae3d_neural_leak(float4 v, float slope) {
    float4 t = v * slope;
    return float4(max(v.xyz, t.xyz), max(v.w, t.w));
}

static Sixteen ae3d_neural_leak16(Sixteen x, float slope) {
    return Sixteen{ae3d_neural_leak(x.a, slope), ae3d_neural_leak(x.b, slope), ae3d_neural_leak(x.c, slope), ae3d_neural_leak(x.d, slope)};
}

static float4x4 ae3d_neural_block(int at, const device float4* weights) {
    return float4x4(weights[at], weights[(at + 1)], weights[(at + 2)], weights[(at + 3)]);
}

static float4 ae3d_neural_row16(int at, int bias, int ins, Sixteen x, const device float4* weights) {
    float4 s = weights[bias] + (ae3d_neural_block(at, weights) * x.a);
    if (ins > 1) {
        s = s + (ae3d_neural_block(at + 4, weights) * x.b);
    }
    if (ins > 2) {
        s = s + (ae3d_neural_block(at + 8, weights) * x.c);
    }
    if (ins > 3) {
        s = s + (ae3d_neural_block(at + 12, weights) * x.d);
    }
    return s;
}

static Sixteen ae3d_neural_dense16(int at, int ins, int outs, Sixteen x, const device float4* weights) {
    int bias = at + ins * outs * 4;
    float4 a = ae3d_neural_row16(at, bias, ins, x, weights);
    float4 b = float4(0.0);
    if (outs > 1) {
        b = ae3d_neural_row16(at + ins * 4, bias + 1, ins, x, weights);
    }
    float4 c = float4(0.0);
    if (outs > 2) {
        c = ae3d_neural_row16(at + ins * 8, bias + 2, ins, x, weights);
    }
    float4 d = float4(0.0);
    if (outs > 3) {
        d = ae3d_neural_row16(at + ins * 12, bias + 3, ins, x, weights);
    }
    return Sixteen{a, b, c, d};
}

static Sixteen ae3d_neural_through16(int at, int ins, int hidden, int outs, float slope, Sixteen x, const device float4* weights) {
    Sixteen h = ae3d_neural_leak16(ae3d_neural_dense16(at, ins, 4, x, weights), slope);
    int p = at + 4 * (4 * ins + 1);
    int k = 1;
    while (k < 8) {
        if (k >= hidden) {
            break;
        }
        h = ae3d_neural_leak16(ae3d_neural_dense16(p, 4, 4, h, weights), slope);
        p = p + 68;
        k = k + 1;
    }
    return ae3d_neural_dense16(p, 4, outs, h, weights);
}

static Sixteen ae3d_neural_sixteen(float4 a, float4 b, float4 c, float4 d) {
    return Sixteen{a, b, c, d};
}

static float3 ae3d_shaders_taa_unfold(float3 c, constant float& exposure) {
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

static float ae3d_shaders_upscaletime_shifted(float share, float shift) {
    float odds = share * exp(clamp(shift, -6.0, 6.0));
    return odds / (1.0 - share + odds);
}

static float4 ae3d_shaders_upscaletime_settled(Told t, float4 say, constant float& usual, constant float& exposure) {
    if (t.stays < 0.5) {
        return float4(max(ae3d_shaders_taa_unfold(ae3d_shaders_taa_from_ycocg(t.curve), exposure), float3(0.0, 0.0, 0.0)), ae3d_shaders_upscaletime_keep_state(t.z, 1.0, t.own));
    }
    float filled = clamp(t.filled + say.y, 0.0, 1.0);
    float3 now = mix(t.curve, t.near, filled);
    float knows = usual * (1.0 - filled) + t.knows * filled;
    float weight = ae3d_shaders_upscaletime_shifted(knows / (knows + t.frames * usual), say.x);
    float3 held = mix(t.held, t.past, clamp(say.z, 0.0, 1.0));
    float frames = min(knows * (1.0 - weight) / max(weight * usual, 0.00000000000001), t.frames + 1.0);
    return float4(max(ae3d_shaders_taa_unfold(ae3d_shaders_taa_from_ycocg(mix(held, now, weight)), exposure), float3(0.0, 0.0, 0.0)), ae3d_shaders_upscaletime_keep_state(t.z, min(floor(frames + 1.5), 31.0), t.own));
}

static float ae3d_shaders_upscaletime_quad_mean(float x, float4 ae_frag_coord) {
    float2 at = ae_frag_coord.xy;
    float2 toward = float2(0.5, 0.5) - (floor(at) - floor(at * 0.5) * 2.0);
    float across = x + dfdx(x) * toward.x;
    return across + dfdy(across) * toward.y;
}

fragment ae_upscale_time_frag_out ae_upscale_time_fragment(
    ae_upscale_time_in ae_in [[stage_in]],
    constant ae_Params& ae_params [[buffer(0)]],
    texture2d<float> screen [[texture(0)]], sampler ae_smp_screen [[sampler(0)]],
    texture2d<float> depth [[texture(1)]], sampler ae_smp_depth [[sampler(1)]],
    texture2d<float> velocity [[texture(2)]], sampler ae_smp_velocity [[sampler(2)]],
    texture2d<float> history [[texture(3)]], sampler ae_smp_history [[sampler(3)]],
    const device float4* weights [[buffer(1)]]) {
    ae_upscale_time_frag_out ae_out;
    float4 ae_frag_coord = ae_in.ae_frag_coord;
    float2 uv = ae_in.uv;
    constant float2& scene_size = ae_params.scene_size;
    constant float2& frame_size = ae_params.frame_size;
    constant float2& nudge = ae_params.nudge;
    constant float& fresh = ae_params.fresh;
    constant float& exposure = ae_params.exposure;
    constant float& usual = ae_params.usual;
    constant float2& depth_w = ae_params.depth_w;
    constant float4x4& last_from_now = ae_params.last_from_now;
    constant float& learned = ae_params.learned;
    Told t = ae3d_shaders_upscaletime_told(uv, screen, ae_smp_screen, depth, ae_smp_depth, velocity, ae_smp_velocity, history, ae_smp_history, scene_size, frame_size, nudge, fresh, exposure, usual, depth_w, last_from_now);
    float4 say = float4(float3(0.0, 0.0, 0.0), 0.0);
    if (learned > 0.5 && t.stays == 1.0 && t.lost > 0.0) {
        Sixteen y = ae3d_neural_through16(0, 4, 2, 1, 0.0, ae3d_neural_sixteen(t.a, t.b, t.c, t.d), weights);
        say = float4(float3(y.a.x * t.lost, y.a.y * t.lost, y.a.z * t.lost), 0.0);
    }
    ae_out.FragColor = ae3d_shaders_upscaletime_settled(t, float4(float3(ae3d_shaders_upscaletime_quad_mean(say.x, ae_frag_coord), ae3d_shaders_upscaletime_quad_mean(say.y, ae_frag_coord), ae3d_shaders_upscaletime_quad_mean(say.z, ae_frag_coord)), 0.0), usual, exposure);
    return ae_out;
}
