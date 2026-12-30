// glossy_spread: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;

struct ae_Params {
    float2 size;
    char ae_pad0[8];
    float4x4 inv_view_projection;
    packed_float3 eye;
    float focal;
    float widest;
    float part;
    char ae_pad1[8];
    float4x4 view_projection;
    float turn;
    char ae_pad2[12];
};
static_assert(sizeof(ae_Params) == 192, "ae_Params: std140");
static_assert(__builtin_offsetof(ae_Params, size) == 0, "ae_Params.size: std140");
static_assert(__builtin_offsetof(ae_Params, inv_view_projection) == 16, "ae_Params.inv_view_projection: std140");
static_assert(__builtin_offsetof(ae_Params, eye) == 80, "ae_Params.eye: std140");
static_assert(__builtin_offsetof(ae_Params, focal) == 92, "ae_Params.focal: std140");
static_assert(__builtin_offsetof(ae_Params, widest) == 96, "ae_Params.widest: std140");
static_assert(__builtin_offsetof(ae_Params, part) == 100, "ae_Params.part: std140");
static_assert(__builtin_offsetof(ae_Params, view_projection) == 112, "ae_Params.view_projection: std140");
static_assert(__builtin_offsetof(ae_Params, turn) == 176, "ae_Params.turn: std140");

struct ae_glossy_spread_in {
    float2 uv [[user(locn0)]];
};

struct ae_glossy_spread_frag_out {
    float4 FragColor [[color(0)]];
};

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

static float4 ae3d_shaders_depth_camera_unproject(float4x4 inv_view_projection, float2 uv, float depth) {
    return (inv_view_projection * float4(float3(uv.x * 2.0 - 1.0, uv.y * 2.0 - 1.0, depth), 1.0));
}

static float3 ae3d_shaders_ssao_world_at(float4x4 inv_view_projection, float2 uv, float depth) {
    float4 world = ae3d_shaders_depth_camera_unproject(inv_view_projection, uv, depth);
    return world.xyz / world.w;
}

static float ae3d_shaders_glossy_share_of(texture2d<float> ends, sampler ae_smp_ends, texture2d<float> found, sampler ae_smp_found, float2 here, float2 last, float away, float z, float loose) {
    float sum = 0.0;
    float n = 0.0;
    float k = 0.0;
    while (k < 9.0) {
        float down = floor(k / 3.0);
        float2 at = here + float2((k - down * 3.0) * 2.0 - 2.0, down * 2.0 - 2.0);
        k = k + 1.0;
        if (at.x < 0.0 || at.y < 0.0 || at.x > last.x || at.y > last.y) {
            continue;
        }
        if (abs(found.read(uint2(int2(at)), 0).w - z) > loose) {
            continue;
        }
        float one = away / (away + max(ends.read(uint2(int2(at)), 0).x, 0.0));
        sum = sum + one * one;
        n = n + one;
    }
    return sum / max(n, 0.0001);
}

static float ae3d_shaders_glossy_lobe_tangent(float rough) {
    float a = clamp(rough * rough, 0.0, 0.9);
    return 2.0 * a / (1.0 - a * a);
}

static float ae3d_shaders_glossy_print_of(float rough, float share, float focal) {
    return ae3d_shaders_glossy_lobe_tangent(rough) * (1.0 - share) * focal;
}

