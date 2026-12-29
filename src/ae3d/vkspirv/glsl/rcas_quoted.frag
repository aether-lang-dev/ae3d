#version 450
// rcas: written by ae3d.gpu from its quote.

layout(std140, set = 0, binding = 0) uniform Params {
    vec2 size;
    float sharpness;
    float exposure;
};
layout(set = 0, binding = 1) uniform sampler2D screen;

vec3 ae3d_shaders_upscale_root3(vec3 c) {
    return vec3(sqrt(max(c.x, 0.0)), sqrt(max(c.y, 0.0)), sqrt(max(c.z, 0.0)));
}

vec3 ae3d_shaders_upscale_tap_root(sampler2D screen, vec2 p, vec2 size) {
    vec2 q = clamp(p, vec2(0.0, 0.0), size - vec2(1.0, 1.0));
    return ae3d_shaders_upscale_root3(texelFetch(screen, ivec2(q), 0).rgb);
}

vec3 ae3d_shaders_upscale_square3(vec3 c) {
    return vec3(c.x * c.x, c.y * c.y, c.z * c.z);
}

float ae3d_shaders_upscale_luma_of(vec3 c) {
    return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

float ae3d_shaders_upscale_sharpen_value(float c, float n, float e, float s, float w, float lobe) {
    float mn = min(c, min(min(n, e), min(s, w)));
    float mx = max(c, max(max(n, e), max(s, w)));
    float range = mx - mn;
    float hi = mx + range * 0.1;
    float lo = max(mn - range * 0.25, 0.0);
    float around = n + e + s + w;
    float up = (hi - c) / max(4.0 * hi - around, 0.00000001);
    float down = 1000.0;
    if (around - 4.0 * lo > 0.00000001) {
        down = (c - lo) / (around - 4.0 * lo);
    }
    float l = max(min(lobe, min(up, down)), 0.0);
    return (c - l * around) / (1.0 - 4.0 * l);
}

float ae3d_shaders_upscale_sharpen_room(float c, float n, float e, float s, float w) {
    return 1.1 * max(max(c, max(max(n, e), max(s, w))), 0.00000001) / max(c, 0.00000001);
}

float ae3d_shaders_upscale_sharpen_by(vec3 c, vec3 n, vec3 e, vec3 s, vec3 w, float lobe, float white) {
    float luma = ae3d_shaders_upscale_luma_of(c);
    float top = max(white, 2.0 * luma);
    float made = ae3d_shaders_upscale_sharpen_value(luma, min(ae3d_shaders_upscale_luma_of(n), top), min(ae3d_shaders_upscale_luma_of(e), top), min(ae3d_shaders_upscale_luma_of(s), top), min(ae3d_shaders_upscale_luma_of(w), top), lobe);
    return min(made / max(luma, 0.00000001), min(ae3d_shaders_upscale_sharpen_room(c.x, n.x, e.x, s.x, w.x), min(ae3d_shaders_upscale_sharpen_room(c.y, n.y, e.y, s.y, w.y), ae3d_shaders_upscale_sharpen_room(c.z, n.z, e.z, s.z, w.z))));
}

layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 FragColor;

void main() {
    vec2 p = gl_FragCoord.xy - vec2(0.5, 0.5);
    vec3 c = ae3d_shaders_upscale_tap_root(screen, p, size);
    vec3 n = ae3d_shaders_upscale_tap_root(screen, p + vec2(0.0, -1.0), size);
    vec3 e = ae3d_shaders_upscale_tap_root(screen, p + vec2(1.0, 0.0), size);
    vec3 s = ae3d_shaders_upscale_tap_root(screen, p + vec2(0.0, 1.0), size);
    vec3 w = ae3d_shaders_upscale_tap_root(screen, p + vec2(-1.0, 0.0), size);
    float lobe = clamp(sharpness, 0.0, 1.0) * 0.2;
    float white = inversesqrt(max(exposure, 0.00000001));
    FragColor = vec4(ae3d_shaders_upscale_square3(c * ae3d_shaders_upscale_sharpen_by(c, n, e, s, w, lobe, white)), 1.0);
}
