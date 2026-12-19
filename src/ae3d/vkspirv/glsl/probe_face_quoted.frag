#version 450
// probe_face: written by ae3d.gpu from its quote.

layout(std140, set = 0, binding = 0) uniform Params {
    vec3 front;
    vec3 right;
    vec3 up;
};
layout(set = 0, binding = 1) uniform sampler2D face;

vec3 ae3d_shaders_skyprobe_oct_decode(vec2 p) {
    vec3 d = vec3(p.x, 1.0 - abs(p.x) - abs(p.y), p.y);
    if (d.y < 0.0) {
        d = vec3((1.0 - abs(d.z)) * (d.x >= 0.0 ? 1.0 : -1.0), d.y, (1.0 - abs(d.x)) * (d.z >= 0.0 ? 1.0 : -1.0));
    }
    return normalize(d);
}

vec3 ae3d_shaders_skyprobe_oct_texel_direction(vec2 uv, float size) {
    float px = (uv.x * size - 1.0) / (size - 2.0) * 2.0 - 1.0;
    float py = (uv.y * size - 1.0) / (size - 2.0) * 2.0 - 1.0;
    if (px > 1.0) {
        px = 2.0 - px;
        py = -py;
    }
    if (px < -1.0) {
        px = -2.0 - px;
        py = -py;
    }
    if (py > 1.0) {
        py = 2.0 - py;
        px = -px;
    }
    if (py < -1.0) {
        py = -2.0 - py;
        px = -px;
    }
    return ae3d_shaders_skyprobe_oct_decode(vec2(px, py));
}

layout(location = 0) in vec2 uv_in;
layout(location = 0) out vec4 FragColor;

void main() {
    vec2 fc = gl_FragCoord.xy;
    vec2 extent = vec2(textureSize(face, 0));
    float side = max(256.0, extent.x);
    vec3 d = ae3d_shaders_skyprobe_oct_texel_direction(vec2(fc.x / side, fc.y / side), 256.0);
    float ahead = dot(d, front);
    float across = dot(d, right);
    float above = dot(d, up);
    if (ahead < max(abs(across), abs(above))) {
        discard;
    }
    FragColor = vec4(textureLod(face, vec2(across / ahead * 0.5 + 0.5, 0.5 - above / ahead * 0.5), 0.0).rgb, 1.0);
}
