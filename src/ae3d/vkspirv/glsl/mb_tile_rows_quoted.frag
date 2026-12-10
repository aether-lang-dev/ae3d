#version 450
// mb_tile_rows: written by ae3d.gpu from its quote.

layout(std140, set = 0, binding = 0) uniform Params {
    float tile;
    vec2 screen_size;
    float max_px;
    float scale;
};
layout(set = 0, binding = 1) uniform sampler2D velocity;

vec2 ae3d_shaders_motionblur_streak(vec2 v, vec2 screen_size, float scale, float max_px) {
    vec2 h = vec2(v.x * screen_size.x, v.y * screen_size.y) * (scale * 0.5);
    float len = length(h);
    float most = max_px * 0.5;
    if (len > most) {
        return h * (most / len);
    }
    return h;
}

layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 FragColor;

void main() {
    vec2 fc = floor(gl_FragCoord.xy);
    float left = fc.x * tile;
    float last = screen_size.x - 1.0;
    vec2 longest = vec2(0.0, 0.0);
    float most = 0.0;
    float least = max_px;
    float x = 0.0;
    while (x < tile) {
        vec2 h = ae3d_shaders_motionblur_streak(texelFetch(velocity, ivec2(vec2(min(left + x, last), fc.y)), 0).xy, screen_size, scale, max_px);
        float len = length(h);
        if (len > most) {
            most = len;
            longest = h;
        }
        least = min(least, len);
        x = x + 1.0;
    }
    FragColor = vec4(vec3(longest.x, longest.y, least), 1.0);
}
