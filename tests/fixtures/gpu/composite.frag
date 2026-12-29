#version 450
// composite: written by ae3d.gpu from its quote.

struct Haze {
    int count;
    vec4 column[4];
    vec4 shape[4];
};
layout(std140, set = 0, binding = 0) uniform Params {
    Haze haze;
    int capture_channel;
    mat4 view_projection;
    int bend_on;
    int bloom_on;
    float bloom_intensity;
    int dof_on;
    int lens_on;
    float frame_exposure;
    int tone_mapper;
    int grade_on;
    vec2 grade_steps;
    float grade_mix;
};
layout(set = 0, binding = 1) uniform sampler2D bend;
layout(set = 0, binding = 2) uniform sampler2D screen;
layout(set = 0, binding = 3) uniform sampler2D bloom;
layout(set = 0, binding = 4) uniform sampler2D dof;
layout(set = 0, binding = 5) uniform sampler2D lens;
layout(set = 0, binding = 6) uniform sampler3D grade_a;
layout(set = 0, binding = 7) uniform sampler3D grade_b;

struct HazePoint {
    vec2 at;
    float w;
};

struct GradeTaps {
    vec3 low;
    vec3 high;
    float share;
};

HazePoint ae3d_shaders_composite_haze_screen(mat4 view_projection, vec3 p) {
    vec4 c = (view_projection * vec4(p, 1.0));
    return HazePoint(c.xy / max(c.w, 0.0001) * 0.5 + vec2(0.5), c.w);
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

vec3 ae3d_shaders_composite_pbr_neutral(vec3 x) {
    vec3 c = max(x, vec3(0.0));
    float low = min(c.x, min(c.y, c.z));
    float pedestal = low < 0.08 ? low - 6.25 * low * low : 0.04;
    vec3 base = c - vec3(pedestal);
    float peak = max(base.x, max(base.y, base.z));
    if (peak <= 0.76) {
        return base;
    }
    float target = 1.0 - 0.0576 / (peak - 0.52);
    float white = 1.0 - 1.0 / (1.0 + 0.15 * (peak - target));
    return mix(base * (target / peak), vec3(target), white);
}

vec3 ae3d_shaders_composite_aces(vec3 x) {
    return clamp(x * (x * 2.51 + vec3(0.03)) / (x * (x * 2.43 + vec3(0.59)) + vec3(0.14)), vec3(0.0), vec3(1.0));
}

float ae3d_shaders_composite_srgb_encode(float c) {
    return c <= 0.0031308 ? c * 12.92 : 1.055 * pow(c, 1.0 / 2.4) - 0.055;
}

GradeTaps ae3d_shaders_composite_grade_taps(vec3 colour, float steps) {
    vec3 p = colour * (steps - 1.0);
    vec3 cell = min(floor(p), vec3(steps - 2.0));
    vec3 f = p - cell;
    float most = max(f.x, max(f.y, f.z));
    float least = min(f.x, min(f.y, f.z));
    float middle = f.x + f.y + f.z - most - least;
    vec3 over = vec3(step(f.y, f.x), step(f.z, f.y), step(f.x, f.z));
    vec3 under = vec3(1.0 - over.z, 1.0 - over.x, 1.0 - over.y);
    vec3 second = min(over, under);
    vec3 third = max(over, under);
    vec3 low = cell + second * ((most - middle) / max(1.0 - middle, 1e-6));
    vec3 high = cell + third + (vec3(1.0) - third) * (least / max(middle, 1e-6));
    return GradeTaps((low + vec3(0.5)) / steps, (high + vec3(0.5)) / steps, middle);
}

layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 FragColor;

void main() {
    vec2 at = uv;
    if (haze.count > 0 && capture_channel == 0) {
        vec2 offset = vec2(0.0, 0.0);
        int k = 0;
        while (k < 4) {
            int kk = k;
            k = k + 1;
            if (kk >= haze.count) {
                break;
            }
            vec4 column = haze.column[kk];
            vec4 shape = haze.shape[kk];
            HazePoint hb = ae3d_shaders_composite_haze_screen(view_projection, column.xyz);
            HazePoint ht = ae3d_shaders_composite_haze_screen(view_projection, column.xyz + vec3(0.0, shape.x, 0.0));
            if (hb.w <= 0.0 || ht.w <= 0.0) {
                continue;
            }
            vec2 b = hb.at;
            vec2 axis = ht.at - b;
            float len2 = dot(axis, axis);
            if (len2 < 1e-10) {
                continue;
            }
            float along = dot(uv - b, axis) / len2;
            float width = column.w * abs(view_projection[0][0]) / hb.w * 0.5 * (1.0 + 0.6 * along);
            float across = abs(uv.x - (b.x + axis.x * along)) / max(width, 1e-6);
            if (along < 0.0 || along > 1.0 || across > 1.0) {
                continue;
            }
            float amount = shape.y * smoothstep(0.0, 0.08, along) * (1.0 - along) * (1.0 - across * across);
            vec2 q = vec2(across * 3.0 + float(kk) * 7.1, along * 7.0 - shape.z);
            vec2 n = vec2(ae3d_shaders_composite_haze_noise(q * 2.3), ae3d_shaders_composite_haze_noise(q * 2.3 + vec2(17.3, 5.9))) - vec2(0.5);
            offset = offset + n * amount * width * 0.18;
        }
        at = at + offset;
    }
    if (bend_on != 0 && capture_channel == 0) {
        at = at + texture(bend, uv).xy;
    }
    vec3 radiance = texture(screen, at).rgb;
    if (capture_channel != 0) {
        FragColor = vec4(radiance, 1.0);
        return;
    }
    if (bloom_on != 0) {
        radiance = radiance + texture(bloom, at).rgb * bloom_intensity;
    }
    if (dof_on != 0) {
        vec4 focused = texture(dof, at);
        radiance = radiance + (focused.rgb - texture(screen, at).rgb) * focused.w;
    }
    if (lens_on != 0) {
        vec4 over = texture(lens, uv);
        radiance = radiance * over.w + over.rgb;
    }
    vec3 exposed = radiance * frame_exposure;
    vec3 shown = tone_mapper == 1 ? ae3d_shaders_composite_pbr_neutral(exposed) : ae3d_shaders_composite_aces(exposed);
    shown = vec3(ae3d_shaders_composite_srgb_encode(shown.x), ae3d_shaders_composite_srgb_encode(shown.y), ae3d_shaders_composite_srgb_encode(shown.z));
    if (grade_on != 0) {
        GradeTaps in_a = ae3d_shaders_composite_grade_taps(shown, grade_steps.x);
        vec3 graded = mix(texture(grade_a, in_a.low).rgb, texture(grade_a, in_a.high).rgb, in_a.share);
        if (grade_mix > 0.0) {
            GradeTaps in_b = ae3d_shaders_composite_grade_taps(shown, grade_steps.y);
            vec3 toward = mix(texture(grade_b, in_b.low).rgb, texture(grade_b, in_b.high).rgb, in_b.share);
            graded = mix(graded, toward, grade_mix);
        }
        shown = graded;
    }
    float noise = fract(sin(dot(gl_FragCoord.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
    FragColor = vec4(shown + vec3(noise / 255.0), 1.0);
}
