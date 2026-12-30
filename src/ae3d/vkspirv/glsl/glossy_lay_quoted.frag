#version 450
// glossy_lay: written by ae3d.gpu from its quote.

layout(set = 0, binding = 0) uniform sampler2D signal;
layout(set = 0, binding = 1) uniform sampler2D weight;

vec3 ae3d_shaders_upscaletime_read_state(float kept) {
    float size = max(abs(kept), 0.00006);
    float base = exp2(floor(log2(size) + 0.0001));
    float bits = clamp(floor((size / base - 1.0) * 1024.0 + 0.5), 0.0, 1023.0);
    float rung = floor(bits / 32.0);
    float own = 0.0;
    if (kept < 0.0) {
        own = 1.0;
    }
    return vec3(base * (1.0 + (rung + 0.5) / 32.0), bits - rung * 32.0, own);
}

layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 FragColor;

void main() {
    vec2 here = floor(uv * vec2(textureSize(signal, 0)));
    vec4 light = texelFetch(signal, ivec2(here), 0);
    if (ae3d_shaders_upscaletime_read_state(light.w).y < 0.5) {
        FragColor = vec4(vec3(0.0, 0.0, 0.0), 0.0);
        return;
    }
    vec3 root = texelFetch(weight, ivec2(here), 0).rgb;
    FragColor = vec4(light.rgb * root * root, 0.0);
}
