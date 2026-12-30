#version 450
// mb_own: written by ae3d.gpu from its quote.

layout(std140, set = 0, binding = 0) uniform Params {
    vec2 nudge;
    mat4 last_from_now;
    float camera;
};
layout(set = 0, binding = 1) uniform sampler2D velocity;
layout(set = 0, binding = 2) uniform sampler2D depth;

vec3 ae3d_shaders_upscaletime_last_place(mat4 last_from_now, vec2 uv, float z) {
    vec4 c = (last_from_now * vec4(vec3(uv.x * 2.0 - 1.0, uv.y * 2.0 - 1.0, z), 1.0));
    float w = max(c.w, 0.0000001);
    return vec3(c.x / w * 0.5 + 0.5, c.y / w * 0.5 + 0.5, w);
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
    vec2 p = floor(gl_FragCoord.xy);
    vec2 moved = texelFetch(velocity, ivec2(p), 0).xy;
    vec2 size = vec2(textureSize(velocity, 0));
    vec2 stood = vec2(0.0, 0.0);
    vec2 least = vec2(1000.0, 1000.0);
    vec2 most = vec2(0.0 - 1000.0, 0.0 - 1000.0);
    int k = 0;
    while (k < 5) {
        vec2 aside = vec2(0.0, 0.0);
        if (k == 1) {
            aside = vec2(1.0, 0.0);
        }
        if (k == 2) {
            aside = vec2(0.0 - 1.0, 0.0);
        }
        if (k == 3) {
            aside = vec2(0.0, 1.0);
        }
        if (k == 4) {
            aside = vec2(0.0, 0.0 - 1.0);
        }
        vec2 q = clamp(p + aside, vec2(0.0, 0.0), size - vec2(1.0, 1.0));
        float d = texelFetch(depth, ivec2(q), 0).x;
        vec2 here = vec2((q.x + 0.5) / size.x, (q.y + 0.5) / size.y);
        vec2 goes = here - nudge - ae3d_shaders_upscaletime_last_place(last_from_now, here, d).xy;
        if (length(goes * size) < 0.004) {
            goes = vec2(0.0, 0.0);
        }
        if (k == 0) {
            stood = goes;
        }
        least = vec2(min(least.x, goes.x), min(least.y, goes.y));
        most = vec2(max(most.x, goes.x), max(most.y, goes.y));
        if (ae3d_shaders_depth_camera_sky(d)) {
            least = vec2(min(least.x, 0.0), min(least.y, 0.0));
            most = vec2(max(most.x, 0.0), max(most.y, 0.0));
        }
        k = k + 1;
    }
    vec2 near = vec2(abs(moved.x) / 1024.0 + 0.004 / size.x, abs(moved.y) / 1024.0 + 0.004 / size.y);
    vec2 left = moved - stood * (1.0 - camera);
    if (moved.x >= least.x - near.x && moved.x <= most.x + near.x && moved.y >= least.y - near.y && moved.y <= most.y + near.y) {
        left = moved * camera;
    }
    FragColor = vec4(vec3(left.x, left.y, 0.0), 1.0);
}
