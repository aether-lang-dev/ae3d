// signal_spread: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;

struct ae_Params {
    float2 size;
    char ae_pad0[8];
    float4x4 inv_view_projection;
    float4x4 view_projection;
    float told;
    float widest;
    float span;
    float turn;
};
static_assert(sizeof(ae_Params) == 160, "ae_Params: std140");
static_assert(__builtin_offsetof(ae_Params, size) == 0, "ae_Params.size: std140");
static_assert(__builtin_offsetof(ae_Params, inv_view_projection) == 16, "ae_Params.inv_view_projection: std140");
static_assert(__builtin_offsetof(ae_Params, view_projection) == 80, "ae_Params.view_projection: std140");
static_assert(__builtin_offsetof(ae_Params, told) == 144, "ae_Params.told: std140");
static_assert(__builtin_offsetof(ae_Params, widest) == 148, "ae_Params.widest: std140");
static_assert(__builtin_offsetof(ae_Params, span) == 152, "ae_Params.span: std140");
static_assert(__builtin_offsetof(ae_Params, turn) == 156, "ae_Params.turn: std140");

struct ae_signal_spread_in {
    float2 uv [[user(locn0)]];
};

struct ae_signal_spread_frag_out {
    float4 FragColor [[color(0)]];
};

static bool ae3d_shaders_depth_camera_sky(float d) {
    if ((0.0) == 0.0) {
        return d <= 0.0;
    }
    return d >= 0.99999;
}

static float4 ae3d_shaders_depth_camera_unproject(float4x4 inv_view_projection, float2 uv, float depth) {
    return (inv_view_projection * float4(float3(uv.x * 2.0 - 1.0, uv.y * 2.0 - 1.0, depth), 1.0));
}

static float3 ae3d_shaders_ssao_world_at(float4x4 inv_view_projection, float2 uv, float depth) {
    float4 world = ae3d_shaders_depth_camera_unproject(inv_view_projection, uv, depth);
    return world.xyz / world.w;
}

static float3 ae3d_shaders_upscaletime_read_state(float kept) {
    float size = max(abs(kept), 0.00006);
    float base = exp2(floor(log2(size) + 0.0001));
    float bits = clamp(floor((size / base - 1.0) * 1024.0 + 0.5), 0.0, 1023.0);
    float rung = floor(bits / 32.0);
    float own = 0.0;
    if (kept < 0.0) {
        own = 1.0;
    }
    return float3(base * (1.0 + (rung + 0.5) / 32.0), bits - rung * 32.0, own);
}

static float3 ae3d_shaders_signal_facing_of(texture2d<float> depth, sampler ae_smp_depth, float4x4 inv_view_projection, float2 here, float2 size, float d, float3 p) {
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
    float3 dx = left ? p - ae3d_shaders_ssao_world_at(inv_view_projection, (at_l + half_way) * px, dl) : ae3d_shaders_ssao_world_at(inv_view_projection, (at_r + half_way) * px, dr) - p;
    float3 dy = under ? p - ae3d_shaders_ssao_world_at(inv_view_projection, (at_d + half_way) * px, dd) : ae3d_shaders_ssao_world_at(inv_view_projection, (at_u + half_way) * px, du) - p;
    return normalize(cross(dx, dy));
}

static float ae3d_shaders_ssao_dither(float2 pixel) {
    return fract(52.9829189 * fract(dot(pixel, float2(0.06711056, 0.00583715))));
}

fragment ae_signal_spread_frag_out ae_signal_spread_fragment(
    ae_signal_spread_in ae_in [[stage_in]],
    constant ae_Params& ae_params [[buffer(0)]],
    texture2d<float> signal [[texture(0)]], sampler ae_smp_signal [[sampler(0)]],
    texture2d<float> depth [[texture(1)]], sampler ae_smp_depth [[sampler(1)]]) {
    ae_signal_spread_frag_out ae_out;
    float2 uv = ae_in.uv;
    constant float2& size = ae_params.size;
    constant float4x4& inv_view_projection = ae_params.inv_view_projection;
    constant float4x4& view_projection = ae_params.view_projection;
    constant float& told = ae_params.told;
    constant float& widest = ae_params.widest;
    constant float& span = ae_params.span;
    constant float& turn = ae_params.turn;
    float2 last = size - float2(1.0, 1.0);
    float2 here = clamp(floor(uv * size), float2(0.0, 0.0), last);
    float4 own = signal.read(uint2(int2(here)), 0);
    float d = depth.read(uint2(int2(here)), 0).x;
    if (ae3d_shaders_depth_camera_sky(d)) {
        ae_out.FragColor = own;
        return ae_out;
    }
    float2 px = float2(1.0 / size.x, 1.0 / size.y);
    float3 p = ae3d_shaders_ssao_world_at(inv_view_projection, (here + float2(0.5, 0.5)) * px, d);
    float3 row = float3(view_projection[0][1], view_projection[1][1], view_projection[2][1]);
    float away = max((view_projection * float4(p, 1.0)).w, 0.0001);
    float metre = length(row) * 0.5 * size.y / away;
    float count = max(ae3d_shaders_upscaletime_read_state(own.w).y, 1.0);
    float near = told * clamp(own.y / max(own.x, 0.0001), 0.0, 1.0);
    float radius = min(widest / (sqrt(count) * metre), 0.5 * span * (1.0 - near));
    if (radius * metre < 0.5) {
        ae_out.FragColor = own;
        return ae_out;
    }
    float3 n = ae3d_shaders_signal_facing_of(depth, ae_smp_depth, inv_view_projection, here, size, d, p);
    float3 side = normalize(cross(n, abs(n.y) < 0.9 ? float3(0.0, 1.0, 0.0) : float3(1.0, 0.0, 0.0)));
    float3 up = cross(side, n);
    float thick = radius * 0.25 + 4.0 / metre;
    float start = 6.2831853 * fract(ae3d_shaders_ssao_dither(here) + turn);
    float3 sum = own.rgb * count;
    float total = count;
    float k = 0.0;
    while (k < 8.0) {
        float r = sqrt((k + 0.5) / 8.0);
        float angle = start + k * 2.3999632;
        k = k + 1.0;
        float4 place = (view_projection * float4(p + (side * cos(angle) + up * sin(angle)) * (radius * r), 1.0));
        if (place.w <= 0.0001) {
            continue;
        }
        float2 at = floor(float2((place.x / place.w * 0.5 + 0.5) * size.x, (place.y / place.w * 0.5 + 0.5) * size.y));
        if (at.x < 0.0 || at.y < 0.0 || at.x > last.x || at.y > last.y) {
            continue;
        }
        float there = depth.read(uint2(int2(at)), 0).x;
        if (ae3d_shaders_depth_camera_sky(there)) {
            continue;
        }
        float off = abs(dot(ae3d_shaders_ssao_world_at(inv_view_projection, (at + float2(0.5, 0.5)) * px, there) - p, n));
        float fits = 1.0 - off / thick;
        if (fits <= 0.0) {
            continue;
        }
        float4 beside = signal.read(uint2(int2(at)), 0);
        float share = fits * exp(-2.0 * r * r) * ae3d_shaders_upscaletime_read_state(beside.w).y;
        sum = sum + beside.rgb * share;
        total = total + share;
    }
    ae_out.FragColor = float4(sum * (1.0 / total), own.w);
    return ae_out;
}
