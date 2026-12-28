// taa: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;

struct ae_Params {
    float2 screen_size;
    float blend;
    float exposure;
};
static_assert(sizeof(ae_Params) == 16, "ae_Params: std140");
static_assert(__builtin_offsetof(ae_Params, screen_size) == 0, "ae_Params.screen_size: std140");
static_assert(__builtin_offsetof(ae_Params, blend) == 8, "ae_Params.blend: std140");
static_assert(__builtin_offsetof(ae_Params, exposure) == 12, "ae_Params.exposure: std140");

struct ae_taa_in {
    float2 uv [[user(locn0)]];
};

struct ae_taa_frag_out {
    float4 FragColor [[color(0)]];
};

static float3 ae3d_shaders_taa_to_ycocg(float3 c) {
    return float3(dot(c, float3(0.25, 0.5, 0.25)), dot(c, float3(0.5, 0.0, -0.5)), dot(c, float3(-0.25, 0.5, -0.25)));
}

static float3 ae3d_shaders_taa_fold(float3 c, float exposure) {
    return c / (1.0 + dot(c * exposure, float3(0.2126, 0.7152, 0.0722)));
}

static float ae3d_shaders_taa_shown(float3 c, float exposure) {
    return ae3d_shaders_taa_to_ycocg(ae3d_shaders_taa_fold(c, exposure)).x;
}

