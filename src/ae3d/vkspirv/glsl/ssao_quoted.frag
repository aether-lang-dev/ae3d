#version 450
// ssao: written by ae3d.gpu from its quote.

layout(std140, set = 0, binding = 0) uniform Params {
    vec2 screen_size;
    float hides;
    mat4 inv_view_projection;
    float intensity;
    vec3 view_pos;
    mat4 view_projection;
    float radius;
    float frame;
};
layout(set = 0, binding = 1) uniform sampler2D depth;
layout(set = 0, binding = 2) uniform sampler2D hidden;

vec4 ae3d_shaders_depth_camera_unproject(mat4 inv_view_projection, vec2 uv, float depth) {
    return (inv_view_projection * vec4(vec3(uv.x * 2.0 - 1.0, uv.y * 2.0 - 1.0, depth), 1.0));
}

vec3 ae3d_shaders_ssao_world_at(mat4 inv_view_projection, vec2 uv, float depth) {
    vec4 world = ae3d_shaders_depth_camera_unproject(inv_view_projection, uv, depth);
    return world.xyz / world.w;
}

bool ae3d_shaders_depth_camera_sky(float d) {
    if ((0.0) == 0.0) {
        return d <= 0.0;
    }
    return d >= 0.99999;
}

float ae3d_shaders_ssao_dither(vec2 pixel) {
    return fract(52.9829189 * fract(dot(pixel, vec2(0.06711056, 0.00583715))));
}

float ae3d_shaders_ssao_ssao_step(float j, float seed, float spread) {
    float f = (j + seed) / 8.0;
    return max(f * f * spread, j + 1.0);
}

vec4 ae3d_shaders_ssao_seen_from(sampler2D depth, mat4 inv_view_projection, mat4 view_projection, vec3 p, vec2 at, vec2 px) {
    vec2 uv = vec2((floor(at.x) + 0.5) * px.x, (floor(at.y) + 0.5) * px.y);
    if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
        return vec4(vec3(0.0), 0.0);
    }
    float d = texture(depth, uv).x;
    if (ae3d_shaders_depth_camera_sky(d)) {
        return vec4(vec3(0.0), 1000000.0);
    }
    vec3 q = ae3d_shaders_ssao_world_at(inv_view_projection, uv, d);
    return vec4(q - p, (view_projection * vec4(q, 1.0)).w);
}

float ae3d_shaders_ssao_depth_taken(float wide, float over, float radius) {
    return min(wide * (1.0 + over * min(wide * 10.0, 10.0 - 1.0)), mix(max(0.5, radius / 6.0), radius * 2.0, over));
}

float ae3d_shaders_ssao_swept(vec3 d, vec3 laid, vec3 along, float side) {
    float high = dot(d, laid);
    float far = dot(d, along);
    if (high <= 0.0) {
        return side < 0.0 ? 0.0 : 1.0;
    }
    return 0.5 + 0.5 * far / max(sqrt(high * high + far * far), 0.000001);
}

layout(location = 0) in vec2 uv_in;
layout(location = 0) out vec4 FragColor;

