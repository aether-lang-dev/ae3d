// ssao: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;

struct ae_Params {
    float2 screen_size;
    char ae_pad0[8];
    float4x4 inv_view_projection;
    float intensity;
    char ae_pad1[12];
    packed_float3 view_pos;
    char ae_pad2[4];
    float4x4 view_projection;
    float radius;
    float frame_turn;
    char ae_pad3[8];
    float4 tune;
};
static_assert(sizeof(ae_Params) == 208, "ae_Params: std140");
static_assert(__builtin_offsetof(ae_Params, screen_size) == 0, "ae_Params.screen_size: std140");
static_assert(__builtin_offsetof(ae_Params, inv_view_projection) == 16, "ae_Params.inv_view_projection: std140");
static_assert(__builtin_offsetof(ae_Params, intensity) == 80, "ae_Params.intensity: std140");
static_assert(__builtin_offsetof(ae_Params, view_pos) == 96, "ae_Params.view_pos: std140");
static_assert(__builtin_offsetof(ae_Params, view_projection) == 112, "ae_Params.view_projection: std140");
static_assert(__builtin_offsetof(ae_Params, radius) == 176, "ae_Params.radius: std140");
static_assert(__builtin_offsetof(ae_Params, frame_turn) == 180, "ae_Params.frame_turn: std140");
static_assert(__builtin_offsetof(ae_Params, tune) == 192, "ae_Params.tune: std140");

struct ae_ssao_in {
    float4 ae_frag_coord [[position]];
};

struct ae_ssao_frag_out {
    float4 FragColor [[color(0)]];
};

static float4 ae3d_shaders_depth_camera_unproject(float4x4 inv_view_projection, float2 uv, float depth) {
    return (inv_view_projection * float4(float3(uv.x * 2.0 - 1.0, uv.y * 2.0 - 1.0, depth), 1.0));
}

static float3 ae3d_shaders_ssao_world_at(float4x4 inv_view_projection, float2 uv, float depth) {
    float4 world = ae3d_shaders_depth_camera_unproject(inv_view_projection, uv, depth);
    return world.xyz / world.w;
}

static bool ae3d_shaders_depth_camera_sky(float d) {
    if ((0.0) == 0.0) {
        return d <= 0.0;
    }
    return d >= 0.99999;
}

static float ae3d_shaders_ssao_dither(float2 pixel) {
    return fract(52.9829189 * fract(dot(pixel, float2(0.06711056, 0.00583715))));
}

static float ae3d_shaders_ssao_swept(float3 d, float3 laid, float3 along) {
    float high = dot(d, laid);
    float far = dot(d, along);
    if (high <= 0.0) {
        return far < 0.0 ? 0.0 : 1.0;
    }
    return 0.5 + 0.5 * far / max(sqrt(high * high + far * far), 0.000001);
}

