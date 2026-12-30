#version 450
// hotair: written by ae3d.gpu from its quote.

struct HotAir {
    int count;
    vec4 foot[32];
    vec4 axis[32];
    vec4 drift[32];
    vec4 box[32];
};
layout(std140, set = 0, binding = 0) uniform Params {
    mat4 inv_view_projection;
    vec3 view_pos;
    vec4 layer;
    float mirage;
    vec4 look;
    vec4 grain;
    vec4 eddies;
    vec2 texel;
    mat4 view_projection;
    HotAir air;
};
layout(set = 0, binding = 1) uniform sampler2D depth;

vec4 ae3d_shaders_depth_camera_unproject(mat4 inv_view_projection, vec2 uv, float depth) {
    return (inv_view_projection * vec4(vec3(uv.x * 2.0 - 1.0, uv.y * 2.0 - 1.0, depth), 1.0));
}

vec3 ae3d_shaders_ssao_world_at(mat4 inv_view_projection, vec2 uv, float depth) {
    vec4 world = ae3d_shaders_depth_camera_unproject(inv_view_projection, uv, depth);
    return world.xyz / world.w;
}

float ae3d_shaders_hotair_layer_length(float from, float to, float span, float height) {
    float a = max(from, 0.0) / height;
    float b = max(to, 0.0) / height;
    if (abs(b - a) < 0.001) {
        return span * exp(0.0 - a);
    }
    return span * (exp(0.0 - a) - exp(0.0 - b)) / (b - a);
}

float ae3d_shaders_composite_haze_hash(vec2 p) {
    vec3 a = fract(vec3(p.x, p.y, p.x) * 0.1031);
    vec3 b = a + vec3(dot(a, a.yzx + vec3(33.33)));
    return fract((b.x + b.y) * b.z);
}

