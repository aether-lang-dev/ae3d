// hemisphere: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;
#include <metal_raytracing>
using namespace metal::raytracing;
static inline intersection_params ae_ray_params(int flags) {
    intersection_params p;
    p.assume_geometry_type(geometry_type::triangle);
    if ((flags & 1) != 0) { p.force_opacity(forced_opacity::opaque); }
    if ((flags & 4) != 0) { p.accept_any_intersection(true); }
    return p;
}

struct ae_Params {
    float2 size;
    float2 depth_w;
    float reach;
    float start;
    char ae_pad0[8];
    float4x4 inv_view_projection;
    float frame;
    char ae_pad1[12];
};
static_assert(sizeof(ae_Params) == 112, "ae_Params: std140");
static_assert(__builtin_offsetof(ae_Params, size) == 0, "ae_Params.size: std140");
static_assert(__builtin_offsetof(ae_Params, depth_w) == 8, "ae_Params.depth_w: std140");
static_assert(__builtin_offsetof(ae_Params, reach) == 16, "ae_Params.reach: std140");
static_assert(__builtin_offsetof(ae_Params, start) == 20, "ae_Params.start: std140");
static_assert(__builtin_offsetof(ae_Params, inv_view_projection) == 32, "ae_Params.inv_view_projection: std140");
static_assert(__builtin_offsetof(ae_Params, frame) == 96, "ae_Params.frame: std140");

struct ae_hemisphere_in {
    float2 uv [[user(locn0)]];
};

struct ae_hemisphere_frag_out {
    float4 FragColor [[color(0)]];
};

static float ae3d_shaders_upscaletime_keep_state(float z, float frames, float own) {
    float base = exp2(floor(log2(z)));
    float rung = clamp(floor((z / base - 1.0) * 32.0), 0.0, 32.0 - 1.0);
    float kept = base * (1.0 + (rung * 32.0 + clamp(frames, 0.0, 31.0) + 0.25) / 1024.0);
    if (own > 0.5) {
        return 0.0 - kept;
    }
    return kept;
}

static bool ae3d_shaders_depth_camera_sky(float d) {
    if ((0.0) == 0.0) {
        return d <= 0.0;
    }
    return d >= 0.99999;
}

static float ae3d_shaders_upscaletime_view_z(float d, constant float2& depth_w) {
    if (ae3d_shaders_depth_camera_sky(d)) {
        return 30000.0;
    }
    return clamp(1.0 / max(abs(depth_w.x * d + depth_w.y), 0.0000001), 0.0001, 30000.0);
}

static float4 ae3d_shaders_depth_camera_unproject(float2 uv, float depth, constant float4x4& inv_view_projection) {
    return (inv_view_projection * float4(float3(uv.x * 2.0 - 1.0, uv.y * 2.0 - 1.0, depth), 1.0));
}

static float3 ae3d_shaders_ssao_world_at(float2 uv, float depth, constant float4x4& inv_view_projection) {
    float4 world = ae3d_shaders_depth_camera_unproject(uv, depth, inv_view_projection);
    return world.xyz / world.w;
}

static float3 ae3d_shaders_signal_facing_of(float2 here, float d, float3 p, texture2d<float> depth, sampler ae_smp_depth, constant float4x4& inv_view_projection, constant float2& size) {
    float2 last = size - float2(1.0, 1.0);
    float2 above = float2(0.0, (-1.0));
    float2 at_l = clamp(here - float2(1.0, 0.0), float2(0.0, 0.0), last);
    float2 at_r = clamp(here + float2(1.0, 0.0), float2(0.0, 0.0), last);
    float2 at_d = clamp(here - above, float2(0.0, 0.0), last);
    float2 at_u = clamp(here + above, float2(0.0, 0.0), last);
    float dl = depth.read(uint2(int2(at_l)), 0).x;
    float dr = depth.read(uint2(int2(at_r)), 0).x;
    float dd = depth.read(uint2(int2(at_d)), 0).x;
    float du = depth.read(uint2(int2(at_u)), 0).x;
    float2 px = float2(1.0 / size.x, 1.0 / size.y);
    float2 half_way = float2(0.5, 0.5);
    bool left = at_r.x == here.x || at_l.x != here.x && abs(dl - d) < abs(dr - d);
    bool under = at_u.y == here.y || at_d.y != here.y && abs(dd - d) < abs(du - d);
    float3 dx = left ? p - ae3d_shaders_ssao_world_at((at_l + half_way) * px, dl, inv_view_projection) : ae3d_shaders_ssao_world_at((at_r + half_way) * px, dr, inv_view_projection) - p;
    float3 dy = under ? p - ae3d_shaders_ssao_world_at((at_d + half_way) * px, dd, inv_view_projection) : ae3d_shaders_ssao_world_at((at_u + half_way) * px, du, inv_view_projection) - p;
    return normalize(cross(dx, dy));
}

