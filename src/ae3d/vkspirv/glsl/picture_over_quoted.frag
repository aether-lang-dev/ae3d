#version 450
// picture_over: written by ae3d.gpu from its quote.

layout(std140, set = 0, binding = 0) uniform Params {
    float turned;
    float opacity;
};
layout(set = 0, binding = 1) uniform sampler2D picture;

layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 FragColor;

void main() {
    FragColor = texture(picture, vec2(uv.x, uv.y + turned * (1.0 - 2.0 * uv.y))) * opacity;
}
