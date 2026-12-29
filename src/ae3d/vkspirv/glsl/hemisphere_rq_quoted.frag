#version 460
#extension GL_EXT_ray_query : require
// hemisphere: written by ae3d.gpu from its quote.

layout(std140, set = 0, binding = 0) uniform Params {
    vec2 size;
    vec2 depth_w;
    float reach;
    float start;
    mat4 inv_view_projection;
    float frame;
};
layout(set = 0, binding = 1) uniform sampler2D depth;
layout(set = 2, binding = 4) uniform accelerationStructureEXT scene;
layout(std430, set = 2, binding = 5) readonly buffer cuts_buffer { vec4 cuts[]; };

float ae3d_shaders_upscaletime_keep_state(float z, float frames, float own) {
    float base = exp2(floor(log2(z)));
    float rung = clamp(floor((z / base - 1.0) * 32.0), 0.0, 32.0 - 1.0);
    float kept = base * (1.0 + (rung * 32.0 + clamp(frames, 0.0, 31.0) + 0.25) / 1024.0);
    if (own > 0.5) {
        return 0.0 - kept;
    }
    return kept;
}

bool ae3d_shaders_depth_camera_sky(float d) {
    if ((0.0) == 0.0) {
        return d <= 0.0;
    }
    return d >= 0.99999;
}

float ae3d_shaders_upscaletime_view_z(float d) {
    if (ae3d_shaders_depth_camera_sky(d)) {
        return 30000.0;
    }
    return clamp(1.0 / max(abs(depth_w.x * d + depth_w.y), 0.0000001), 0.0001, 30000.0);
}

vec4 ae3d_shaders_depth_camera_unproject(vec2 uv, float depth) {
    return (inv_view_projection * vec4(vec3(uv.x * 2.0 - 1.0, uv.y * 2.0 - 1.0, depth), 1.0));
}

vec3 ae3d_shaders_ssao_world_at(vec2 uv, float depth) {
    vec4 world = ae3d_shaders_depth_camera_unproject(uv, depth);
    return world.xyz / world.w;
}

vec3 ae3d_shaders_signal_facing_of(vec2 here, float d, vec3 p) {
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
    vec3 dx = left ? p - ae3d_shaders_ssao_world_at((at_l + half_way) * px, dl) : ae3d_shaders_ssao_world_at((at_r + half_way) * px, dr) - p;
    vec3 dy = under ? p - ae3d_shaders_ssao_world_at((at_d + half_way) * px, dd) : ae3d_shaders_ssao_world_at((at_u + half_way) * px, du) - p;
    return normalize(cross(dx, dy));
}

vec3 ae3d_shaders_lit_cell_random(vec3 cell) {
    uint a = uint(int(cell.x)) * 1664525 + 1013904223;
    uint b = uint(int(cell.y)) * 1664525 + 1013904223;
    uint c = uint(int(cell.z)) * 1664525 + 1013904223;
    a = a + b * c;
    b = b + c * a;
    c = c + a * b;
    a = a ^ a >> 16u;
    b = b ^ b >> 16u;
    c = c ^ c >> 16u;
    a = a + b * c;
    b = b + c * a;
    c = c + a * b;
    return vec3(float((a >> 8u)), float((b >> 8u)), float((c >> 8u))) * (1.0 / 16777216.0);
}

bool ae3d_shaders_lit_cut_through(int instance, int triangle, vec2 bary) {
    vec4 entry = cuts[instance];
    if (entry.x < 0.0) {
        return false;
    }
    int at = int(entry.x) + triangle * 2;
    vec4 a = cuts[at];
    vec4 b = cuts[(at + 1)];
    if (b.w <= 0.0) {
        return false;
    }
    float w0 = 1.0 - bary.x - bary.y;
    vec2 uv = vec2(a.x, a.y) * w0 + vec2(a.z, a.w) * bary.x + vec2(b.x, b.y) * bary.y;
    int size = int(b.w);
    int width = size >> 12;
    int height = size & 4095;
    int x = clamp(int(floor(fract(uv.x) * float(width))), 0, width - 1);
    int y = clamp(int(floor(fract(uv.y) * float(height))), 0, height - 1);
    int texel = y * width + x;
    int word = texel >> 4;
    vec4 v = cuts[(int(entry.y) + int(b.z) + (word >> 2))];
    int lane = int(v[(word & 3)]);
    return (lane >> (texel & 15) & 1) == 0;
}

layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 FragColor;

void main() {
    vec2 here = clamp(floor(uv * size), vec2(0.0, 0.0), size - vec2(1.0, 1.0));
    float d = texelFetch(depth, ivec2(here), 0).x;
    float state = ae3d_shaders_upscaletime_keep_state(ae3d_shaders_upscaletime_view_z(d), 0.0, 0.0);
    if (ae3d_shaders_depth_camera_sky(d) || reach <= start) {
        FragColor = vec4(vec3(0.0, 0.0, 0.0), state);
        return;
    }
    vec3 p = ae3d_shaders_ssao_world_at(vec2((here.x + 0.5) / size.x, (here.y + 0.5) / size.y), d);
    vec3 n = ae3d_shaders_signal_facing_of(here, d, p);
    vec3 side = normalize(cross(n, abs(n.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
    vec3 up = cross(side, n);
    vec3 own = ae3d_shaders_lit_cell_random(vec3(here.x, here.y, 0.0));
    float u = fract(own.x + frame * 0.8191725134);
    float turn = 6.2831853 * fract(own.y + frame * 0.6710436067);
    float flat_ = sqrt(u);
    vec3 way = side * (cos(turn) * flat_) + up * (sin(turn) * flat_) + n * sqrt(1.0 - u);
    float limit = reach - (reach - start) * 0.25 * fract(own.z + frame * 0.5497004779);
    vec3 origin = p + n * clamp(length(p) * 0.000002, 0.004, 0.02);
    rayQueryEXT q;
    rayQueryInitializeEXT(q, scene, uint(int(gl_RayFlagsTerminateOnFirstHitEXT)), uint(1), origin, start, way, limit);
    while (rayQueryProceedEXT(q)) {
        if ((rayQueryGetIntersectionTypeEXT(q, false) == gl_RayQueryCandidateIntersectionTriangleEXT)) {
            if (!ae3d_shaders_lit_cut_through(rayQueryGetIntersectionInstanceCustomIndexEXT(q, false), rayQueryGetIntersectionPrimitiveIndexEXT(q, false), rayQueryGetIntersectionBarycentricsEXT(q, false))) {
                rayQueryConfirmIntersectionEXT(q);
            }
        }
    }
    if (!(rayQueryGetIntersectionTypeEXT(q, true) != gl_RayQueryCommittedIntersectionNoneEXT)) {
        FragColor = vec4(vec3(0.0, 0.0, 0.0), state);
        return;
    }
    FragColor = vec4(vec3(1.0, clamp(1.0 - rayQueryGetIntersectionTEXT(q, true) / reach, 0.0, 1.0), 0.0), state);
}