static float3 ae3d_shaders_skyprobe_oct_decode(float2 p) {
    float3 d = float3(p.x, 1.0 - abs(p.x) - abs(p.y), p.y);
    if (d.y < 0.0) {
        d = float3((1.0 - abs(d.z)) * (d.x >= 0.0 ? 1.0 : -1.0), d.y, (1.0 - abs(d.x)) * (d.z >= 0.0 ? 1.0 : -1.0));
    }
    return normalize(d);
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

fragment ae_glossy_spread_frag_out ae_glossy_spread_fragment(
    ae_glossy_spread_in ae_in [[stage_in]],
    constant ae_Params& ae_params [[buffer(0)]],
    texture2d<float> signal [[texture(0)]], sampler ae_smp_signal [[sampler(0)]],
    texture2d<float> depth [[texture(1)]], sampler ae_smp_depth [[sampler(1)]],
    texture2d<float> told [[texture(2)]], sampler ae_smp_told [[sampler(2)]],
    texture2d<float> found [[texture(3)]], sampler ae_smp_found [[sampler(3)]],
    texture2d<float> ends [[texture(4)]], sampler ae_smp_ends [[sampler(4)]]) {
    ae_glossy_spread_frag_out ae_out;
    float2 uv = ae_in.uv;
    constant float2& size = ae_params.size;
    constant float4x4& inv_view_projection = ae_params.inv_view_projection;
    constant packed_float3& eye = ae_params.eye;
    constant float& focal = ae_params.focal;
    constant float& widest = ae_params.widest;
    constant float& part = ae_params.part;
    constant float4x4& view_projection = ae_params.view_projection;
    constant float& turn = ae_params.turn;
    float2 last = size - float2(1.0, 1.0);
    float2 here = clamp(floor(uv * size), float2(0.0, 0.0), last);
    float4 own = signal.read(uint2(int2(here)), 0);
    float count = ae3d_shaders_upscaletime_read_state(own.w).y;
    if (count < 0.5) {
        ae_out.FragColor = own;
        return ae_out;
    }
    float d = depth.read(uint2(int2(here)), 0).x;
    float2 px = float2(1.0 / size.x, 1.0 / size.y);
    float3 p = ae3d_shaders_ssao_world_at(inv_view_projection, (here + float2(0.5, 0.5)) * px, d);
    float3 to_eye = eye - p;
    float away = length(to_eye);
    float3 surface = told.read(uint2(int2(here)), 0).rgb;
    float rough = surface.z;
    float z = found.read(uint2(int2(here)), 0).w;
    float share = ae3d_shaders_glossy_share_of(ends, ae_smp_ends, found, ae_smp_found, here, last, away, z, z * 0.0625);
    float radius = min(ae3d_shaders_glossy_print_of(rough, share, focal), widest) * part * max(1.0 / sqrt(count), 0.5);
    if (radius < 0.5) {
        ae_out.FragColor = own;
        return ae_out;
    }
    float3 n = ae3d_shaders_skyprobe_oct_decode(float2(surface.x * 2.0 - 1.0, surface.y * 2.0 - 1.0));
    float4 from = (view_projection * float4(p, 1.0));
    float4 to = (view_projection * float4(p + n * (away * 0.01), 1.0));
    float2 along = float2((to.x / to.w - from.x / from.w) * size.x, (to.y / to.w - from.y / from.w) * size.y);
    float long_ = length(along);
    if (long_ > 0.01) {
        along = along * (1.0 / long_);
    } else {
        along = float2(0.0, 1.0);
    }
    float narrow = clamp(abs(dot(n, to_eye)) / away, 0.05, 1.0);
    float3 flat_n = ae3d_shaders_signal_facing_of(depth, ae_smp_depth, inv_view_projection, here, size, d, p);
    float thick = 8.0 * away / focal;
    float bends = ae3d_shaders_glossy_lobe_tangent(rough);
    float alike = 2.0 / (bends * bends + 0.0025);
    float start = 6.2831853 * fract(ae3d_shaders_ssao_dither(here) + turn);
    float3 sum = own.rgb * count;
    float total = count;
    float k = 0.0;
    while (k < 8.0) {
        float r = sqrt((k + 0.5) / 8.0);
        float angle = start + k * 2.3999632;
        k = k + 1.0;
        float up = r * cos(angle) * radius;
        float aside = r * sin(angle) * radius * narrow;
        float2 at = floor(here + float2(0.5, 0.5) + float2(along.x * up - along.y * aside, along.y * up + along.x * aside));
        if (at.x < 0.0 || at.y < 0.0 || at.x > last.x || at.y > last.y) {
            continue;
        }
        float4 beside = signal.read(uint2(int2(at)), 0);
        float frames = ae3d_shaders_upscaletime_read_state(beside.w).y;
        if (frames < 0.5) {
            continue;
        }
        float3 other = told.read(uint2(int2(at)), 0).rgb;
        float off = abs(dot(ae3d_shaders_ssao_world_at(inv_view_projection, (at + float2(0.5, 0.5)) * px, depth.read(uint2(int2(at)), 0).x) - p, flat_n));
        float fits = clamp(1.0 - off / thick, 0.0, 1.0) * clamp(1.0 - abs(other.z - rough) / (rough * 0.25 + 0.02), 0.0, 1.0);
        if (fits <= 0.0) {
            continue;
        }
        float faces = dot(ae3d_shaders_skyprobe_oct_decode(float2(other.x * 2.0 - 1.0, other.y * 2.0 - 1.0)), n);
        float by = fits * exp(-2.0 * r * r - (1.0 - faces) * alike) * frames;
        sum = sum + beside.rgb * by;
        total = total + by;
    }
    ae_out.FragColor = float4(sum * (1.0 / total), own.w);
    return ae_out;
}