static float3 ae3d_shaders_lit_cell_random(float3 cell) {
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
    return float3(float((a >> 8u)), float((b >> 8u)), float((c >> 8u))) * (1.0 / 16777216.0);
}

static bool ae3d_shaders_lit_cut_through(int instance, int triangle, float2 bary, const device float4* cuts) {
    float4 entry = cuts[instance];
    if (entry.x < 0.0) {
        return false;
    }
    int at = int(entry.x) + triangle * 2;
    float4 a = cuts[at];
    float4 b = cuts[(at + 1)];
    if (b.w <= 0.0) {
        return false;
    }
    float w0 = 1.0 - bary.x - bary.y;
    float2 uv = float2(a.x, a.y) * w0 + float2(a.z, a.w) * bary.x + float2(b.x, b.y) * bary.y;
    int size = int(b.w);
    int width = size >> 12;
    int height = size & 4095;
    int x = clamp(int(floor(fract(uv.x) * float(width))), 0, width - 1);
    int y = clamp(int(floor(fract(uv.y) * float(height))), 0, height - 1);
    int texel = y * width + x;
    int word = texel >> 4;
    float4 v = cuts[(int(entry.y) + int(b.z) + (word >> 2))];
    int lane = int(v[(word & 3)]);
    return (lane >> (texel & 15) & 1) == 0;
}

fragment ae_hemisphere_frag_out ae_hemisphere_fragment(
    ae_hemisphere_in ae_in [[stage_in]],
    constant ae_Params& ae_params [[buffer(0)]],
    texture2d<float> depth [[texture(0)]], sampler ae_smp_depth [[sampler(0)]],
    instance_acceleration_structure scene [[buffer(1)]],
    const device float4* cuts [[buffer(2)]]) {
    ae_hemisphere_frag_out ae_out;
    float2 uv = ae_in.uv;
    constant float2& size = ae_params.size;
    constant float2& depth_w = ae_params.depth_w;
    constant float& reach = ae_params.reach;
    constant float& start = ae_params.start;
    constant float4x4& inv_view_projection = ae_params.inv_view_projection;
    constant float& frame = ae_params.frame;
    float2 here = clamp(floor(uv * size), float2(0.0, 0.0), size - float2(1.0, 1.0));
    float d = depth.read(uint2(int2(here)), 0).x;
    float state = ae3d_shaders_upscaletime_keep_state(ae3d_shaders_upscaletime_view_z(d, depth_w), 0.0, 0.0);
    if (ae3d_shaders_depth_camera_sky(d) || reach <= start) {
        ae_out.FragColor = float4(float3(0.0, 0.0, 0.0), state);
        return ae_out;
    }
    float3 p = ae3d_shaders_ssao_world_at(float2((here.x + 0.5) / size.x, (here.y + 0.5) / size.y), d, inv_view_projection);
    float3 n = ae3d_shaders_signal_facing_of(here, d, p, depth, ae_smp_depth, inv_view_projection, size);
    float3 side = normalize(cross(n, abs(n.y) < 0.9 ? float3(0.0, 1.0, 0.0) : float3(1.0, 0.0, 0.0)));
    float3 up = cross(side, n);
    float3 own = ae3d_shaders_lit_cell_random(float3(here.x, here.y, 0.0));
    float u = fract(own.x + frame * 0.8191725134);
    float turn = 6.2831853 * fract(own.y + frame * 0.6710436067);
    float flat_ = sqrt(u);
    float3 way = side * (cos(turn) * flat_) + up * (sin(turn) * flat_) + n * sqrt(1.0 - u);
    float limit = reach - (reach - start) * 0.25 * fract(own.z + frame * 0.5497004779);
    float3 origin = p + n * clamp(length(p) * 0.000002, 0.004, 0.02);
    intersection_query<triangle_data, instancing> q;
    q.reset(ray(origin, way, start, limit), scene, uint(1), ae_ray_params(4));
    while (q.next()) {
        if ((q.get_candidate_intersection_type() == intersection_type::triangle)) {
            if (!ae3d_shaders_lit_cut_through(int(q.get_candidate_user_instance_id()), int(q.get_candidate_primitive_id()), q.get_candidate_triangle_barycentric_coord(), cuts)) {
                q.commit_triangle_intersection();
            }
        }
    }
    if (!(q.get_committed_intersection_type() != intersection_type::none)) {
        ae_out.FragColor = float4(float3(0.0, 0.0, 0.0), state);
        return ae_out;
    }
    ae_out.FragColor = float4(float3(1.0, clamp(1.0 - q.get_committed_distance() / reach, 0.0, 1.0), 0.0), state);
    return ae_out;
}
