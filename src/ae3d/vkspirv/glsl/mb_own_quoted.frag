#version 450
// mb_own: written by ae3d.gpu from its quote.

layout(std140, set = 0, binding = 0) uniform Params {
    float camera;
    vec2 nudge;
    mat4 last_from_now;
};
layout(set = 0, binding = 1) uniform sampler2D velocity;
layout(set = 0, binding = 2) uniform sampler2D depth;

bool ae3d_shaders_depth_camera_sky(float d) {
    if ((0.0) == 0.0) {
        return d <= 0.0;
    }
    return d >= 0.99999;
}

vec3 ae3d_shaders_upscaletime_last_place(mat4 last_from_now, vec2 uv, float z) {
    vec4 c = (last_from_now * vec4(vec3(uv.x * 2.0 - 1.0, uv.y * 2.0 - 1.0, z), 1.0));
    float w = max(c.w, 0.0000001);
    return vec3(c.x / w * 0.5 + 0.5, c.y / w * 0.5 + 0.5, w);
}

layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 FragColor;

void main() {
    vec2 p = floor(gl_FragCoord.xy);
    vec2 moved = texelFetch(velocity, ivec2(p), 0).xy;
    float d = texelFetch(depth, ivec2(p), 0).x;
    if (ae3d_shaders_depth_camera_sky(d)) {
        FragColor = vec4(vec3(moved.x * camera, moved.y * camera, 0.0), 1.0);
        return;
    }
    vec2 size = vec2(textureSize(velocity, 0));
    vec2 here = vec2((p.x + 0.5) / size.x, (p.y + 0.5) / size.y);
    vec2 stood = here - nudge - ae3d_shaders_upscaletime_last_place(last_from_now, here, d).xy;
    vec2 left = moved - stood * (1.0 - camera);
    FragColor = vec4(vec3(left.x, left.y, 0.0), 1.0);
}
