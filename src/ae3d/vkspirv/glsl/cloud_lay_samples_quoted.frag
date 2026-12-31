#version 450
// cloud_lay_samples: written by ae3d.gpu from its quote.

layout(std140, set = 0, binding = 0) uniform Params {
    vec2 depth_w;
};
layout(set = 0, binding = 1) uniform sampler2DMS depth;
layout(set = 0, binding = 2) uniform sampler2D cloud;
layout(set = 0, binding = 3) uniform sampler2D motion;
layout(set = 0, binding = 4) uniform sampler2D small;

struct Over {
    vec4 colour;
    vec4 velocity;
};

float ae3d_shaders_cloudlay_same_surface(float here, float there) {
    float apart = abs(there - here) / max(min(abs(there), abs(here)), 0.000001) * 20.0;
    float off = 1.0 + apart * apart;
    return 1.0 / (off * off);
}

vec4 ae3d_shaders_skydome_of_most(vec2 v, float cover) {
    return vec4(vec3(v.x, v.y, 0.0), cover > 0.5 ? 1.0 : 0.0);
}

Over ae3d_shaders_cloudlay_laid_over(sampler2D cloud, sampler2D motion, sampler2D small, vec2 depth_w, vec2 at, float away) {
    vec2 from = at * 0.5 - vec2(0.5);
    vec2 corner = floor(from);
    vec2 part = from - corner;
    vec2 last = vec2(textureSize(small, 0)) - vec2(1.0);
    vec4 sum = vec4(vec3(0.0, 0.0, 0.0), 0.0);
    float total = 0.0;
    float most = 0.0;
    vec2 moved = vec2(0.0, 0.0);
    for (int i = 0; i < 4; i += 1) {
        vec2 off = vec2(float((i & 1)), float((i >> 1)));
        vec2 texel = clamp(corner + off, vec2(0.0), last);
        float wx = (i & 1) == 0 ? 1.0 - part.x : part.x;
        float wy = i < 2 ? 1.0 - part.y : part.y;
        float there = 1.0 / (texelFetch(small, ivec2(texel), 0).x * depth_w.x + depth_w.y);
        float weight = (wx * wy + 0.001) * ae3d_shaders_cloudlay_same_surface(away, there);
        sum = sum + texelFetch(cloud, ivec2(texel), 0) * weight;
        total = total + weight;
        if (weight > most) {
            most = weight;
            moved = texelFetch(motion, ivec2(texel), 0).xy;
        }
    }
    vec4 mean = sum / max(total, 0.000000000001);
    vec4 motion_out = ae3d_shaders_skydome_of_most(moved, moved.x < 500.0 ? 1.0 - mean.w : 0.0);
    return Over(vec4(mean.rgb, 1.0 - mean.w), motion_out * motion_out.w);
}

layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 out_colour;
layout(location = 1) out vec4 out_velocity;

void main() {
    vec2 pixel = floor(gl_FragCoord.xy) + vec2(0.5);
    float away = 1.0 / (texelFetch(depth, ivec2(pixel), int(gl_SampleID)).x * depth_w.x + depth_w.y);
    Over laid = ae3d_shaders_cloudlay_laid_over(cloud, motion, small, depth_w, pixel, away);
    if (laid.colour.w + laid.colour.x + laid.colour.y + laid.colour.z < 0.0005) {
        discard;
    }
    out_colour = laid.colour;
    out_velocity = laid.velocity;
}
