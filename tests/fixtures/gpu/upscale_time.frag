#version 450
// upscale_time: written by ae3d.gpu from its quote.

layout(std140, set = 0, binding = 0) uniform Params {
    vec2 scene_size;
    vec2 frame_size;
    vec2 nudge;
    float fresh;
    float exposure;
    float usual;
    vec2 depth_w;
    mat4 last_from_now;
    float learned;
};
layout(set = 0, binding = 1) uniform sampler2D screen;
layout(set = 0, binding = 2) uniform sampler2D depth;
layout(set = 0, binding = 3) uniform sampler2D velocity;
layout(set = 0, binding = 4) uniform sampler2D history;
layout(std430, set = 0, binding = 5) readonly buffer weights_buffer { vec4 weights[]; };

struct Told {
    vec3 curve;
    vec3 near;
    vec3 past;
    vec3 held;
    float knows;
    float frames;
    float lost;
    float filled;
    float z;
    float own;
    float stays;
    vec4 a;
    vec4 b;
    vec4 c;
    vec4 d;
};

struct Sixteen {
    vec4 a;
    vec4 b;
    vec4 c;
    vec4 d;
};

vec3 ae3d_shaders_taa_to_ycocg(vec3 c) {
    return vec3(dot(c, vec3(0.25, 0.5, 0.25)), dot(c, vec3(0.5, 0.0, -0.5)), dot(c, vec3(-0.25, 0.5, -0.25)));
}

