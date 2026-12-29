#version 450
// signal_spread: written by ae3d.gpu from its quote.

layout(std140, set = 0, binding = 0) uniform Params {
    vec2 size;
    mat4 inv_view_projection;
    mat4 view_projection;
    float told;
    float widest;
    float span;
    float turn;
};
layout(set = 0, binding = 1) uniform sampler2D signal;
layout(set = 0, binding = 2) uniform sampler2D depth;

bool ae3d_shaders_depth_camera_sky(float d) {
    if ((0.0) == 0.0) {
        return d <= 0.0;
    }
    return d >= 0.99999;
}

vec4 ae3d_shaders_depth_camera_unproject(mat4 inv_view_projection, vec2 uv, float depth) {
    return (inv_view_projection * vec4(vec3(uv.x * 2.0 - 1.0, uv.y * 2.0 - 1.0, depth), 1.0));
}

vec3 ae3d_shaders_ssao_world_at(mat4 inv_view_projection, vec2 uv, float depth) {
    vec4 world = ae3d_shaders_depth_camera_unproject(inv_view_projection, uv, depth);
    return world.xyz / world.w;
}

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

vec3 ae3d_shaders_signal_facing_of(sampler2D depth, mat4 inv_view_projection, vec2 here, vec2 size, float d, vec3 p) {
    vec2 last = size - vec2(1.0, 1.0);
    vec2 above = vec2(0.0, (-1.0));
    vec2 at_l = clamp(here - vec2(1.0, 0.0), vec2(0.0, 0.0), last);
    vec2 at_r = clamp(here + vec2(1.0, 0.0), vec2(0.0, 0.0), last);
    vec2 at_d = clamp(here - above, vec2(0.0, 0.0), last);
    vec2 at_u = clamp(here + above, vec2(0.0, 0.0), last);
    float dl = texelFetch(depth, ivec2(at_l), 0).x;
    float dr = texelFetch(depth, ivec2(at_r), 0).x;
    float dd = texelFetch(depth, ivec2(at_d), 0).x;
    float du = texelFetch(depth, ivec2(at_u), 0).x;
    vec2 px = vec2(1.0 / size.x, 1.0 / size.y);
    vec2 half_way = vec2(0.5, 0.5);
    bool left = at_r.x == here.x || at_l.x != here.x && abs(dl - d) < abs(dr - d);
    bool under = at_u.y == here.y || at_d.y != here.y && abs(dd - d) < abs(du - d);
    vec3 dx = left ? p - ae3d_shaders_ssao_world_at(inv_view_projection, (at_l + half_way) * px, dl) : ae3d_shaders_ssao_world_at(inv_view_projection, (at_r + half_way) * px, dr) - p;
    vec3 dy = under ? p - ae3d_shaders_ssao_world_at(inv_view_projection, (at_d + half_way) * px, dd) : ae3d_shaders_ssao_world_at(inv_view_projection, (at_u + half_way) * px, du) - p;
    return normalize(cross(dx, dy));
}

float ae3d_shaders_ssao_dither(vec2 pixel) {
    return fract(52.9829189 * fract(dot(pixel, vec2(0.06711056, 0.00583715))));
}

layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 FragColor;

void main() {
    vec2 last = size - vec2(1.0, 1.0);
    vec2 here = clamp(floor(uv * size), vec2(0.0, 0.0), last);
    vec4 own = texelFetch(signal, ivec2(here), 0);
    float d = texelFetch(depth, ivec2(here), 0).x;
    if (ae3d_shaders_depth_camera_sky(d)) {
        FragColor = own;
        return;
    }
    vec2 px = vec2(1.0 / size.x, 1.0 / size.y);
    vec3 p = ae3d_shaders_ssao_world_at(inv_view_projection, (here + vec2(0.5, 0.5)) * px, d);
    vec3 row = vec3(view_projection[0][1], view_projection[1][1], view_projection[2][1]);
    float away = max((view_projection * vec4(p, 1.0)).w, 0.0001);
    float metre = length(row) * 0.5 * size.y / away;
    float count = max(ae3d_shaders_upscaletime_read_state(own.w).y, 1.0);
    float near = told * clamp(own.y / max(own.x, 0.0001), 0.0, 1.0);
    float radius = min(widest / (sqrt(count) * metre), 0.5 * span * (1.0 - near));
    if (radius * metre < 0.5) {
        FragColor = own;
        return;
    }
    vec3 n = ae3d_shaders_signal_facing_of(depth, inv_view_projection, here, size, d, p);
    vec3 side = normalize(cross(n, abs(n.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
    vec3 up = cross(side, n);
    float thick = radius * 0.25 + 4.0 / metre;
    float start = 6.2831853 * fract(ae3d_shaders_ssao_dither(here) + turn);
    vec3 sum = own.rgb * count;
    float total = count;
    float k = 0.0;
    while (k < 8.0) {
        float r = sqrt((k + 0.5) / 8.0);
        float angle = start + k * 2.3999632;
        k = k + 1.0;
        vec4 place = (view_projection * vec4(p + (side * cos(angle) + up * sin(angle)) * (radius * r), 1.0));
        if (place.w <= 0.0001) {
            continue;
        }
        vec2 at = floor(vec2((place.x / place.w * 0.5 + 0.5) * size.x, (place.y / place.w * 0.5 + 0.5) * size.y));
        if (at.x < 0.0 || at.y < 0.0 || at.x > last.x || at.y > last.y) {
            continue;
        }
        float there = texelFetch(depth, ivec2(at), 0).x;
        if (ae3d_shaders_depth_camera_sky(there)) {
            continue;
        }
        float off = abs(dot(ae3d_shaders_ssao_world_at(inv_view_projection, (at + vec2(0.5, 0.5)) * px, there) - p, n));
        float fits = 1.0 - off / thick;
        if (fits <= 0.0) {
            continue;
        }
        vec4 beside = texelFetch(signal, ivec2(at), 0);
        float share = fits * exp(-2.0 * r * r) * ae3d_shaders_upscaletime_read_state(beside.w).y;
        sum = sum + beside.rgb * share;
        total = total + share;
    }
    FragColor = vec4(sum * (1.0 / total), own.w);
}