fragment ae_ssao_frag_out ae_ssao_fragment(
    ae_ssao_in ae_in [[stage_in]],
    constant ae_Params& ae_params [[buffer(0)]],
    texture2d<float> depth [[texture(0)]], sampler ae_smp_depth [[sampler(0)]]) {
    ae_ssao_frag_out ae_out;
    float4 ae_frag_coord = ae_in.ae_frag_coord;
    constant float2& screen_size = ae_params.screen_size;
    constant float4x4& inv_view_projection = ae_params.inv_view_projection;
    constant float& intensity = ae_params.intensity;
    constant packed_float3& view_pos = ae_params.view_pos;
    constant float4x4& view_projection = ae_params.view_projection;
    constant float& radius = ae_params.radius;
    constant float& frame_turn = ae_params.frame_turn;
    constant float4& tune = ae_params.tune;
    float2 fc = ae_frag_coord.xy;
    float2 uv = float2(fc.x / screen_size.x, fc.y / screen_size.y);
    float d = depth.sample(ae_smp_depth, uv).x;
    float3 p = ae3d_shaders_ssao_world_at(inv_view_projection, uv, d);
    if (ae3d_shaders_depth_camera_sky(d) || intensity <= 0.0) {
        ae_out.FragColor = float4(float3(1.0, 0.0, 0.0), 1.0);
        return ae_out;
    }
    float2 px = float2(1.0 / screen_size.x, 1.0 / screen_size.y);
    float2 ul = uv - float2(px.x, 0.0);
    float dl = depth.sample(ae_smp_depth, ul).x;
    float3 pl = ae3d_shaders_ssao_world_at(inv_view_projection, ul, dl);
    float2 ur = uv + float2(px.x, 0.0);
    float dr = depth.sample(ae_smp_depth, ur).x;
    float3 pr = ae3d_shaders_ssao_world_at(inv_view_projection, ur, dr);
    float2 above = float2(0.0, px.y * (-1.0));
    float2 ud = uv - above;
    float dd = depth.sample(ae_smp_depth, ud).x;
    float3 pd = ae3d_shaders_ssao_world_at(inv_view_projection, ud, dd);
    float2 uu = uv + above;
    float du = depth.sample(ae_smp_depth, uu).x;
    float3 pu = ae3d_shaders_ssao_world_at(inv_view_projection, uu, du);
    float3 dx = abs(dl - d) < abs(dr - d) ? p - pl : pr - p;
    float3 dy = abs(dd - d) < abs(du - d) ? p - pd : pu - p;
    float3 n = normalize(cross(dx, dy));
    float eye = distance(view_pos, p);
    float3 across = normalize(float3(view_projection[0][0], view_projection[1][0], view_projection[2][0]));
    float3 row = float3(view_projection[0][1], view_projection[1][1], view_projection[2][1]);
    float3 upward = normalize(row);
    float3 toward = (view_pos - p) / eye;
    float depth_of = (view_projection * float4(p, 1.0)).w;
    float pixels = radius * length(row) * 0.5 * screen_size.y / max(depth_of, 0.0001);
    float spread = min(pixels, screen_size.y * 0.25);
    float flip = (-1.0);
    float2 pixel = flip < 0.0 ? float2(fc.x, screen_size.y - fc.y) : fc;
    float turn = fract(ae3d_shaders_ssao_dither(pixel) + frame_turn);
    float seed = fract(ae3d_shaders_ssao_dither(pixel + float2(47.0, 17.0)) + frame_turn * 7.5487766);
    float open = 0.0;
    float whole = 0.0;
    float slice = 0.0;
    while (slice < tune.y) {
        float a = (slice + turn) * 3.14159265 / tune.y;
        slice = slice + 1.0;
        float2 way = float2(cos(a), sin(a) * flip);
        float3 axis = normalize(cross(across * way.x + upward * way.y, toward));
        float3 laid = n - axis * dot(n, axis);
        float size = max(length(laid), 0.0001);
        laid = laid / size;
        float3 along = cross(laid, axis);
        uint filled = uint(0);
        float k = 0.0;
        while (k < tune.z * 2.0) {
            float side = k < tune.z ? 1.0 : -1.0;
            float j = k < tune.z ? k : k - tune.z;
            k = k + 1.0;
            float f = (j + seed) / tune.z;
            float2 off = way * (side * max(f * f * spread, j + 1.0));
            float2 at = float2((floor(fc.x + off.x) + 0.5) * px.x, (floor(fc.y + off.y) + 0.5) * px.y);
            if (at.x < 0.0 || at.x > 1.0 || at.y < 0.0 || at.y > 1.0) {
                continue;
            }
            float sd = depth.sample(ae_smp_depth, at).x;
            if (ae3d_shaders_depth_camera_sky(sd)) {
                continue;
            }
            float3 delta = ae3d_shaders_ssao_world_at(inv_view_projection, at, sd) - p;
            float reach = radius * (1.0 - 0.25 * fract(seed * 13.0 + f * 7.0));
            if (dot(delta, delta) > reach * reach) {
                continue;
            }
            float front = ae3d_shaders_ssao_swept(delta, laid, along);
            float back = ae3d_shaders_ssao_swept(delta - toward * tune.x, laid, along);
            int first = int((min(front, back) * 32.0 + 0.5));
            int sectors = int((max(front, back) * 32.0 + 0.5)) - first;
            if (sectors > 0) {
                filled = filled | uint(-1) >> 32 - sectors << first;
            }
        }
        filled = filled - (filled >> 1u & uint(1431655765));
        filled = (filled & uint(858993459)) + (filled >> 2u & uint(858993459));
        filled = filled + (filled >> 4u) & uint(252645135);
        filled = filled * uint(16843009) >> 24u;
        open = open + size * (1.0 - float(filled) / 32.0);
        whole = whole + size;
    }
    float occlusion = 1.0 - open / whole;
    float ao = clamp(1.0 - occlusion * intensity, 0.0, 1.0);
    ao = mix(1.0, ao, smoothstep(1.0, 4.0, pixels));
    ae_out.FragColor = float4(float3(ao, depth_of, 0.0), 1.0);
    return ae_out;
}
