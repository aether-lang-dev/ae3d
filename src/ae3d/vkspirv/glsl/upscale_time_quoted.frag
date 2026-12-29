#version 450
// upscale_time: written by ae3d.gpu from its quote.

layout(std140, set = 0, binding = 0) uniform Params {
    vec2 nudge;
    vec2 scene_size;
    vec2 frame_size;
    float exposure;
    vec2 depth_w;
    mat4 last_from_now;
    float fresh;
    float usual;
};
layout(set = 0, binding = 1) uniform sampler2D screen;
layout(set = 0, binding = 2) uniform sampler2D depth;
layout(set = 0, binding = 3) uniform sampler2D velocity;
layout(set = 0, binding = 4) uniform sampler2D history;

vec3 ae3d_shaders_taa_to_ycocg(vec3 c) {
    return vec3(dot(c, vec3(0.25, 0.5, 0.25)), dot(c, vec3(0.5, 0.0, -0.5)), dot(c, vec3(-0.25, 0.5, -0.25)));
}

vec3 ae3d_shaders_taa_fold(vec3 c, float exposure) {
    return c / (1.0 + dot(c * exposure, vec3(0.2126, 0.7152, 0.0722)));
}

float ae3d_shaders_upscale_lobe_weight(float d) {
    if (d < 1.0) {
        return (1.5 * d - 2.5) * d * d + 1.0;
    }
    if (d < 2.0) {
        return ((-0.5 * d + 2.5) * d - 4.0) * d + 2.0;
    }
    return 0.0;
}

bool ae3d_shaders_depth_camera_behind(float d, float surface, float tolerance) {
    if ((0.0) == 0.0) {
        return d < surface - tolerance;
    }
    return d > surface + tolerance;
}

bool ae3d_shaders_depth_camera_sky(float d) {
    if ((0.0) == 0.0) {
        return d <= 0.0;
    }
    return d >= 0.99999;
}

float ae3d_shaders_upscaletime_view_z(float d, vec2 depth_w) {
    if (ae3d_shaders_depth_camera_sky(d)) {
        return 30000.0;
    }
    return clamp(1.0 / max(abs(depth_w.x * d + depth_w.y), 0.0000001), 0.0001, 30000.0);
}

vec3 ae3d_shaders_upscaletime_last_place(mat4 last_from_now, vec2 uv, float z) {
    vec4 c = (last_from_now * vec4(vec3(uv.x * 2.0 - 1.0, uv.y * 2.0 - 1.0, z), 1.0));
    float w = max(c.w, 0.0000001);
    return vec3(c.x / w * 0.5 + 0.5, c.y / w * 0.5 + 0.5, w);
}

vec3 ae3d_shaders_taa_unfold(vec3 c, float exposure) {
    return c / max(1.0 - dot(c * exposure, vec3(0.2126, 0.7152, 0.0722)), 0.0001);
}

vec3 ae3d_shaders_taa_from_ycocg(vec3 c) {
    return vec3(c.x + c.y - c.z, c.x + c.z, c.x - c.y - c.z);
}

float ae3d_shaders_upscaletime_keep_state(float z, float frames, float own) {
    float base = exp2(floor(log2(z)));
    float rung = clamp(floor((z / base - 1.0) * 32.0), 0.0, 32.0 - 1.0);
    float kept = base * (1.0 + (rung * 32.0 + clamp(frames, 0.0, 31.0) + 0.25) / 1024.0);
    if (own > 0.5) {
        return 0.0 - kept;
    }
    return kept;
}

vec3 ae3d_shaders_upscaletime_read_state(float kept) {
    float size = max(abs(kept), 0.00006);
    float base = exp2(floor(log2(size) + 0.0001));
    float bits = clamp(floor((size / base - 1.0) * 1024.0 + 0.5), 0.0, 1023.0);
    float rung = floor(bits / 32.0);
    float own = 0.0;
    if (kept < 0.0) {
        own = 1.0;
    }
    return vec3(base * (1.0 + (rung + 0.5) / 32.0), bits - rung * 32.0, own);
}