vec3 ae3d_shaders_taa_fold(vec3 c) {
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

bool ae3d_shaders_depth_camera_sky(float d) {
    if ((0.0) == 0.0) {
        return d <= 0.0;
    }
    return d >= 0.99999;
}

float ae3d_shaders_upscaletime_view_z(float d) {
    if (ae3d_shaders_depth_camera_sky(d)) {
        return 30000.0;
    }
    return clamp(1.0 / max(abs(depth_w.x * d + depth_w.y), 0.0000001), 0.0001, 30000.0);
}

bool ae3d_shaders_depth_camera_behind(float d, float surface, float tolerance) {
    if ((0.0) == 0.0) {
        return d < surface - tolerance;
    }
    return d > surface + tolerance;
}

vec3 ae3d_shaders_upscaletime_last_place(vec2 uv, float z) {
    vec4 c = (last_from_now * vec4(vec3(uv.x * 2.0 - 1.0, uv.y * 2.0 - 1.0, z), 1.0));
    float w = max(c.w, 0.0000001);
    return vec3(c.x / w * 0.5 + 0.5, c.y / w * 0.5 + 0.5, w);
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

float ae3d_shaders_upscaletime_frames_kept(vec2 at) {
    vec2 t = at + vec2(0.5, 0.5);
    t = t - floor(t);
    float x = 4.0 * t.x * (1.0 - t.x);
    float y = 4.0 * t.y * (1.0 - t.y);
    return 1.0 / max(x * x + y * y, 1.0 / 31.0);
}

vec3 ae3d_shaders_upscaletime_cubic_read(vec2 at) {
    vec2 t1 = floor(at - vec2(0.5, 0.5)) + vec2(0.5, 0.5);
    vec2 f = at - t1;
    vec2 w0 = f * (vec2(-0.5, -0.5) + f * (vec2(1.0, 1.0) - f * 0.5));
    vec2 w1 = vec2(1.0, 1.0) + f * f * (vec2(-2.5, -2.5) + f * 1.5);
    vec2 w2 = f * (vec2(0.5, 0.5) + f * (vec2(2.0, 2.0) - f * 1.5));
    vec2 w3 = f * f * (vec2(-0.5, -0.5) + f * 0.5);
    vec2 w12 = w1 + w2;
    vec2 px = vec2(1.0 / frame_size.x, 1.0 / frame_size.y);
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

float ae3d_shaders_upscaletime_brightness(vec2 at) {
    vec3 c = ae3d_shaders_taa_fold(texture(history, at).rgb);
    return c.x * 0.25 + c.y * 0.5 + c.z * 0.25;
}

Told ae3d_shaders_upscaletime_told(vec2 uv) {
    vec2 aside = vec2(nudge.x / scene_size.x, nudge.y / scene_size.y);
    vec2 here = uv * scene_size + nudge;
    vec2 first = floor(here);
    vec2 edge = scene_size - vec2(1.0, 1.0);
    vec2 scale = vec2(frame_size.x / scene_size.x, frame_size.y / scene_size.y);
    vec4 none4 = vec4(vec3(0.0, 0.0, 0.0), 0.0);
    float front = (0.0);
    vec2 front_at = clamp(first, vec2(0.0, 0.0), edge);
    float back = 0.0;
    vec3 low = vec3(1000000.0, 1000000.0, 1000000.0);
    vec3 high = vec3(-1000000.0, -1000000.0, -1000000.0);
    vec3 sum = vec3(0.0, 0.0, 0.0);
    float knows = 0.0;
    vec3 made = vec3(0.0, 0.0, 0.0);
    float total = 0.0;
    float area = 0.0;
    float area_of = 0.0;
    float y = -1.0;
    while (y <= 1.0) {
        float x = -1.0;
        while (x <= 1.0) {
            vec2 at = first + vec2(x, y);
            vec2 off = at + vec2(0.5, 0.5) - here;
            vec2 texel = clamp(at, vec2(0.0, 0.0), edge);
            vec3 c = ae3d_shaders_taa_to_ycocg(ae3d_shaders_taa_fold(texelFetch(screen, ivec2(texel), 0).rgb));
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
            float d = texelFetch(depth, ivec2(texel), 0).x;
            back = max(back, ae3d_shaders_upscaletime_view_z(d));
            if (ae3d_shaders_depth_camera_behind(front, d, 0.0)) {
                front = d;
                front_at = texel;
            }
            x = x + 1.0;
        }
        y = y + 1.0;
    }
    vec3 curve = min(max(made * (1.0 / total), low), high);
    knows = max(knows, 0.000001);
    vec3 mean = sum * (1.0 / knows);
    float z = ae3d_shaders_upscaletime_view_z(front);
    vec2 moved = texelFetch(velocity, ivec2(front_at), 0).xy;
    vec2 front_uv = vec2((front_at.x + 0.5) / scene_size.x, (front_at.y + 0.5) / scene_size.y);
    vec3 stood = ae3d_shaders_upscaletime_last_place(front_uv, front);
    float apart = length((front_uv - aside - stood.xy - moved) * scene_size);
    float own = 0.0;
    if (apart * 15.0 > 1.0 + length(moved * scene_size) * 15.0 / 1024.0) {
        own = 1.0;
    }
    vec2 before = uv - moved;
    if (fresh > 0.5 || before.x < 0.0 || before.x > 1.0 || before.y < 0.0 || before.y > 1.0) {
        return Told(curve, mean, curve, curve, knows, 0.0, 0.0, 0.0, z, own, 0.0, none4, none4, none4, none4);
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
                vec3 seen = ae3d_shaders_upscaletime_last_place(uv + aside, (1.0 / old.x - depth_w.y) / depth_w.x);
                parted = length((seen.xy - before) * scene_size);
            }
        }
    }
    float kept = ae3d_shaders_upscaletime_frames_kept(before * frame_size);
    float frames = min(old.y * (1.0 - nearer * clamp(parted, 0.0, 1.0)), kept);
    vec3 past = ae3d_shaders_taa_to_ycocg(ae3d_shaders_taa_fold(ae3d_shaders_upscaletime_cubic_read(before * frame_size)));
    vec3 held = ae3d_shaders_taa_clip_toward(past, low, high);
    float stays = 1.0;
    if (nearer >= 1.0 && old.z < 0.5 && parted * 15.0 < 1.0 && length(vec2(past.x - held.x, past.y - held.y)) + abs(past.z - held.z) > 0.0001) {
        vec2 limit = frame_size - vec2(1.0, 1.0);
        vec2 beside = scale * 2.0;
        float farther = abs(old_state) * (1.0 + 2.0 / 32.0);
        float left = abs(texelFetch(history, ivec2(clamp(old_at - vec2(beside.x, 0.0), vec2(0.0, 0.0), limit)), 0).w);
        float right = abs(texelFetch(history, ivec2(clamp(old_at + vec2(beside.x, 0.0), vec2(0.0, 0.0), limit)), 0).w);
        float up = abs(texelFetch(history, ivec2(clamp(old_at - vec2(0.0, beside.y), vec2(0.0, 0.0), limit)), 0).w);
        float down = abs(texelFetch(history, ivec2(clamp(old_at + vec2(0.0, beside.y), vec2(0.0, 0.0), limit)), 0).w);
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
    float was = ae3d_shaders_upscaletime_brightness(before + vec2(wx, wy)) + ae3d_shaders_upscaletime_brightness(before + vec2(wx, 0.0 - wy)) + ae3d_shaders_upscaletime_brightness(before + vec2(0.0 - wx, wy)) + ae3d_shaders_upscaletime_brightness(before + vec2(0.0 - wx, 0.0 - wy));
    float changed = was * 0.25 - area / area_of;
    float range = high.x - low.x;
    float room = range + 0.02;
    return Told(curve, mean, past, held, knows, frames, clamp((31.0 - 1.0 - kept) / (31.0 - 1.0), 0.0, 1.0), filled, z, own, stays, vec4(vec3(1.0 / (1.0 + frames), old.y / 31.0, 1.0 / kept * 0.5), filled), vec4(vec3(min(knows / usual, 4.0) * 0.25, 1.0 / (scale.x * scale.y), min(length(moved * frame_size), 16.0) * 0.0625), own), vec4(vec3(range, min(length(vec2(past.x - held.x, past.y - held.y)) + abs(past.z - held.z), room * 2.0) / (room * 2.0), clamp((past.x - curve.x) / room, -1.0, 1.0)), clamp((mean.x - curve.x) / room, -1.0, 1.0)), vec4(vec3(abs(held.x - curve.x), nearer, clamp(back / z - 1.0, 0.0, 1.0)), clamp(changed / room, -1.0, 1.0)));
}

vec4 ae3d_neural_leak(vec4 v, float slope) {
    vec4 t = v * slope;
    return vec4(max(v.xyz, t.xyz), max(v.w, t.w));
}

Sixteen ae3d_neural_leak16(Sixteen x, float slope) {
    return Sixteen(ae3d_neural_leak(x.a, slope), ae3d_neural_leak(x.b, slope), ae3d_neural_leak(x.c, slope), ae3d_neural_leak(x.d, slope));
}

mat4 ae3d_neural_block(int at) {
    return mat4(weights[at], weights[(at + 1)], weights[(at + 2)], weights[(at + 3)]);
}

vec4 ae3d_neural_row16(int at, int bias, int ins, Sixteen x) {
    vec4 s = weights[bias] + (ae3d_neural_block(at) * x.a);
    if (ins > 1) {
        s = s + (ae3d_neural_block(at + 4) * x.b);
    }
    if (ins > 2) {
        s = s + (ae3d_neural_block(at + 8) * x.c);
    }
    if (ins > 3) {
        s = s + (ae3d_neural_block(at + 12) * x.d);
    }
    return s;
}

Sixteen ae3d_neural_dense16(int at, int ins, int outs, Sixteen x) {
    int bias = at + ins * outs * 4;
    vec4 a = ae3d_neural_row16(at, bias, ins, x);
    vec4 b = vec4(0.0);
    if (outs > 1) {
        b = ae3d_neural_row16(at + ins * 4, bias + 1, ins, x);
    }
    vec4 c = vec4(0.0);
    if (outs > 2) {
        c = ae3d_neural_row16(at + ins * 8, bias + 2, ins, x);
    }
    vec4 d = vec4(0.0);
    if (outs > 3) {
        d = ae3d_neural_row16(at + ins * 12, bias + 3, ins, x);
    }
    return Sixteen(a, b, c, d);
}

Sixteen ae3d_neural_through16(int at, int ins, int hidden, int outs, float slope, Sixteen x) {
    Sixteen h = ae3d_neural_leak16(ae3d_neural_dense16(at, ins, 4, x), slope);
    int p = at + 4 * (4 * ins + 1);
    int k = 1;
    while (k < 8) {
        if (k >= hidden) {
            break;
        }
        h = ae3d_neural_leak16(ae3d_neural_dense16(p, 4, 4, h), slope);
        p = p + 68;
        k = k + 1;
    }
    return ae3d_neural_dense16(p, 4, outs, h);
}

Sixteen ae3d_neural_sixteen(vec4 a, vec4 b, vec4 c, vec4 d) {
    return Sixteen(a, b, c, d);
}

vec3 ae3d_shaders_taa_unfold(vec3 c) {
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

float ae3d_shaders_upscaletime_shifted(float share, float shift) {
    float odds = share * exp(clamp(shift, -6.0, 6.0));
    return odds / (1.0 - share + odds);
}

vec4 ae3d_shaders_upscaletime_settled(Told t, vec4 say) {
    if (t.stays < 0.5) {
        return vec4(max(ae3d_shaders_taa_unfold(ae3d_shaders_taa_from_ycocg(t.curve)), vec3(0.0, 0.0, 0.0)), ae3d_shaders_upscaletime_keep_state(t.z, 1.0, t.own));
    }
    float filled = clamp(t.filled + say.y, 0.0, 1.0);
    vec3 now = mix(t.curve, t.near, filled);
    float knows = usual * (1.0 - filled) + t.knows * filled;
    float weight = ae3d_shaders_upscaletime_shifted(knows / (knows + t.frames * usual), say.x);
    vec3 held = mix(t.held, t.past, clamp(say.z, 0.0, 1.0));
    float frames = min(knows * (1.0 - weight) / max(weight * usual, 0.00000000000001), t.frames + 1.0);
    return vec4(max(ae3d_shaders_taa_unfold(ae3d_shaders_taa_from_ycocg(mix(held, now, weight))), vec3(0.0, 0.0, 0.0)), ae3d_shaders_upscaletime_keep_state(t.z, min(floor(frames + 1.5), 31.0), t.own));
}

float ae3d_shaders_upscaletime_quad_mean(float x) {
    vec2 at = gl_FragCoord.xy;
    vec2 toward = vec2(0.5, 0.5) - (floor(at) - floor(at * 0.5) * 2.0);
    float across = x + dFdxFine(x) * toward.x;
    return across + dFdyFine(across) * toward.y;
}

layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 FragColor;

void main() {
    Told t = ae3d_shaders_upscaletime_told(uv);
    vec4 say = vec4(vec3(0.0, 0.0, 0.0), 0.0);
    if (learned > 0.5 && t.stays == 1.0 && t.lost > 0.0) {
        Sixteen y = ae3d_neural_through16(0, 4, 2, 1, 0.0, ae3d_neural_sixteen(t.a, t.b, t.c, t.d));
        say = vec4(vec3(y.a.x * t.lost, y.a.y * t.lost, y.a.z * t.lost), 0.0);
    }
    FragColor = ae3d_shaders_upscaletime_settled(t, vec4(vec3(ae3d_shaders_upscaletime_quad_mean(say.x), ae3d_shaders_upscaletime_quad_mean(say.y), ae3d_shaders_upscaletime_quad_mean(say.z)), 0.0));
}