static float ae3d_shaders_taa_change(float a, float b) {
    return abs(a - b) / max(a, max(b, 0.0001));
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

static float3 ae3d_shaders_taa_unfold(float3 c, float exposure) {
    return c / max(1.0 - dot(c * exposure, float3(0.2126, 0.7152, 0.0722)), 0.0001);
}

static float3 ae3d_shaders_taa_from_ycocg(float3 c) {
    return float3(c.x + c.y - c.z, c.x + c.z, c.x - c.y - c.z);
}

fragment ae_taa_frag_out ae_taa_fragment(
    ae_taa_in ae_in [[stage_in]],
    constant ae_Params& ae_params [[buffer(0)]],
    texture2d<float> screen [[texture(0)]], sampler ae_smp_screen [[sampler(0)]],
    texture2d<float> velocity [[texture(1)]], sampler ae_smp_velocity [[sampler(1)]],
    texture2d<float> history [[texture(2)]], sampler ae_smp_history [[sampler(2)]]) {
    ae_taa_frag_out ae_out;
    float2 uv = ae_in.uv;
    constant float2& screen_size = ae_params.screen_size;
    constant float& blend = ae_params.blend;
    constant float& exposure = ae_params.exposure;
    float2 px = float2(1.0 / screen_size.x, 1.0 / screen_size.y);
    float3 current = screen.sample(ae_smp_screen, uv).rgb;
    if (blend >= 0.999) {
        ae_out.FragColor = float4(current, 0.0);
        return ae_out;
    }
    float2 prev_uv = uv - velocity.sample(ae_smp_velocity, uv).xy;
    if (prev_uv.x < 0.0 || prev_uv.x > 1.0 || prev_uv.y < 0.0 || prev_uv.y > 1.0) {
        ae_out.FragColor = float4(current, 0.0);
        return ae_out;
    }
    float2 at = prev_uv * screen_size;
    float2 t1 = floor(at - float2(0.5, 0.5)) + float2(0.5, 0.5);
    float2 f = at - t1;
    float2 w0 = f * (float2(-0.5, -0.5) + f * (float2(1.0, 1.0) - f * 0.5));
    float2 w1 = float2(1.0, 1.0) + f * f * (float2(-2.5, -2.5) + f * 1.5);
    float2 w2 = f * (float2(0.5, 0.5) + f * (float2(2.0, 2.0) - f * 1.5));
    float2 w3 = f * f * (float2(-0.5, -0.5) + f * 0.5);
    float2 w12 = w1 + w2;
    float2 t0 = (t1 - float2(1.0, 1.0)) * px;
    float2 t3 = (t1 + float2(2.0, 2.0)) * px;
    float2 t12 = float2((t1.x + w2.x / w12.x) * px.x, (t1.y + w2.y / w12.y) * px.y);
    float k_up = w12.x * w0.y;
    float k_left = w0.x * w12.y;
    float k_mid = w12.x * w12.y;
    float k_right = w3.x * w12.y;
    float k_down = w12.x * w3.y;
    float3 cubic = history.sample(ae_smp_history, float2(t12.x, t0.y)).rgb * k_up + history.sample(ae_smp_history, float2(t0.x, t12.y)).rgb * k_left + history.sample(ae_smp_history, t12).rgb * k_mid + history.sample(ae_smp_history, float2(t3.x, t12.y)).rgb * k_right + history.sample(ae_smp_history, float2(t12.x, t3.y)).rgb * k_down;
    float3 read = max(cubic * (1.0 / (k_up + k_left + k_mid + k_right + k_down)), float3(0.0, 0.0, 0.0));
    float3 past = ae3d_shaders_taa_to_ycocg(ae3d_shaders_taa_fold(read, exposure));
    float3 now = ae3d_shaders_taa_to_ycocg(ae3d_shaders_taa_fold(current, exposure));
    float3 low = now;
    float3 high = now;
    float3 sum = now;
    float3 squares = now * now;
    float unlike_low = 1000.0;
    float unlike_high = -1000.0;
    float up_left = 0.0;
    float up_right = 0.0;
    float down_left = 0.0;
    float down_right = 0.0;
    float left = 0.0;
    float right = 0.0;
    float up = 0.0;
    float down = 0.0;
    float y = -1.0;
    while (y <= 1.0) {
        float x = -1.0;
        while (x <= 1.0) {
            if (x != 0.0 || y != 0.0) {
                float3 c = ae3d_shaders_taa_to_ycocg(ae3d_shaders_taa_fold(screen.sample(ae_smp_screen, (uv + float2(x, y) * px)).rgb, exposure));
                low = min(low, c);
                high = max(high, c);
                sum = sum + c;
                squares = squares + c * c;
                if (y == 0.0 && x < 0.0) {
                    left = c.x;
                }
                if (y == 0.0 && x > 0.0) {
                    right = c.x;
                }
                if (x == 0.0 && y < 0.0) {
                    up = c.x;
                }
                if (x == 0.0 && y > 0.0) {
                    down = c.x;
                }
                if (abs(c.x - now.x) <= 0.05 * max(c.x, now.x)) {
                    if (x <= 0.0 && y <= 0.0) {
                        up_left = up_left + 1.0;
                    }
                    if (x >= 0.0 && y <= 0.0) {
                        up_right = up_right + 1.0;
                    }
                    if (x <= 0.0 && y >= 0.0) {
                        down_left = down_left + 1.0;
                    }
                    if (x >= 0.0 && y >= 0.0) {
                        down_right = down_right + 1.0;
                    }
                } else {
                    unlike_low = min(unlike_low, c.x);
                    unlike_high = max(unlike_high, c.x);
                }
            }
            x = x + 1.0;
        }
        y = y + 1.0;
    }
    float3 mean = sum * (1.0 / 9.0);
    float3 spread = max(squares * (1.0 / 9.0) - mean * mean, float3(0.0, 0.0, 0.0));
    float3 sigma = float3(sqrt(spread.x), sqrt(spread.y), sqrt(spread.z));
    float previous_y = past.x;
    float travel = length((prev_uv - uv) * screen_size);
    float still = clamp(1.0 - travel / 4.0, 0.0, 1.0);
    float2 texel = floor(at) + float2(0.5, 0.5);
    float left_of = history.sample(ae_smp_history, (texel * px)).w;
    float frames = floor(left_of / 128.0);
    float speed_was = (left_of - frames * 128.0) * 4.0 / 128.0;
    float kept = max(min(frames - 1.0, floor(still * 15.0)), 0.0);
    if (abs(speed_was - travel) > 0.0667) {
        kept = 0.0;
    }
    if (kept > 0.0) {
        float beside = ae3d_shaders_taa_shown(history.sample(ae_smp_history, (prev_uv - float2(px.x, 0.0))).rgb, exposure) + ae3d_shaders_taa_shown(history.sample(ae_smp_history, (prev_uv + float2(px.x, 0.0))).rgb, exposure);
        float over = ae3d_shaders_taa_shown(history.sample(ae_smp_history, (prev_uv - float2(0.0, px.y))).rgb, exposure) + ae3d_shaders_taa_shown(history.sample(ae_smp_history, (prev_uv + float2(0.0, px.y))).rgb, exposure);
        if (min(ae3d_shaders_taa_change(beside, left + right), ae3d_shaders_taa_change(over, up + down)) > 0.5) {
            kept = 0.0;
        }
    }
    float blocks = max(max(up_left, up_right), max(down_left, down_right));
    bool found = (now.x > unlike_high || now.x < unlike_low) && blocks < 2.5;
    float share = 0.5;
    if (kept <= 0.0) {
        past = ae3d_shaders_taa_clip_toward(past, max(low, mean - sigma), min(high, mean + sigma));
        share = 1.0;
    } else if (found) {
        past = ae3d_shaders_taa_clip_toward(past, low, high);
    }
    if (found) {
        kept = floor(still * 15.0);
    }
    float rejection = abs(previous_y - past.x) / (sigma.x + 0.04);
    float weight = clamp(blend + travel * 0.02 + clamp(rejection * 0.18, 0.0, 0.65), blend, 1.0) * share;
    float speed = floor(min(travel / 4.0, 1.0) * (128.0 - 1.0) + 0.5);
    ae_out.FragColor = float4(ae3d_shaders_taa_unfold(ae3d_shaders_taa_from_ycocg(mix(past, now, weight)), exposure), kept * 128.0 + speed);
    return ae_out;
}
