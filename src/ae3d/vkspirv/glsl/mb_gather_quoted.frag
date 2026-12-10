#version 450
// mb_gather: written by ae3d.gpu from its quote.

layout(std140, set = 0, binding = 0) uniform Params {
    vec2 screen_size;
    vec2 motion_scale;
    float tile;
    float samples;
};
layout(set = 0, binding = 1) uniform sampler2D screen;
layout(set = 0, binding = 2) uniform sampler2D neighbour;
layout(set = 0, binding = 3) uniform sampler2D pixels;

vec2 ae3d_shaders_motionblur_motion_pixel(vec2 p, vec2 motion_scale) {
    return floor(vec2((p.x + 0.5) * motion_scale.x, (p.y + 0.5) * motion_scale.y));
}

float ae3d_shaders_ssao_dither(vec2 pixel) {
    return fract(52.9829189 * fract(dot(pixel, vec2(0.06711056, 0.00583715))));
}

float ae3d_shaders_motionblur_in_front(float a, float b) {
    return clamp(1.0 - (a - b) / (0.01 * max(max(a, b), 0.0001)), 0.0, 1.0);
}

float ae3d_shaders_motionblur_cover(float dist, float reach, float span) {
    if (dist < 0.5) {
        return 0.0;
    }
    return clamp(reach - dist + 0.5, 0.0, 1.0) * span / max(2.0 * reach, span);
}

layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 FragColor;

void main() {
    vec2 px = floor(gl_FragCoord.xy);
    vec4 own = texelFetch(screen, ivec2(px), 0);
    vec2 last = screen_size - vec2(1.0, 1.0);
    vec2 tiles_last = vec2(textureSize(neighbour, 0)) - vec2(1.0, 1.0);
    vec2 mx = ae3d_shaders_motionblur_motion_pixel(px, motion_scale);
    vec4 near = texelFetch(neighbour, ivec2(clamp(floor(mx * (1.0 / tile)), vec2(0.0, 0.0), tiles_last)), 0);
    bool alike = near.z >= length(near.xy) * 0.9;
    vec2 reach = vec2(near.x / motion_scale.x, near.y / motion_scale.y);
    float reach_len = length(reach);
    if (reach_len < 0.5) {
        FragColor = own;
        return;
    }
    float turn = ae3d_shaders_ssao_dither(px + vec2(0.5, 0.5)) - 0.5;
    if (alike) {
        vec3 even = vec3(0.0, 0.0, 0.0);
        float j = 0.0;
        while (j < samples) {
            float t = -1.0 + 2.0 * (j + 0.5 + turn) / samples;
            even = even + texelFetch(screen, ivec2(clamp(floor(px + vec2(0.5, 0.5) + reach * t), vec2(0.0, 0.0), last)), 0).rgb;
            j = j + 1.0;
        }
        FragColor = vec4(even * (1.0 / samples), own.w);
        return;
    }
    vec4 mine = texelFetch(pixels, ivec2(mx), 0);
    float len_x = mine.x;
    float z_x = mine.y;
    float span = 2.0 * reach_len / samples;
    vec3 sum = vec3(0.0, 0.0, 0.0);
    float seen = 0.0;
    float i = 0.0;
    while (i < samples) {
        float t = -1.0 + 2.0 * (i + 0.5 + turn) / samples;
        vec2 p = clamp(floor(px + vec2(0.5, 0.5) + reach * t), vec2(0.0, 0.0), last);
        float dist = length(p - px);
        vec4 theirs = texelFetch(pixels, ivec2(ae3d_shaders_motionblur_motion_pixel(p, motion_scale)), 0);
        float front = ae3d_shaders_motionblur_in_front(theirs.y, z_x);
        float w = front * ae3d_shaders_motionblur_cover(dist, theirs.x, span) + (1.0 - front) * ae3d_shaders_motionblur_cover(dist, len_x, span);
        sum = sum + texelFetch(screen, ivec2(p), 0).rgb * w;
        seen = seen + w;
        i = i + 1.0;
    }
    if (seen > 1.0) {
        sum = sum * (1.0 / seen);
        seen = 1.0;
    }
    FragColor = vec4(sum + own.rgb * (1.0 - seen), own.w);
}
