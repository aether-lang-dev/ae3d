#version 450
// mb_neighbour: written by ae3d.gpu from its quote.

layout(set = 0, binding = 0) uniform sampler2D tiles;

layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 FragColor;

void main() {
    vec2 fc = floor(gl_FragCoord.xy);
    vec2 last = vec2(textureSize(tiles, 0)) - vec2(1.0, 1.0);
    vec2 longest = vec2(0.0, 0.0);
    float most = 0.0;
    float least = 1000000.0;
    float y = -1.0;
    while (y <= 1.0) {
        float x = -1.0;
        while (x <= 1.0) {
            vec4 t = texelFetch(tiles, ivec2(clamp(fc + vec2(x, y), vec2(0.0, 0.0), last)), 0);
            vec2 h = t.xy;
            float len = length(h);
            if (len > most) {
                most = len;
                longest = h;
            }
            least = min(least, t.z);
            x = x + 1.0;
        }
        y = y + 1.0;
    }
    FragColor = vec4(vec3(longest.x, longest.y, least), 1.0);
}
