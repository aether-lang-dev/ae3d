#version 450
// tv_smear: written by ae3d.gpu from its quote.

layout(std140, set = 0, binding = 0) uniform Params {
    vec4 rect;
    float white;
};
layout(set = 0, binding = 1) uniform sampler2D light;

layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 FragColor;

void main() {
    vec3 sum = vec3(0.0, 0.0, 0.0);
    int k = 0;
    while (k < 270) {
        float v = (float(k) + 0.5) / 270.0;
        vec3 c = texture(light, vec2(rect.x + rect.z * uv.x, rect.y + rect.w * v)).rgb;
        sum = sum + max(c * white - vec3(1.0), vec3(0.0));
        k = k + 1;
    }
    FragColor = vec4(min(sum / 270.0, vec3(1000.0)), 1.0);
}
