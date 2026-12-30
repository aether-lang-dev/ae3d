#version 450
// half_depth: written by ae3d.gpu from its quote.

layout(set = 0, binding = 0) uniform sampler2D depth;

bool ae3d_shaders_depth_camera_behind(float d, float surface, float tolerance) {
    if ((0.0) == 0.0) {
        return d < surface - tolerance;
    }
    return d > surface + tolerance;
}

layout(location = 0) in vec2 uv;

void main() {
    vec2 here = floor(gl_FragCoord.xy);
    vec2 last = vec2(textureSize(depth, 0)) - vec2(1.0);
    float near = texelFetch(depth, ivec2(clamp(here * 2.0, vec2(0.0), last)), 0).x;
    float far = near;
    for (int i = 1; i < 4; i += 1) {
        float d = texelFetch(depth, ivec2(clamp(here * 2.0 + vec2(float((i & 1)), float((i >> 1))), vec2(0.0), last)), 0).x;
        if (ae3d_shaders_depth_camera_behind(d, far, 0.0)) {
            far = d;
        }
        if (ae3d_shaders_depth_camera_behind(near, d, 0.0)) {
            near = d;
        }
    }
    if ((int(here.x) + int(here.y) & 1) == 0) {
        gl_FragDepth = near;
        return;
    }
    gl_FragDepth = far;
}