vec3 ae3d_shaders_upscaletime_cubic_read(sampler2D history, vec2 at, vec2 size) {
    vec2 t1 = floor(at - vec2(0.5, 0.5)) + vec2(0.5, 0.5);
    vec2 f = at - t1;
    vec2 w0 = f * (vec2(-0.5, -0.5) + f * (vec2(1.0, 1.0) - f * 0.5));
    vec2 w1 = vec2(1.0, 1.0) + f * f * (vec2(-2.5, -2.5) + f * 1.5);
    vec2 w2 = f * (vec2(0.5, 0.5) + f * (vec2(2.0, 2.0) - f * 1.5));
    vec2 w3 = f * f * (vec2(-0.5, -0.5) + f * 0.5);
    vec2 w12 = w1 + w2;
    vec2 px = vec2(1.0 / size.x, 1.0 / size.y);
    vec2 t0 = (t1 - vec2(1.0, 1.0)) * px;
    vec2 t3 = (t1 + vec2(2.0, 2.0)) * px;
    vec2 t12 = vec2((t1.x + w2.x / w12.x) * px.x, (t1.y + w2.y / w12.y) * px.y);
    float k_up = w12.x * w0.y;
    float k_left = w0.x * w12.y;
    float k_mid = w12.x * w12.y;
    float k_right = w3.x * w12.y;
    float k_down = w12.x * w3.y;
    vec3 cubic = texture(history, vec2(t12.x, t0.y)).rgb * k_up + texture(history, vec2(t0.x, t12.y)).rgb * k_left + texture(history, t12).rgb * k_mid + texture(history, vec2(t3.x, t12.y)).rgb * k_right + texture(history, vec2(t12.x, t3.y)).rgb * k_down;
    return max(cubic * (1.0 / (k_up + k_left + k_mid + k_right + k_down)), vec3(0.0, 0.0, 0.0));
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

layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 FragColor;

void main() {
    vec2 aside = vec2(nudge.x / scene_size.x, nudge.y / scene_size.y);
    vec2 here = uv * scene_size + nudge;
    vec2 first = floor(here);
    vec2 edge = scene_size - vec2(1.0, 1.0);
    vec2 scale = vec2(frame_size.x / scene_size.x, frame_size.y / scene_size.y);
    float front = (0.0);
    vec2 front_at = clamp(first, vec2(0.0, 0.0), edge);
    vec3 low = vec3(1000000.0, 1000000.0, 1000000.0);
    vec3 high = vec3(-1000000.0, -1000000.0, -1000000.0);
    vec3 sum = vec3(0.0, 0.0, 0.0);
    vec3 squares = vec3(0.0, 0.0, 0.0);
    vec3 made = vec3(0.0, 0.0, 0.0);
    float total = 0.0;
    float closest = 1000000.0;
    float y = -1.0;
    while (y <= 1.0) {
        float x = -1.0;
        while (x <= 1.0) {
            vec2 at = first + vec2(x, y);
            vec2 off = at + vec2(0.5, 0.5) - here;
            vec2 texel = clamp(at, vec2(0.0, 0.0), edge);
            vec3 c = ae3d_shaders_taa_to_ycocg(ae3d_shaders_taa_fold(texelFetch(screen, ivec2(texel), 0).rgb, exposure));
            float w = ae3d_shaders_upscale_lobe_weight(abs(off.x)) * ae3d_shaders_upscale_lobe_weight(abs(off.y));
            made = made + c * w;
            total = total + w;
            low = min(low, c);
            high = max(high, c);
            sum = sum + c;
            squares = squares + c * c;
            float span = length(off * scale);
            closest = min(closest, span * span);
            float d = texelFetch(depth, ivec2(texel), 0).x;
            if (ae3d_shaders_depth_camera_behind(front, d, 0.0)) {
                front = d;
                front_at = texel;
            }
            x = x + 1.0;
        }
        y = y + 1.0;
    }
    vec3 now = min(max(made * (1.0 / total), low), high);
    float knows = max(exp(-2.0 * closest), 0.000001);
    float z = ae3d_shaders_upscaletime_view_z(front, depth_w);
    vec2 moved = texelFetch(velocity, ivec2(front_at), 0).xy;
    vec2 front_uv = vec2((front_at.x + 0.5) / scene_size.x, (front_at.y + 0.5) / scene_size.y);
    vec3 stood = ae3d_shaders_upscaletime_last_place(last_from_now, front_uv, front);
    float apart = length((front_uv - aside - stood.xy - moved) * scene_size);
    float own = 0.0;
    if (apart * 15.0 > 1.0 + length(moved * scene_size) * 15.0 / 1024.0) {
        own = 1.0;
    }
    vec2 before = uv - moved;
    if (fresh > 0.5 || before.x < 0.0 || before.x > 1.0 || before.y < 0.0 || before.y > 1.0) {
        FragColor = vec4(max(ae3d_shaders_taa_unfold(ae3d_shaders_taa_from_ycocg(now), exposure), vec3(0.0, 0.0, 0.0)), ae3d_shaders_upscaletime_keep_state(z, 1.0, own));
        return;
    }
    vec2 old_at = clamp(floor(before * frame_size), vec2(0.0, 0.0), frame_size - vec2(1.0, 1.0));
    float old_state = texelFetch(history, ivec2(old_at), 0).w;
    vec3 old = ae3d_shaders_upscaletime_read_state(old_state);
    float could = min(z, clamp(z * stood.z, 0.0001, 30000.0));
    float nearer = clamp((could - old.x) / could * 32.0 - 1.0, 0.0, 1.0);
    float parted = 0.0;
    if (nearer > 0.0) {
        parted = 1.0;
        if (old.z < 0.5) {
            parted = 0.0;
            if (abs(depth_w.x) > 0.000000001) {
                vec3 seen = ae3d_shaders_upscaletime_last_place(last_from_now, uv + aside, (1.0 / old.x - depth_w.y) / depth_w.x);
                parted = length((seen.xy - before) * scene_size);
            }
        }
    }
    float frames = old.y * (1.0 - nearer * clamp(parted, 0.0, 1.0));
    vec3 past = ae3d_shaders_taa_to_ycocg(ae3d_shaders_taa_fold(ae3d_shaders_upscaletime_cubic_read(history, before * frame_size, frame_size), exposure));
    vec3 mean = sum * (1.0 / 9.0);
    vec3 spread = max(squares * (1.0 / 9.0) - mean * mean, vec3(0.0, 0.0, 0.0));
    vec3 sigma = vec3(sqrt(spread.x), sqrt(spread.y), sqrt(spread.z));
    vec3 reach = sigma * (3.0 - 2.0 * clamp(length(moved * frame_size), 0.0, 1.0));
    vec3 held = ae3d_shaders_taa_clip_toward(past, max(low, mean - reach), min(high, mean + reach));
    float gone = abs(past.x - held.x) / (sigma.x + 0.04);
    float weight = clamp(knows / (knows + frames * usual) + clamp(gone * 0.18, 0.0, 0.65), 0.0, 1.0);
    float state = ae3d_shaders_upscaletime_keep_state(z, min(floor(frames + 1.5), 31.0), own);
    if (nearer >= 1.0 && old.z < 0.5 && parted * 15.0 < 1.0 && length(vec2(past.x - held.x, past.y - held.y)) + abs(past.z - held.z) > 0.0001) {
        vec2 limit = frame_size - vec2(1.0, 1.0);
        vec2 wide = scale * 2.0;
        float farther = abs(old_state) * (1.0 + 2.0 / 32.0);
        float left = abs(texelFetch(history, ivec2(clamp(old_at - vec2(wide.x, 0.0), vec2(0.0, 0.0), limit)), 0).w);
        float right = abs(texelFetch(history, ivec2(clamp(old_at + vec2(wide.x, 0.0), vec2(0.0, 0.0), limit)), 0).w);
        float up = abs(texelFetch(history, ivec2(clamp(old_at - vec2(0.0, wide.y), vec2(0.0, 0.0), limit)), 0).w);
        float down = abs(texelFetch(history, ivec2(clamp(old_at + vec2(0.0, wide.y), vec2(0.0, 0.0), limit)), 0).w);
        if (min(left, right) > farther || min(up, down) > farther) {
            held = past;
            frames = min(old.y, 15.0);
            weight = clamp(knows / (knows + frames * usual), 0.0, 1.0);
            state = ae3d_shaders_upscaletime_keep_state(old.x, frames + 1.0, 0.0);
        }
    }
    FragColor = vec4(max(ae3d_shaders_taa_unfold(ae3d_shaders_taa_from_ycocg(mix(held, now, weight)), exposure), vec3(0.0, 0.0, 0.0)), state);
}
