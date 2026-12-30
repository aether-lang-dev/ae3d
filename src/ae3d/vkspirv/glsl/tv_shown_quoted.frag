#version 450
// tv_shown: written by ae3d.gpu from its quote.

layout(std140, set = 0, binding = 0) uniform Params {
    vec4 rect;
    float sides;
    vec4 tube;
    vec4 size;
};
layout(set = 0, binding = 1) uniform sampler2D frame;
layout(set = 0, binding = 2) uniform sampler2D even;
layout(set = 0, binding = 3) uniform sampler2D odd;

layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 FragColor;

void main() {
    vec2 at = vec2((uv.x - rect.x) / rect.z, (uv.y - rect.y) / rect.w);
    if (at.x < 0.0 || at.x > 1.0 || at.y < 0.0 || at.y > 1.0) {
        FragColor = vec4(texture(frame, uv).rgb * sides, 1.0);
        return;
    }
    float row = at.y * tube.x - 0.5;
    float first = floor(row) - 1.0;
    vec3 sum = vec3(0.0, 0.0, 0.0);
    int k = 0;
    while (k < 4) {
        float r = first + float(k);
        k = k + 1;
        if (r < 0.0 || r >= tube.x) {
            continue;
        }
        float line = floor(r * 0.5);
        vec2 p = vec2(at.x, (line + 0.5) * size.w);
        float off = (r - row) / tube.y;
        float w = exp(0.0 - 0.5 * off * off) * 0.39894228 / tube.y;
        if (r - 2.0 * line < 0.5) {
            vec3 c = texture(even, p).rgb;
            sum = sum + c * c * (w * tube.z);
        } else {
            vec3 c = texture(odd, p).rgb;
            sum = sum + c * c * (w * tube.w);
        }
    }
    FragColor = vec4(vec3(sqrt(min(sum.x, 1.0)), sqrt(min(sum.y, 1.0)), sqrt(min(sum.z, 1.0))), 1.0);
}
