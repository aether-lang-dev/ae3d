#version 450
// taa: written by ae3d.gpu from its quote.

layout(std140, set = 0, binding = 0) uniform Params {
    vec2 screen_size;
    float blend;
    float exposure;
};
layout(set = 0, binding = 1) uniform sampler2D screen;
layout(set = 0, binding = 2) uniform sampler2D velocity;
layout(set = 0, binding = 3) uniform sampler2D history;

vec3 ae3d_shaders_taa_to_ycocg(vec3 c) {
    return vec3(dot(c, vec3(0.25, 0.5, 0.25)), dot(c, vec3(0.5, 0.0, -0.5)), dot(c, vec3(-0.25, 0.5, -0.25)));
}

vec3 ae3d_shaders_taa_fold(vec3 c, float exposure) {
    return c / (1.0 + dot(c * exposure, vec3(0.2126, 0.7152, 0.0722)));
}

float ae3d_shaders_taa_shown(vec3 c, float exposure) {
    return ae3d_shaders_taa_to_ycocg(ae3d_shaders_taa_fold(c, exposure)).x;
}

float ae3d_shaders_taa_change(float a, float b) {
    return abs(a - b) / max(a, max(b, 0.0001));
}

vec3 ae3d_shaders_taa_clip_toward(vec3 p, vec3 low, vec3 high) {
    vec3 middle = (low + high) * 0.5;
    vec3 half_ = max((high - low) * 0.5, vec3(0.00001, 0.00001, 0.00001));
    vec3 off = p - middle;
    float out_ = max(abs(off.x) / half_.x, max(abs(off.y) / half_.y, abs(off.z) / half_.z));
    if (out_ > 1.0) {
        return middle + off * (1.0 / out_);
    }
    return p;
}

vec3 ae3d_shaders_taa_unfold(vec3 c, float exposure) {
    return c / max(1.0 - dot(c * exposure, vec3(0.2126, 0.7152, 0.0722)), 0.0001);
}

vec3 ae3d_shaders_taa_from_ycocg(vec3 c) {
    return vec3(c.x + c.y - c.z, c.x + c.z, c.x - c.y - c.z);
}

layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 FragColor;

void main() {
    vec2 px = vec2(1.0 / screen_size.x, 1.0 / screen_size.y);
    vec3 current = texture(screen, uv).rgb;
    if (blend >= 0.999) {
        FragColor = vec4(current, 0.0);
        return;
    }
    vec2 prev_uv = uv - texture(velocity, uv).xy;
    if (prev_uv.x < 0.0 || prev_uv.x > 1.0 || prev_uv.y < 0.0 || prev_uv.y > 1.0) {
        FragColor = vec4(current, 0.0);
        return;
    }
    vec2 at = prev_uv * screen_size;
    vec2 t1 = floor(at - vec2(0.5, 0.5)) + vec2(0.5, 0.5);
    vec2 f = at - t1;
    vec2 w0 = f * (vec2(-0.5, -0.5) + f * (vec2(1.0, 1.0) - f * 0.5));
    vec2 w1 = vec2(1.0, 1.0) + f * f * (vec2(-2.5, -2.5) + f * 1.5);
    vec2 w2 = f * (vec2(0.5, 0.5) + f * (vec2(2.0, 2.0) - f * 1.5));
    vec2 w3 = f * f * (vec2(-0.5, -0.5) + f * 0.5);
    vec2 w12 = w1 + w2;
    vec2 t0 = (t1 - vec2(1.0, 1.0)) * px;
    vec2 t3 = (t1 + vec2(2.0, 2.0)) * px;
    vec2 t12 = vec2((t1.x + w2.x / w12.x) * px.x, (t1.y + w2.y / w12.y) * px.y);
    float k_up = w12.x * w0.y;
    float k_left = w0.x * w12.y;
    float k_mid = w12.x * w12.y;
    float k_right = w3.x * w12.y;
    float k_down = w12.x * w3.y;
    vec3 cubic = texture(history, vec2(t12.x, t0.y)).rgb * k_up + texture(history, vec2(t0.x, t12.y)).rgb * k_left + texture(history, t12).rgb * k_mid + texture(history, vec2(t3.x, t12.y)).rgb * k_right + texture(history, vec2(t12.x, t3.y)).rgb * k_down;
    vec3 read = max(cubic * (1.0 / (k_up + k_left + k_mid + k_right + k_down)), vec3(0.0, 0.0, 0.0));
    vec3 past = ae3d_shaders_taa_to_ycocg(ae3d_shaders_taa_fold(read, exposure));
    vec3 now = ae3d_shaders_taa_to_ycocg(ae3d_shaders_taa_fold(current, exposure));
    vec3 low = now;
    vec3 high = now;
    vec3 sum = now;
    vec3 squares = now * now;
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
                vec3 c = ae3d_shaders_taa_to_ycocg(ae3d_shaders_taa_fold(texture(screen, uv + vec2(x, y) * px).rgb, exposure));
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
    vec3 mean = sum * (1.0 / 9.0);
    vec3 spread = max(squares * (1.0 / 9.0) - mean * mean, vec3(0.0, 0.0, 0.0));
    vec3 sigma = vec3(sqrt(spread.x), sqrt(spread.y), sqrt(spread.z));
    float previous_y = past.x;
    float travel = length((prev_uv - uv) * screen_size);
    float still = clamp(1.0 - travel / 4.0, 0.0, 1.0);
    vec2 texel = floor(at) + vec2(0.5, 0.5);
    float left_of = texture(history, texel * px).w;
    float frames = floor(left_of / 128.0);
    float speed_was = (left_of - frames * 128.0) * 4.0 / 128.0;
    float kept = max(min(frames - 1.0, floor(still * 15.0)), 0.0);
    if (abs(speed_was - travel) > 0.0667) {
        kept = 0.0;
    }
    if (kept > 0.0) {
        float beside = ae3d_shaders_taa_shown(texture(history, prev_uv - vec2(px.x, 0.0)).rgb, exposure) + ae3d_shaders_taa_shown(texture(history, prev_uv + vec2(px.x, 0.0)).rgb, exposure);
        float over = ae3d_shaders_taa_shown(texture(history, prev_uv - vec2(0.0, px.y)).rgb, exposure) + ae3d_shaders_taa_shown(texture(history, prev_uv + vec2(0.0, px.y)).rgb, exposure);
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
    FragColor = vec4(ae3d_shaders_taa_unfold(ae3d_shaders_taa_from_ycocg(mix(past, now, weight)), exposure), kept * 128.0 + speed);
}