float ae3d_shaders_composite_haze_noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f0 = fract(p);
    vec2 f = f0 * f0 * (vec2(3.0) - f0 * 2.0);
    return mix(mix(ae3d_shaders_composite_haze_hash(i), ae3d_shaders_composite_haze_hash(i + vec2(1.0, 0.0)), f.x), mix(ae3d_shaders_composite_haze_hash(i + vec2(0.0, 1.0)), ae3d_shaders_composite_haze_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

vec2 ae3d_shaders_hotair_eddy_ripple(vec2 at, float reach, float lens, float largest, float pixel, vec2 gone) {
    float least = lens * 0.8;
    float level = log2(reach / least);
    float top = floor(level);
    float cells = exp2(top + 1.0);
    float rise = level - top;
    float octave = top;
    vec2 sum = vec2(0.0, 0.0);
    float weight = 0.0;
    int j = 0;
    while (j < 12) {
        float size = reach / cells;
        float far = size / (largest * 0.175);
        if (far > 2.6 && j > 0) {
            break;
        }
        float share = rise * exp(log2(size / lens) * -0.2079 - far * far);
        vec2 q = (at + vec2(gone.x + gone.y * 0.35 * cos(octave * 2.4), gone.y)) * cells + vec2(octave * 37.17);
        float seen = clamp(1.0 / (cells * pixel) - 1.0, 0.0, 1.0);
        vec2 n = vec2(ae3d_shaders_composite_haze_noise(q), ae3d_shaders_composite_haze_noise(q + vec2(17.3, 5.9))) - vec2(0.5);
        sum = sum + n * (sqrt(share) * seen);
        weight = weight + share;
        cells = cells * 0.5;
        rise = 1.0;
        octave = octave - 1.0;
        j = j + 1;
    }
    return sum / sqrt(max(weight, 0.000001));
}

vec2 ae3d_shaders_hotair_air_ripple(vec2 q, float finer) {
    vec2 coarse = vec2(ae3d_shaders_composite_haze_noise(q), ae3d_shaders_composite_haze_noise(q + vec2(17.3, 5.9)));
    vec2 p = q * 2.0 + vec2(41.7, 23.1);
    vec2 fine = vec2(ae3d_shaders_composite_haze_noise(p), ae3d_shaders_composite_haze_noise(p + vec2(17.3, 5.9)));
    return coarse * (1.0 - finer) + fine * finer - vec2(0.5);
}

bool ae3d_shaders_depth_camera_sky(float d) {
    if ((0.0) == 0.0) {
        return d <= 0.0;
    }
    return d >= 0.99999;
}

layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 FragColor;

void main() {
    float d = texture(depth, uv).x;
    vec3 hit = ae3d_shaders_ssao_world_at(inv_view_projection, uv, max(d, 0.000001));
    vec3 ray = hit - view_pos;
    float reach = min(length(ray), 4000.0);
    vec3 dir = normalize(ray);
    vec2 offset = vec2(0.0, 0.0);
    float behind = reach * 0.5;
    if (layer.z > 0.0 || mirage > 0.0) {
        float start = view_pos.y - layer.x;
        float end = start + dir.y * reach;
        float hot = ae3d_shaders_hotair_layer_length(start, end, reach, layer.y);
        vec2 angle = vec2((uv.x * 2.0 - 1.0) * look.x + look.z, (1.0 - uv.y * 2.0) * look.y + look.w);
        vec2 at = angle * grain.x;
        float graze = 0.0 - dir.y;
        vec2 ripple = vec2(0.0, 0.0);
        if (hot > layer.w || graze > 0.0 && graze < mirage * 1.3) {
            if (eddies.x > 0.0) {
                ripple = ae3d_shaders_hotair_eddy_ripple(angle, max(reach, 1.0), eddies.x, eddies.y, 2.0 * look.y * texel.y, vec2(0.0 - eddies.z, 0.0 - eddies.w));
            } else {
                ripple = ae3d_shaders_hotair_air_ripple(vec2(at.x * 0.5 - grain.w, at.y - grain.z), grain.y);
            }
        }
        float wander = layer.z * sqrt(max(hot - layer.w, 0.0) * 0.01) * 4.5;
        offset = vec2(ripple.x * wander / (2.0 * look.x), ripple.y * wander / (2.0 * look.y));
        float low = layer.y * 0.1 + reach * look.y * texel.y;
        if (mirage > 0.0 && graze > 0.0 && graze < mirage * (1.0 + ripple.y * 0.6) && !ae3d_shaders_depth_camera_sky(d) && end < low) {
            vec4 up = (view_projection * vec4(vec3(dir.x, graze, dir.z), 0.0));
            if (up.w > 0.0) {
                vec2 seen = up.xy / up.w * 0.5 + vec2(0.5);
                if (seen.y > 0.0 && seen.y < 1.0) {
                    vec3 there = ae3d_shaders_ssao_world_at(inv_view_projection, seen, max(texture(depth, seen).x, 0.000001));
                    if (length(there - view_pos) > reach) {
                        offset = offset + seen - uv;
                        behind = 0.0;
                    }
                }
            }
        }
    }
    int k = 0;
    while (k < 32) {
        int kk = k;
        k = k + 1;
        if (kk >= air.count) {
            break;
        }
        vec4 box = air.box[kk];
        if (uv.x < box.x || uv.y < box.y || uv.x > box.z || uv.y > box.w) {
            continue;
        }
        vec4 foot = air.foot[kk];
        vec4 axis = air.axis[kk];
        float tall = max(length(axis.xyz), 0.0001);
        vec3 u = axis.xyz / tall;
        vec3 w = view_pos - foot.xyz;
        float slant = dot(dir, u);
        float t = (slant * dot(u, w) - dot(dir, w)) / max(1.0 - slant * slant, 0.0001);
        if (t <= 0.0 || t >= reach) {
            continue;
        }
        float along = (dot(u, w) + t * slant) / tall;
        if (along <= 0.0 || along >= 1.0) {
            continue;
        }
        float radius = foot.w * (1.0 + 0.6 * along);
        vec3 aside = view_pos + dir * t - (foot.xyz + u * (along * tall));
        float across = length(aside) / max(radius, 0.0001);
        if (across >= 1.0) {
            continue;
        }
        float side = dot(aside, cross(dir, u)) < 0.0 ? 0.0 - across : across;
        float amount = axis.w * smoothstep(0.0, 0.08, along) * (1.0 - along) * (1.0 - across * across) * clamp((reach - t) / max(radius, 0.0001), 0.0, 1.0);
        vec2 q = vec2(side * 3.0 + air.drift[kk].y * 7.1, along * 7.0 - air.drift[kk].x) * 2.3;
        vec2 n = vec2(ae3d_shaders_composite_haze_noise(q), ae3d_shaders_composite_haze_noise(q + vec2(17.3, 5.9))) - vec2(0.5);
        offset = offset + n * (amount * radius / (t * look.x) * 0.5 * 0.18);
        behind = max(behind, t);
    }
    if (offset.x != 0.0 || offset.y != 0.0) {
        vec3 there = ae3d_shaders_ssao_world_at(inv_view_projection, uv + offset, max(texture(depth, uv + offset).x, 0.000001));
        if (length(there - view_pos) < behind) {
            offset = vec2(0.0, 0.0);
        }
    }
    FragColor = vec4(vec3(offset.x, offset.y, 0.0), 1.0);
}
