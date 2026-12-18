#version 410 core
// depth_resolve: written by ae3d.gpu from its quote.

uniform int samples;
uniform sampler2DMS depth;

in vec2 uv;

void main() {
    float nearest = (1.0);
    int s = 0;
    while (s < samples) {
        float sample_depth = texelFetch(depth, ivec2(gl_FragCoord.xy), s).x;
        if ((1.0) == 0.0) {
            nearest = max(nearest, sample_depth);
        } else {
            nearest = min(nearest, sample_depth);
        }
        s = s + 1;
    }
    gl_FragDepth = nearest;
}
