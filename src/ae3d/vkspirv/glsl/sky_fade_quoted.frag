#version 450
// sky_fade: written by ae3d.gpu from its quote.

layout(std140, set = 0, binding = 0) uniform Params {
    float level;
    float share;
};
layout(set = 0, binding = 1) uniform sampler2D made;

layout(location = 0) in vec2 uv_in;
layout(location = 0) out vec4 FragColor;

void main() {
    vec2 fc = gl_FragCoord.xy;
    FragColor = vec4(texelFetch(made, ivec2(floor(fc.x), floor(fc.y)), int(level)).rgb, share);
}
