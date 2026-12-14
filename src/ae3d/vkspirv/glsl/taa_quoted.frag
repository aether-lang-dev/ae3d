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
        FragColor = vec4(current, 1.0);
        return;
    }
    vec2 prev_uv = uv - texture(velocity, uv).xy;
    if (prev_uv.x < 0.0 || prev_uv.x > 1.0 || prev_uv.y < 0.0 || prev_uv.y > 1.0) {
        FragColor = vec4(current, 1.0);
        return;
    }
    vec3 past = ae3d_shaders_taa_to_ycocg(ae3d_shaders_taa_fold(texture(history, prev_uv).rgb, exposure));
    vec3 now = ae3d_shaders_taa_to_ycocg(ae3d_shaders_taa_fold(current, exposure));
    vec3 low = now;
    vec3 high = now;
    vec3 sum = now;
    vec3 squares = now * now;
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
            }
            x = x + 1.0;
        }
        y = y + 1.0;
    }
    vec3 mean = sum * (1.0 / 9.0);
    vec3 spread = max(squares * (1.0 / 9.0) - mean * mean, vec3(0.0, 0.0, 0.0));
    vec3 sigma = vec3(sqrt(spread.x), sqrt(spread.y), sqrt(spread.z));
    past = ae3d_shaders_taa_clip_toward(past, max(low, mean - sigma), min(high, mean + sigma));
    float travel = length((prev_uv - uv) * screen_size);
    float weight = clamp(blend + travel * 0.02, blend, 1.0);
    FragColor = vec4(ae3d_shaders_taa_unfold(ae3d_shaders_taa_from_ycocg(mix(past, now, weight)), exposure), 1.0);
}
