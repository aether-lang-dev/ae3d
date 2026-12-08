#version 450
// mb_tiles: written by ae3d.gpu from its quote.

layout(std140, set = 0, binding = 0) uniform Params {
    float tile;
};
layout(set = 0, binding = 1) uniform sampler2D rows;

layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 FragColor;

void main() {
    vec2 fc = floor(gl_FragCoord.xy);
    float top = fc.y * tile;
    float last = vec2(textureSize(rows, 0)).y - 1.0;
    vec2 longest = vec2(0.0, 0.0);
    float most = 0.0;
    float least = 1000000.0;
    float y = 0.0;
    while (y < tile) {
        vec4 row = texelFetch(rows, ivec2(vec2(fc.x, min(top + y, last))), 0);
        vec2 h = row.xy;
        float len = length(h);
        if (len > most) {
            most = len;
            longest = h;
        }
        least = min(least, row.z);
        y = y + 1.0;
    }
    FragColor = vec4(vec3(longest.x, longest.y, least), 1.0);
}