void main() {
    vec2 full = vec2(textureSize(depth, 0));
    vec2 scale = vec2(full.x / screen_size.x, full.y / screen_size.y);
    vec2 drawn = gl_FragCoord.xy;
    vec2 fc = vec2(floor(drawn.x) * scale.x + 0.5, floor(drawn.y) * scale.y + 0.5);
    vec2 uv = vec2(fc.x / full.x, fc.y / full.y);
    float d = texture(depth, uv).x;
    float left = 1.0;
    if (hides > 0.0) {
        float seen = texelFetch(hidden, ivec2(fc), 0).x;
        if (scale.x > 1.5) {
            seen = (seen + texelFetch(hidden, ivec2((fc + vec2(1.0, 0.0))), 0).x + texelFetch(hidden, ivec2((fc + vec2(0.0, 1.0))), 0).x + texelFetch(hidden, ivec2((fc + vec2(1.0, 1.0))), 0).x) * 0.25;
        }
        left = clamp(1.0 - hides * seen, 0.0, 1.0);
    }
    vec3 p = ae3d_shaders_ssao_world_at(inv_view_projection, uv, d);
    if (ae3d_shaders_depth_camera_sky(d) || intensity <= 0.0) {
        FragColor = vec4(vec3(1.0, 0.0, 1.0), left);
        return;
    }
    vec2 px = vec2(1.0 / full.x, 1.0 / full.y);
    vec2 ul = uv - vec2(px.x, 0.0);
    float dl = texture(depth, ul).x;
    vec3 pl = ae3d_shaders_ssao_world_at(inv_view_projection, ul, dl);
    vec2 ur = uv + vec2(px.x, 0.0);
    float dr = texture(depth, ur).x;
    vec3 pr = ae3d_shaders_ssao_world_at(inv_view_projection, ur, dr);
    vec2 above = vec2(0.0, px.y * (-1.0));
    vec2 ud = uv - above;
    float dd = texture(depth, ud).x;
    vec3 pd = ae3d_shaders_ssao_world_at(inv_view_projection, ud, dd);
    vec2 uu = uv + above;
    float du = texture(depth, uu).x;
    vec3 pu = ae3d_shaders_ssao_world_at(inv_view_projection, uu, du);
    vec3 dx = abs(dl - d) < abs(dr - d) ? p - pl : pr - p;
    vec3 dy = abs(dd - d) < abs(du - d) ? p - pd : pu - p;
    vec3 n = normalize(cross(dx, dy));
    float eye = distance(view_pos, p);
    vec3 across = normalize(vec3(view_projection[0][0], view_projection[1][0], view_projection[2][0]));
    vec3 row = vec3(view_projection[0][1], view_projection[1][1], view_projection[2][1]);
    vec3 upward = normalize(row);
    vec3 toward = (view_pos - p) / eye;
    float depth_of = (view_projection * vec4(p, 1.0)).w;
    float pixels = radius * length(row) * 0.5 * full.y / max(depth_of, 0.0001);
    float spread = min(pixels, full.y * 0.25);
    float flip = (-1.0);
    vec2 pixel = flip < 0.0 ? vec2(fc.x, full.y - fc.y) : fc;
    float a = fract(ae3d_shaders_ssao_dither(pixel) + frame * 0.7548776662) * 3.14159265;
    float seed = fract(ae3d_shaders_ssao_dither(pixel + vec2(47.0, 17.0)) + frame * 0.569840291);
    vec2 way = vec2(cos(a), sin(a) * flip);
    vec3 axis = normalize(cross(across * way.x + upward * way.y, toward));
    vec3 laid = n - axis * dot(n, axis);
    float weight = max(length(laid), 0.0001);
    laid = laid / weight;
    vec3 along = cross(laid, axis);
    uint filled = uint(0);
    float fine = radius / max(pixels * depth_of, 0.000001);
    float over = smoothstep(0.7, 1.0, dot(n, toward));
    float side = 1.0;
    while (side > -2.0) {
        float ends = 1000000.0;
        float j = 8.0 - 1.0;
        float out_at = ae3d_shaders_ssao_ssao_step(j, seed, spread);
        vec4 found = ae3d_shaders_ssao_seen_from(depth, inv_view_projection, view_projection, p, fc + way * (side * out_at), px);
        while (j >= 0.0) {
            float f = (j + seed) / 8.0;
            float in_at = 0.0;
            vec4 next = vec4(vec3(0.0), depth_of);
            if (j > 0.0) {
                in_at = ae3d_shaders_ssao_ssao_step(j - 1.0, seed, spread);
                next = ae3d_shaders_ssao_seen_from(depth, inv_view_projection, view_projection, p, fc + way * (side * in_at), px);
            }
            j = j - 1.0;
            vec3 delta = found.xyz;
            float w = found.w;
            float held_at = out_at;
            float outer = ends;
            float apart_at = (held_at - in_at) * fine;
            float starts = depth_of - w > held_at * fine * w ? 0.0 : -1000000.0;
            if (next.w - w > apart_at * w) {
                starts = (held_at + in_at) * 0.5;
            }
            if (w - next.w > apart_at * next.w) {
                ends = (held_at + in_at) * 0.5;
            } else if (next.w - w > apart_at * w) {
                ends = 1000000.0;
            }
            found = next;
            out_at = in_at;
            if (w <= 0.0 || w >= 1000000.0) {
                continue;
            }
            float reach = radius * (1.0 - 0.25 * fract(seed * 13.0 + f * 7.0));
            float deep = ae3d_shaders_ssao_depth_taken((outer - starts) * fine * w, over, radius);
            float nearer = dot(delta, toward);
            float apart = dot(delta, delta) - nearer * nearer;
            if (apart >= reach * reach) {
                continue;
            }
            float half_way = sqrt(reach * reach - apart);
            float into = max(nearer - half_way, 0.0);
            float out_ = min(min(nearer + half_way, radius * 2.0), deep);
            if (into >= out_) {
                continue;
            }
            float front = ae3d_shaders_ssao_swept(delta - toward * into, laid, along, side);
            float back = ae3d_shaders_ssao_swept(delta - toward * out_, laid, along, side);
            int first = int((min(front, back) * 32.0 + 0.5));
            int sectors = int((max(front, back) * 32.0 + 0.5)) - first;
            if (sectors > 0) {
                filled = filled | uint(-1) >> 32 - sectors << first;
            }
        }
        side = side - 2.0;
    }
    filled = filled - (filled >> 1u & uint(1431655765));
    filled = (filled & uint(858993459)) + (filled >> 2u & uint(858993459));
    filled = filled + (filled >> 4u) & uint(252645135);
    filled = filled * uint(16843009) >> 24u;
    float ao = clamp(1.0 - float(filled) / 32.0 * intensity, 0.0, 1.0);
    ao = mix(1.0, ao, smoothstep(1.0, 4.0, pixels));
    FragColor = vec4(vec3(ao * weight, depth_of, weight), left);
}
