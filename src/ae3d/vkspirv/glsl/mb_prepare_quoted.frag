#version 450
// mb_prepare: written by ae3d.gpu from its quote.

layout(std140, set = 0, binding = 0) uniform Params {
    vec2 screen_size;
    float scale;
    float max_px;
    vec2 depth_w;
};
layout(set = 0, binding = 1) uniform sampler2D velocity;
layout(set = 0, binding = 2) uniform sampler2D depth;

vec2 ae3d_shaders_motionblur_streak(vec2 v, vec2 screen_size, float scale, float max_px) {
    vec2 h = vec2(v.x * screen_size.x, v.y * screen_size.y) * (scale * 0.5);
    float len = length(h);
    float most = max_px * 0.5;
    if (len > most) {
        return h * (most / len);
    }
    return h;
}

bool ae3d_shaders_depth_camera_sky(float d) {
    if ((0.0) == 0.0) {
        return d <= 0.0;
    }
    return d >= 0.99999;
}

float ae3d_shaders_motionblur_scene_depth(sampler2D depth, vec2 p, vec2 depth_w) {
    float d = texelFetch(depth, ivec2(p), 0).x;
    if (ae3d_shaders_depth_camera_sky(d)) {
        return 60000.0;
    }
    return 1.0 / max(abs(depth_w.x * d + depth_w.y), 0.0000001);
}

layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 FragColor;

void main() {
    vec2 p = floor(gl_FragCoord.xy);
    float len = length(ae3d_shaders_motionblur_streak(texelFetch(velocity, ivec2(p), 0).xy, screen_size, scale, max_px));
    FragColor = vec4(vec3(len, min(ae3d_shaders_motionblur_scene_depth(depth, p, depth_w), 60000.0), 0.0), 1.0);
}
