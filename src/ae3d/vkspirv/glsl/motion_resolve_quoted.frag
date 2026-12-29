#version 450
// motion_resolve: written by ae3d.gpu from its quote.

layout(std140, set = 0, binding = 0) uniform Params {
    int samples;
};
layout(set = 0, binding = 1) uniform sampler2DMS depth;
layout(set = 0, binding = 2) uniform sampler2DMS motion;

bool ae3d_shaders_depth_camera_behind(float d, float surface, float tolerance) {
    if ((0.0) == 0.0) {
        return d < surface - tolerance;
    }
    return d > surface + tolerance;
}

layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 FragColor;

void main() {
    float nearest = texelFetch(depth, ivec2(gl_FragCoord.xy), 0).x;
    vec4 moved = texelFetch(motion, ivec2(gl_FragCoord.xy), 0);
    int s = 1;
    while (s < samples) {
        float d = texelFetch(depth, ivec2(gl_FragCoord.xy), s).x;
        if (ae3d_shaders_depth_camera_behind(nearest, d, 0.0)) {
            nearest = d;
            moved = texelFetch(motion, ivec2(gl_FragCoord.xy), s);
        }
        s = s + 1;
    }
    FragColor = moved;
}
