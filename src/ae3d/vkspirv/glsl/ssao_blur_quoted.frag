#version 450
// ssao_blur: written by ae3d.gpu from its quote.

layout(std140, set = 0, binding = 0) uniform Params {
    vec2 screen_size;
};
layout(set = 0, binding = 1) uniform sampler2D raw;

layout(location = 0) in vec2 uv_in;
layout(location = 0) out vec4 FragColor;

void main() {
    vec2 fc = gl_FragCoord.xy;
    vec4 here = texelFetch(raw, ivec2(fc), 0);
    float near = here.y * 0.05;
    vec4 sum = vec4(0.0);
    float count = 0.0;
    float y = 0.0 - 1.0;
    while (y < 1.5) {
        float x = 0.0 - 1.0;
        while (x < 1.5) {
            vec2 at = vec2(fc.x + x, fc.y + y);
            if (at.x >= 0.0 && at.y >= 0.0 && at.x < screen_size.x && at.y < screen_size.y) {
                vec4 t = texelFetch(raw, ivec2(at), 0);
                if (abs(t.y - here.y) <= near) {
                    sum = sum + t;
                    count = count + 1.0;
                }
            }
            x = x + 1.0;
        }
        y = y + 1.0;
    }
    FragColor = vec4(vec3(sum.x / count, here.y, sum.z / count), sum.w / count);
}
