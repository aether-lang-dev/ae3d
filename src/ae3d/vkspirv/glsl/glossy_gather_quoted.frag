#version 450
// glossy_gather: written by ae3d.gpu from its quote.

layout(std140, set = 0, binding = 0) uniform Params {
    vec2 size;
    vec2 depth_w;
    float white;
    float focal;
    float most;
    float fresh;
    mat4 last_from_now;
};
layout(set = 0, binding = 1) uniform sampler2D depth;
layout(set = 0, binding = 2) uniform sampler2D found;
layout(set = 0, binding = 3) uniform sampler2D told;
layout(set = 0, binding = 4) uniform sampler2D ends;
layout(set = 0, binding = 5) uniform sampler2D motion;
layout(set = 0, binding = 6) uniform sampler2D history;

bool ae3d_shaders_depth_camera_sky(float d) {
    if ((0.0) == 0.0) {
        return d <= 0.0;
    }
    return d >= 0.99999;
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

float ae3d_shaders_upscaletime_view_z(float d, vec2 depth_w) {
    if (ae3d_shaders_depth_camera_sky(d)) {
        return 30000.0;
    }
    return clamp(1.0 / max(abs(depth_w.x * d + depth_w.y), 0.0000001), 0.0001, 30000.0);
}

float ae3d_shaders_glossy_share_of(sampler2D ends, sampler2D found, vec2 here, vec2 last, float away, float z, float loose) {
    float sum = 0.0;
    float n = 0.0;
    float k = 0.0;
    while (k < 9.0) {
        float down = floor(k / 3.0);
        vec2 at = here + vec2((k - down * 3.0) * 2.0 - 2.0, down * 2.0 - 2.0);
        k = k + 1.0;
        if (at.x < 0.0 || at.y < 0.0 || at.x > last.x || at.y > last.y) {
            continue;
        }
        if (abs(texelFetch(found, ivec2(at), 0).w - z) > loose) {
            continue;
        }
        sum = sum + away / (away + max(texelFetch(ends, ivec2(at), 0).x, 0.0));
        n = n + 1.0;
    }
    return sum / max(n, 1.0);
}

float ae3d_shaders_glossy_lobe_tangent(float rough) {
    float a = clamp(rough * rough, 0.0, 0.9);
    return 2.0 * a / (1.0 - a * a);
}

float ae3d_shaders_glossy_print_of(float rough, float share, float focal) {
    return ae3d_shaders_glossy_lobe_tangent(rough) * (1.0 - share) * focal;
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

float ae3d_shaders_glossy_seen_at(float rough) {
    float smooth_ = 1.0 - clamp(rough, 0.0, 1.0);
    return smooth_ * (sqrt(smooth_) + rough);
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
    if (ae3d_shaders_depth_camera_sky(d)) {
        FragColor = vec4(vec3(0.0, 0.0, 0.0), ae3d_shaders_upscaletime_keep_state(30000.0, 0.0, 0.0));
        return;
    }
    float z = ae3d_shaders_upscaletime_view_z(d, depth_w);
    float slope = min(abs(dFdx(z)) + abs(dFdy(z)), z * 0.1);
    vec4 own = texelFetch(found, ivec2(here), 0);
    if (abs(own.w - z) > z * 0.0078125 + slope) {
        FragColor = vec4(vec3(0.0, 0.0, 0.0), ae3d_shaders_upscaletime_keep_state(z, 0.0, 0.0));
        return;
    }
    vec3 top = vec3(white * 40.0, white * 40.0, white * 40.0);
    vec3 now = min(own.rgb, top);
    float rough = texelFetch(told, ivec2(here), 0).z;
    vec3 off_axis = vec3((here.x + 0.5 - size.x * 0.5) / focal, (here.y + 0.5 - size.y * 0.5) / focal, 1.0);
    float away = z * length(off_axis);
    float share = ae3d_shaders_glossy_share_of(ends, found, here, last, away, z, z * 0.0625 + slope * 3.0);
    float wide = ae3d_shaders_glossy_print_of(rough, share, focal);
    float held_for = clamp(3.14159265 * wide * wide, 1.0, most);
    if (fresh > 0.5 || held_for <= 1.0) {
        FragColor = vec4(now, ae3d_shaders_upscaletime_keep_state(z, 1.0, 0.0));
        return;
    }
    vec3 sum = vec3(0.0, 0.0, 0.0);
    vec3 squares = vec3(0.0, 0.0, 0.0);
    float n = 0.0;
    float most_light = white;
    float y = -2.0;
    while (y <= 2.0) {
        float x = -2.0;
        while (x <= 2.0) {
            vec2 at = here + vec2(x, y);
            if (at.x >= 0.0 && at.y >= 0.0 && at.x <= last.x && at.y <= last.y) {
                vec4 beside = texelFetch(found, ivec2(at), 0);
                if (abs(beside.w - z) <= z * 0.0625 + slope * 3.0) {
                    vec3 ray = min(beside.rgb, top);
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
    vec3 mean = sum * (unit / n);
    vec3 varies = squares * (unit * unit / n) - mean * mean;
    vec2 in_x = ae3d_shaders_signal_likely(mean.x, varies.x, n);
    vec2 in_y = ae3d_shaders_signal_likely(mean.y, varies.y, n);
    vec2 in_z = ae3d_shaders_signal_likely(mean.z, varies.z, n);
    vec3 middle = vec3(in_x.x, in_y.x, in_z.x);
    vec3 reach = vec3(in_x.y, in_y.y, in_z.y);
    vec3 stood = ae3d_shaders_upscaletime_last_place(last_from_now, uv, d);
    float farther = (1.0 - ae3d_shaders_glossy_seen_at(rough) * (1.0 - share)) / z;
    vec3 seen = ae3d_shaders_upscaletime_last_place(last_from_now, uv, (farther - depth_w.y) / depth_w.x);
    vec2 own_at = uv - texelFetch(motion, ivec2(floor(uv * vec2(textureSize(motion, 0)))), 0).xy;
    float want = z * stood.z;
    vec2 at_last = seen.xy;
    float shifted = length((at_last - stood.xy) * size);
    float loose = want * 0.03125 + slope * (1.0 + shifted);
    if (length((own_at - stood.xy) * size) > 1.0 && abs(ae3d_shaders_upscaletime_read_state(texelFetch(history, ivec2(here), 0).w).x - z) <= z * 0.0625 + slope) {
        at_last = own_at;
        want = z;
        loose = want * 0.0625 + slope;
    }
    loose = min(loose, want * 0.25);
    vec2 place = at_last * size - vec2(0.5, 0.5);
    vec2 base = floor(place);
    vec2 part = place - base;
    vec3 past = vec3(0.0, 0.0, 0.0);
    float frames = 0.0;
    float got = 0.0;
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
        float by = (1.0 - abs(across - part.x)) * (1.0 - abs(down - part.y));
        past = past + was.rgb * by;
        frames = frames + state.y * by;
        got = got + by;
    }
    if (got <= 0.01) {
        FragColor = vec4(now, ae3d_shaders_upscaletime_keep_state(z, 1.0, 0.0));
        return;
    }
    past = past * (1.0 / got);
    frames = frames / got;
    sum = past * frames;
    n = frames;
    vec2 middle_at = floor(place + vec2(0.5, 0.5));
    j = 0.0;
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
        if (state.y < 0.5 || abs(state.x - want) > loose + slope * 2.0) {
            continue;
        }
        sum = sum + was.rgb * state.y;
        n = n + state.y;
    }
    vec3 said = sum * (unit / n);
    vec3 wavers = vec3(ae3d_shaders_signal_unsure(varies.x, n), ae3d_shaders_signal_unsure(varies.y, n), ae3d_shaders_signal_unsure(varies.z, n));
    reach = vec3(sqrt(reach.x * reach.x + wavers.x), sqrt(reach.y * reach.y + wavers.y), sqrt(reach.z * reach.z + wavers.z));
    vec3 held = clamp(said, middle - reach, middle + reach);
    float off = max(max(abs(said.x - held.x) / reach.x, abs(said.y - held.y) / reach.y), abs(said.z - held.z) / reach.z);
    float wrong = clamp(off, 0.0, 1.0);
    held = clamp(past + (held - said) * most_light, vec3(0.0, 0.0, 0.0), top);
    held = held * (1.0 - wrong) + mean * (most_light * wrong);
    frames = min(frames * (1.0 - wrong), held_for - 1.0);
    float by = 1.0 / (frames + 1.0);
    FragColor = vec4(held * (1.0 - by) + now * by, ae3d_shaders_upscaletime_keep_state(z, clamp(floor(frames + 1.5), 1.0, most), 0.0));
}
