#version 450
// env_capture: written by ae3d.gpu from its quote.

layout(std140, set = 0, binding = 0) uniform Params {
    float half_v;
    float yaw;
    float lod;
    float intensity;
    float share;
    float second_half_v;
    float second_lod;
    float second_intensity;
};
layout(set = 0, binding = 1) uniform sampler2D env;
layout(set = 0, binding = 2) uniform sampler2D second;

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

vec2 ae3d_shaders_envmap_equirect_uv(vec3 d, float half_v, float yaw) {
    float u = (atan(d.z, d.x) + 3.14159265 - yaw) / 6.28318531;
    float v = (asin(clamp(d.y, -1.0, 1.0)) + 1.57079633) / 3.14159265;
    return vec2(u, clamp(v, half_v, 1.0 - half_v));
}

layout(location = 0) in vec2 uv_in;
layout(location = 0) out vec4 FragColor;

void main() {
    vec2 fc = gl_FragCoord.xy;
    vec3 dir = ae3d_shaders_skyprobe_oct_texel_direction(vec2(fc.x / 256.0, fc.y / 256.0), 256.0);
    vec3 light = textureLod(env, ae3d_shaders_envmap_equirect_uv(dir, half_v, yaw), lod).rgb * intensity;
    if (share > 0.0) {
        vec3 other = textureLod(second, ae3d_shaders_envmap_equirect_uv(dir, second_half_v, yaw), second_lod).rgb * second_intensity;
        light = light * (1.0 - share) + other * share;
    }
    FragColor = vec4(max(light, vec3(0.0)), 1.0);
}
