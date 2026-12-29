#version 450
// signal_gather: written by ae3d.gpu from its quote.

layout(std140, set = 0, binding = 0) uniform Params {
    vec2 size;
    vec2 depth_w;
    float fresh;
    mat4 last_from_now;
    float most;
};
layout(set = 0, binding = 1) uniform sampler2D depth;
layout(set = 0, binding = 2) uniform sampler2D raw;
layout(set = 0, binding = 3) uniform sampler2D motion;
layout(set = 0, binding = 4) uniform sampler2D history;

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

vec2 ae3d_shaders_signal_likely(float mean, float spread, float n) {
    float z2 = 1.96 * 1.96;
    float share = 1.0 / (1.0 + z2 / n);
    return vec2((mean + z2 / (2.0 * n)) * share, 1.96 * share * sqrt(max(spread, 0.0) / n + z2 / (4.0 * n * n)));
}

vec3 ae3d_shaders_upscaletime_last_place(mat4 last_from_now, vec2 uv, float z) {
    vec4 c = (last_from_now * vec4(vec3(uv.x * 2.0 - 1.0, uv.y * 2.0 - 1.0, z), 1.0));
    float w = max(c.w, 0.0000001);
    return vec3(c.x / w * 0.5 + 0.5, c.y / w * 0.5 + 0.5, w);
}

float ae3d_shaders_signal_unsure(float spread, float n) {
    float z2 = 1.96 * 1.96;
    float m = max(n, 1.0);
    return z2 * (max(spread, 0.0) + z2 / (4.0 * m)) / m;
}

layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 FragColor;

