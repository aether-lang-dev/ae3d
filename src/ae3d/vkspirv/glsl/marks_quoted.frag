#version 450
// marks: written by ae3d.gpu from its quote.

struct Marks {
    int count;
    vec4 info[8];
    vec4 outline[8];
    vec4 xray[8];
};
layout(std140, set = 0, binding = 0) uniform Params {
    vec2 size;
    vec2 scale;
    Marks mark;
    int depth_on;
};
layout(set = 0, binding = 1) uniform sampler2D marks;
layout(set = 0, binding = 2) uniform sampler2D depth;

bool ae3d_shaders_depth_camera_behind(float d, float surface, float tolerance) {
    if ((0.0) == 0.0) {
        return d < surface - tolerance;
    }
    return d > surface + tolerance;
}

layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 FragColor;

void main() {
    vec2 top = size - vec2(1.0);
    vec2 at = clamp(gl_FragCoord.xy * scale, vec2(0.0), top);
    vec4 here = texelFetch(marks, ivec2(at), 0);
    float own = here.x;
    vec4 colour = vec4(0.0);
    int found = 0;
    int k = 0;
    while (k < 8) {
        int kk = k;
        k = k + 1;
        if (kk >= mark.count || found != 0) {
            break;
        }
        vec4 info = mark.info[kk];
        float width = info.y;
        vec4 line = mark.outline[kk];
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
                vec2 tap = clamp(at + vec2(cos(angle), sin(angle)) * scale * reach, vec2(0.0), top);
                if (abs(texelFetch(marks, ivec2(tap), 0).x - info.x) < 0.5) {
                    colour = vec4(line.xyz * line.w, line.w);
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
            vec4 ghost = mark.xray[kk];
            if (abs(own - mark.info[kk].x) < 0.5 && ghost.w > 0.0) {
                if (ae3d_shaders_depth_camera_behind(here.z, texelFetch(depth, ivec2(at), 0).x, 0.00002)) {
                    colour = vec4(ghost.xyz * ghost.w, ghost.w);
                }
                break;
            }
        }
    }
    FragColor = colour;
}
