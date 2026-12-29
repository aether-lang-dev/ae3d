#version 450
// motion_kept: written by ae3d.gpu from its quote.

layout(set = 0, binding = 0) uniform sampler2D velocity;

layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 FragColor;

void main() {
    vec4 moved = texelFetch(velocity, ivec2(floor(uv * vec2(textureSize(velocity, 0)))), 0);
    FragColor = vec4(vec3(moved.x, moved.y, 0.0), 1.0);
}
