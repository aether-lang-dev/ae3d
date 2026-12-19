// probe_face: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;

struct ae_Params {
    packed_float3 front;
    char ae_pad0[4];
    packed_float3 right;
    char ae_pad1[4];
    packed_float3 up;
    char ae_pad2[4];
};
static_assert(sizeof(ae_Params) == 48, "ae_Params: std140");
static_assert(__builtin_offsetof(ae_Params, front) == 0, "ae_Params.front: std140");
static_assert(__builtin_offsetof(ae_Params, right) == 16, "ae_Params.right: std140");
static_assert(__builtin_offsetof(ae_Params, up) == 32, "ae_Params.up: std140");

struct ae_probe_face_in {
    float4 ae_frag_coord [[position]];
};

struct ae_probe_face_frag_out {
    float4 FragColor [[color(0)]];
};

static float3 ae3d_shaders_skyprobe_oct_decode(float2 p) {
    float3 d = float3(p.x, 1.0 - abs(p.x) - abs(p.y), p.y);
    if (d.y < 0.0) {
        d = float3((1.0 - abs(d.z)) * (d.x >= 0.0 ? 1.0 : -1.0), d.y, (1.0 - abs(d.x)) * (d.z >= 0.0 ? 1.0 : -1.0));
    }
    return normalize(d);
}

static float3 ae3d_shaders_skyprobe_oct_texel_direction(float2 uv, float size) {
    float px = (uv.x * size - 1.0) / (size - 2.0) * 2.0 - 1.0;
    float py = (uv.y * size - 1.0) / (size - 2.0) * 2.0 - 1.0;
    if (px > 1.0) {
        px = 2.0 - px;
        py = -py;
    }
    if (px < -1.0) {
        px = -2.0 - px;
        py = -py;
    }
    if (py > 1.0) {
        py = 2.0 - py;
        px = -px;
    }
    if (py < -1.0) {
        py = -2.0 - py;
        px = -px;
    }
    return ae3d_shaders_skyprobe_oct_decode(float2(px, py));
}

fragment ae_probe_face_frag_out ae_probe_face_fragment(
    ae_probe_face_in ae_in [[stage_in]],
    constant ae_Params& ae_params [[buffer(0)]],
    texture2d<float> face [[texture(0)]], sampler ae_smp_face [[sampler(0)]]) {
    ae_probe_face_frag_out ae_out;
    float4 ae_frag_coord = ae_in.ae_frag_coord;
    constant packed_float3& front = ae_params.front;
    constant packed_float3& right = ae_params.right;
    constant packed_float3& up = ae_params.up;
    float2 fc = ae_frag_coord.xy;
    float2 extent = float2(float(face.get_width()), float(face.get_height()));
    float side = max(256.0, extent.x);
    float3 d = ae3d_shaders_skyprobe_oct_texel_direction(float2(fc.x / side, fc.y / side), 256.0);
    float ahead = dot(d, front);
    float across = dot(d, right);
    float above = dot(d, up);
    if (ahead < max(abs(across), abs(above))) {
        discard_fragment();
    }
    ae_out.FragColor = float4(face.sample(ae_smp_face, float2(across / ahead * 0.5 + 0.5, 0.5 - above / ahead * 0.5), level(0.0)).rgb, 1.0);
    return ae_out;
}
