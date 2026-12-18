// marks: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;

struct Marks {
    int count;
    char ae_pad0[12];
    float4 info[8];
    float4 outline[8];
    float4 xray[8];
};
static_assert(sizeof(Marks) == 400, "Marks: std140");
static_assert(__builtin_offsetof(Marks, count) == 0, "Marks.count: std140");
static_assert(__builtin_offsetof(Marks, info) == 16, "Marks.info: std140");
static_assert(__builtin_offsetof(Marks, outline) == 144, "Marks.outline: std140");
static_assert(__builtin_offsetof(Marks, xray) == 272, "Marks.xray: std140");

struct ae_Params {
    float2 size;
    float2 scale;
    Marks mark;
    int depth_on;
    char ae_pad0[12];
};
static_assert(sizeof(ae_Params) == 432, "ae_Params: std140");
static_assert(__builtin_offsetof(ae_Params, size) == 0, "ae_Params.size: std140");
static_assert(__builtin_offsetof(ae_Params, scale) == 8, "ae_Params.scale: std140");
static_assert(__builtin_offsetof(ae_Params, mark) == 16, "ae_Params.mark: std140");
static_assert(__builtin_offsetof(ae_Params, depth_on) == 416, "ae_Params.depth_on: std140");

struct ae_marks_in {
    float4 ae_frag_coord [[position]];
};

struct ae_marks_frag_out {
    float4 FragColor [[color(0)]];
};

static bool ae3d_shaders_depth_camera_behind(float d, float surface, float tolerance) {
    if ((0.0) == 0.0) {
        return d < surface - tolerance;
    }
    return d > surface + tolerance;
}

fragment ae_marks_frag_out ae_marks_fragment(
    ae_marks_in ae_in [[stage_in]],
    constant ae_Params& ae_params [[buffer(0)]],
    texture2d<float> marks [[texture(0)]], sampler ae_smp_marks [[sampler(0)]],
    texture2d<float> depth [[texture(1)]], sampler ae_smp_depth [[sampler(1)]]) {
    ae_marks_frag_out ae_out;
    float4 ae_frag_coord = ae_in.ae_frag_coord;
    constant float2& size = ae_params.size;
    constant float2& scale = ae_params.scale;
    constant Marks& mark = ae_params.mark;
    constant int& depth_on = ae_params.depth_on;
    float2 top = size - float2(1.0);
    float2 at = clamp(ae_frag_coord.xy * scale, float2(0.0), top);
    float4 here = marks.read(uint2(int2(at)), 0);
    float own = here.x;
    float4 colour = float4(0.0);
    int found = 0;
    int k = 0;
    while (k < 8) {
        int kk = k;
        k = k + 1;
        if (kk >= mark.count || found != 0) {
            break;
        }
        float4 info = mark.info[kk];
        float width = info.y;
        float4 line = mark.outline[kk];
        if (width > 0.0 && line.w > 0.0 && abs(own - info.x) > 0.5) {
            int j = 0;
            while (j < 48) {
                int jj = j;
                j = j + 1;
                if (found != 0) {
                    break;
                }
                float angle = float((jj % 16)) * 0.39269908;
                float reach = width * float((jj / 16 + 1)) / 3.0;
                float2 tap = clamp(at + float2(cos(angle), sin(angle)) * scale * reach, float2(0.0), top);
                if (abs(marks.read(uint2(int2(tap)), 0).x - info.x) < 0.5) {
                    colour = float4(line.xyz * line.w, line.w);
                    found = 1;
                }
            }
        }
    }
    if (found == 0 && own > 0.5 && depth_on != 0) {
        k = 0;
        while (k < 8) {
            int kk = k;
            k = k + 1;
            if (kk >= mark.count) {
                break;
            }
            float4 ghost = mark.xray[kk];
            if (abs(own - mark.info[kk].x) < 0.5 && ghost.w > 0.0) {
                if (ae3d_shaders_depth_camera_behind(here.z, depth.read(uint2(int2(at)), 0).x, 0.00002)) {
                    colour = float4(ghost.xyz * ghost.w, ghost.w);
                }
                break;
            }
        }
    }
    ae_out.FragColor = colour;
    return ae_out;
}
