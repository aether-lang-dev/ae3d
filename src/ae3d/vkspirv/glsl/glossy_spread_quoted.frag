#version 450
// glossy_spread: written by ae3d.gpu from its quote.

layout(std140, set = 0, binding = 0) uniform Params {
    vec2 size;
    mat4 inv_view_projection;
    vec3 eye;
    float focal;
    float widest;
    float part;
    mat4 view_projection;
    float turn;
};
layout(set = 0, binding = 1) uniform sampler2D signal;
layout(set = 0, binding = 2) uniform sampler2D depth;
layout(set = 0, binding = 3) uniform sampler2D told;
layout(set = 0, binding = 4) uniform sampler2D found;
layout(set = 0, binding = 5) uniform sampler2D ends;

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

vec4 ae3d_shaders_depth_camera_unproject(mat4 inv_view_projection, vec2 uv, float depth) {
    return (inv_view_projection * vec4(vec3(uv.x * 2.0 - 1.0, uv.y * 2.0 - 1.0, depth), 1.0));
}

vec3 ae3d_shaders_ssao_world_at(mat4 inv_view_projection, vec2 uv, float depth) {
    vec4 world = ae3d_shaders_depth_camera_unproject(inv_view_projection, uv, depth);
    return world.xyz / world.w;
}

float ae3d_shaders_glossy_share_of(sampler2D ends, sampler2D found, vec2 here, vec2 last, float away, float z, float loose) {
    float sum = 0.0;
    float n = 0.0;
    float k = 0.0;
    while (k < 9.0) {
        float down = floor(k / 3.0);
        vec2 at = here + vec2((k - down * 3.0) * 2.0 - 2.0, down * 2.0 - 2.0);
        k = k + 1.0;
        if (at.x < 0.0 || at.y < 0.0 || at.x > last.x || at.y > last.y) {
            continue;
        }
        if (abs(texelFetch(found, ivec2(at), 0).w - z) > loose) {
            continue;
        }
        float one = away / (away + max(texelFetch(ends, ivec2(at), 0).x, 0.0));
        sum = sum + one * one;
        n = n + one;
    }
    return sum / max(n, 0.0001);
}

float ae3d_shaders_glossy_lobe_tangent(float rough) {
    float a = clamp(rough * rough, 0.0, 0.9);
    return 2.0 * a / (1.0 - a * a);
}

float ae3d_shaders_glossy_print_of(float rough, float share, float focal) {
    return ae3d_shaders_glossy_lobe_tangent(rough) * (1.0 - share) * focal;
}

vec3 ae3d_shaders_skyprobe_oct_decode(vec2 p) {
    vec3 d = vec3(p.x, 1.0 - abs(p.x) - abs(p.y), p.y);
    if (d.y < 0.0) {
        d = vec3((1.0 - abs(d.z)) * (d.x >= 0.0 ? 1.0 : -1.0), d.y, (1.0 - abs(d.x)) * (d.z >= 0.0 ? 1.0 : -1.0));
    }
    return normalize(d);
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
    float count = ae3d_shaders_upscaletime_read_state(own.w).y;
    if (count < 0.5) {
        FragColor = own;
        return;
    }
    float d = texelFetch(depth, ivec2(here), 0).x;
    vec2 px = vec2(1.0 / size.x, 1.0 / size.y);
    vec3 p = ae3d_shaders_ssao_world_at(inv_view_projection, (here + vec2(0.5, 0.5)) * px, d);
    vec3 to_eye = eye - p;
    float away = length(to_eye);
    vec3 surface = texelFetch(told, ivec2(here), 0).rgb;
    float rough = surface.z;
    float z = texelFetch(found, ivec2(here), 0).w;
    float share = ae3d_shaders_glossy_share_of(ends, found, here, last, away, z, z * 0.0625);
    float radius = min(ae3d_shaders_glossy_print_of(rough, share, focal), widest) * part * max(1.0 / sqrt(count), 0.5);
    if (radius < 0.5) {
        FragColor = own;
        return;
    }
    vec3 n = ae3d_shaders_skyprobe_oct_decode(vec2(surface.x * 2.0 - 1.0, surface.y * 2.0 - 1.0));
    vec4 from = (view_projection * vec4(p, 1.0));
    vec4 to = (view_projection * vec4(p + n * (away * 0.01), 1.0));
    vec2 along = vec2((to.x / to.w - from.x / from.w) * size.x, (to.y / to.w - from.y / from.w) * size.y);
    float long_ = length(along);
    if (long_ > 0.01) {
        along = along * (1.0 / long_);
    } else {
        along = vec2(0.0, 1.0);
    }
    float narrow = clamp(abs(dot(n, to_eye)) / away, 0.05, 1.0);
    vec3 flat_n = ae3d_shaders_signal_facing_of(depth, inv_view_projection, here, size, d, p);
    float thick = 8.0 * away / focal;
    float bends = ae3d_shaders_glossy_lobe_tangent(rough);
    float alike = 2.0 / (bends * bends + 0.0025);
    float start = 6.2831853 * fract(ae3d_shaders_ssao_dither(here) + turn);
    vec3 sum = own.rgb * count;
    float total = count;
    float k = 0.0;
    while (k < 8.0) {
        float r = sqrt((k + 0.5) / 8.0);
        float angle = start + k * 2.3999632;
        k = k + 1.0;
        float up = r * cos(angle) * radius;
        float aside = r * sin(angle) * radius * narrow;
        vec2 at = floor(here + vec2(0.5, 0.5) + vec2(along.x * up - along.y * aside, along.y * up + along.x * aside));
        if (at.x < 0.0 || at.y < 0.0 || at.x > last.x || at.y > last.y) {
            continue;
        }
        vec4 beside = texelFetch(signal, ivec2(at), 0);
        float frames = ae3d_shaders_upscaletime_read_state(beside.w).y;
        if (frames < 0.5) {
            continue;
        }
        vec3 other = texelFetch(told, ivec2(at), 0).rgb;
        float off = abs(dot(ae3d_shaders_ssao_world_at(inv_view_projection, (at + vec2(0.5, 0.5)) * px, texelFetch(depth, ivec2(at), 0).x) - p, flat_n));
        float fits = clamp(1.0 - off / thick, 0.0, 1.0) * clamp(1.0 - abs(other.z - rough) / (rough * 0.25 + 0.02), 0.0, 1.0);
        if (fits <= 0.0) {
            continue;
        }
        float faces = dot(ae3d_shaders_skyprobe_oct_decode(vec2(other.x * 2.0 - 1.0, other.y * 2.0 - 1.0)), n);
        float by = fits * exp(-2.0 * r * r - (1.0 - faces) * alike) * frames;
        sum = sum + beside.rgb * by;
        total = total + by;
    }
    FragColor = vec4(sum * (1.0 / total), own.w);
}