void main() {
    vec2 last = size - vec2(1.0, 1.0);
    vec2 here = clamp(floor(uv * size), vec2(0.0, 0.0), last);
    float d = texelFetch(depth, ivec2(here), 0).x;
    float z = ae3d_shaders_upscaletime_view_z(d, depth_w);
    float slope = min(abs(dFdx(z)) + abs(dFdy(z)), z * 0.1);
    if (ae3d_shaders_depth_camera_sky(d)) {
        FragColor = vec4(vec3(0.0, 0.0, 0.0), ae3d_shaders_upscaletime_keep_state(30000.0, 0.0, 0.0));
        return;
    }
    vec3 now = texelFetch(raw, ivec2(here), 0).rgb;
    if (fresh > 0.5) {
        FragColor = vec4(now, ae3d_shaders_upscaletime_keep_state(z, 1.0, 0.0));
        return;
    }
    vec3 sum = vec3(0.0, 0.0, 0.0);
    vec3 squares = vec3(0.0, 0.0, 0.0);
    float n = 0.0;
    float y = -2.0;
    while (y <= 2.0) {
        float x = -2.0;
        while (x <= 2.0) {
            vec2 at = here + vec2(x, y);
            if (at.x >= 0.0 && at.y >= 0.0 && at.x <= last.x && at.y <= last.y) {
                vec4 beside = texelFetch(raw, ivec2(at), 0);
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
    vec3 mean = sum * (1.0 / n);
    vec3 wide = squares * (1.0 / n) - mean * mean;
    vec2 in_x = ae3d_shaders_signal_likely(mean.x, wide.x, n);
    vec2 in_y = ae3d_shaders_signal_likely(mean.y, wide.y, n);
    vec2 in_z = ae3d_shaders_signal_likely(mean.z, wide.z, n);
    vec3 middle = vec3(in_x.x, in_y.x, in_z.x);
    vec3 reach = vec3(in_x.y, in_y.y, in_z.y);
    vec3 stood = ae3d_shaders_upscaletime_last_place(last_from_now, uv, d);
    vec2 still_at = stood.xy;
    vec2 own_at = uv - texelFetch(motion, ivec2(floor(uv * vec2(textureSize(motion, 0)))), 0).xy;
    float first = 0.0;
    if (length((own_at - still_at) * size) > 1.0) {
        first = 1.0;
    }
    float same = 1.0;
    if (abs(ae3d_shaders_upscaletime_read_state(texelFetch(history, ivec2(here), 0).w).x - z) > z * 0.0625 + slope) {
        same = 0.0;
    }
    vec3 past = vec3(0.0, 0.0, 0.0);
    float frames = 0.0;
    float found = 0.0;
    vec2 place = vec2(0.0, 0.0);
    float far = 0.0;
    float near = 0.0;
    float k = 0.0;
    while (k < 2.0) {
        float own = abs(first - k);
        k = k + 1.0;
        if (found > 0.01 || own > 0.5 && same < 0.5) {
            continue;
        }
        vec2 at = still_at;
        float want = z * stood.z;
        float loose = want * 0.03125 + slope;
        if (own > 0.5) {
            at = own_at;
            want = z;
            loose = want * 0.0625 + slope;
        }
        place = at * size - vec2(0.5, 0.5);
        vec2 base = floor(place);
        vec2 part = place - base;
        far = want;
        near = loose + slope * 2.0;
        past = vec3(0.0, 0.0, 0.0);
        frames = 0.0;
        found = 0.0;
        float j = 0.0;
        while (j < 4.0) {
            float down = floor(j * 0.5);
            float across = j - down * 2.0;
            j = j + 1.0;
            vec2 q = base + vec2(across, down);
            if (q.x < 0.0 || q.y < 0.0 || q.x > last.x || q.y > last.y) {
                continue;
            }
            vec4 was = texelFetch(history, ivec2(q), 0);
            vec3 state = ae3d_shaders_upscaletime_read_state(was.w);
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
        FragColor = vec4(now, ae3d_shaders_upscaletime_keep_state(z, 1.0, 0.0));
        return;
    }
    past = past * (1.0 / found);
    frames = frames / found;
    sum = past * frames;
    n = frames;
    vec2 middle_at = floor(place + vec2(0.5, 0.5));
    float j = 0.0;
    while (j < 9.0) {
        float down = floor(j / 3.0);
        float across = j - down * 3.0;
        j = j + 1.0;
        if (across == 1.0 && down == 1.0) {
            continue;
        }
        vec2 q = middle_at + vec2(across * 2.0 - 2.0, down * 2.0 - 2.0);
        if (q.x < 0.0 || q.y < 0.0 || q.x > last.x || q.y > last.y) {
            continue;
        }
        vec4 was = texelFetch(history, ivec2(q), 0);
        vec3 state = ae3d_shaders_upscaletime_read_state(was.w);
        if (state.y < 0.5 || abs(state.x - far) > near) {
            continue;
        }
        sum = sum + was.rgb * state.y;
        n = n + state.y;
    }
    vec3 said = sum * (1.0 / n);
    vec3 wavers = vec3(ae3d_shaders_signal_unsure(wide.x, n), ae3d_shaders_signal_unsure(wide.y, n), ae3d_shaders_signal_unsure(wide.z, n));
    reach = vec3(sqrt(reach.x * reach.x + wavers.x), sqrt(reach.y * reach.y + wavers.y), sqrt(reach.z * reach.z + wavers.z));
    vec3 held = clamp(said, middle - reach, middle + reach);
    float off = max(max(abs(said.x - held.x) / reach.x, abs(said.y - held.y) / reach.y), abs(said.z - held.z) / reach.z);
    float wrong = clamp(off, 0.0, 1.0);
    held = clamp(past + held - said, vec3(0.0, 0.0, 0.0), vec3(1.0, 1.0, 1.0));
    held = held * (1.0 - wrong) + mean * wrong;
    frames = frames * (1.0 - wrong);
    float share = 1.0 / (frames + 1.0);
    FragColor = vec4(held * (1.0 - share) + now * share, ae3d_shaders_upscaletime_keep_state(z, min(floor(frames + 1.5), most), 0.0));
}
