#version 450
// tv_camera: written by ae3d.gpu from its quote.

layout(std140, set = 0, binding = 0) uniform Params {
    vec4 size;
    vec2 field;
    vec4 rect;
    vec4 curve;
    vec4 colour;
};
layout(set = 0, binding = 1) uniform sampler2D frame;
layout(set = 0, binding = 2) uniform sampler2D columns;

layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 FragColor;

void main() {
    float line = floor(uv.y * size.y);
    float row = line * 2.0 + field.x + 0.5;
    vec3 sum = vec3(0.0, 0.0, 0.0);
    int k = 0;
    while (k < 4) {
        float v = (row + (float(k) - 1.5) * 0.5) / field.y;
        float y = rect.y + rect.w * v;
        sum = sum + texture(frame, vec2(rect.x + rect.z * (uv.x - 0.25 * size.z), y)).rgb + texture(frame, vec2(rect.x + rect.z * (uv.x + 0.25 * size.z), y)).rgb;
        k = k + 1;
    }
    vec3 c = sum * (0.125 * curve.x);
    if (curve.w > 0.0) {
        vec3 s = texture(columns, vec2(uv.x, 0.5)).rgb * curve.w;
        c = vec3(sqrt(c.x * c.x + s.x), sqrt(c.y * c.y + s.y), sqrt(c.z * c.z + s.z));
    }
    vec3 over = max(c - vec3(curve.y), vec3(0.0));
    c = min(c - over * (1.0 - curve.z), vec3(1.0));
    float y = dot(c, vec3(0.299, 0.587, 0.114));
    float blue = c.z - y;
    float red = c.x - y;
    FragColor = vec4(vec3(y, colour.x * blue + colour.y * red, colour.z * blue + colour.w * red), 1.0);
}
