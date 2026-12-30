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
    float k = 0.0;
    while (k < 8.0 * 2.0) {
        float side = k < 8.0 ? 1.0 : -1.0;
        float j = k < 8.0 ? k : k - 8.0;
        k = k + 1.0;
        float f = (j + seed) / 8.0;
        vec2 off = way * (side * max(f * f * spread, j + 1.0));
        vec2 at = vec2((floor(fc.x + off.x) + 0.5) * px.x, (floor(fc.y + off.y) + 0.5) * px.y);
        if (at.x < 0.0 || at.x > 1.0 || at.y < 0.0 || at.y > 1.0) {
            continue;
        }
        float sd = texture(depth, at).x;
        if (ae3d_shaders_depth_camera_sky(sd)) {
            continue;
        }
        vec3 delta = ae3d_shaders_ssao_world_at(inv_view_projection, at, sd) - p;
        float reach = radius * (1.0 - 0.25 * fract(seed * 13.0 + f * 7.0));
        float nearer = dot(delta, toward);
        float apart = dot(delta, delta) - nearer * nearer;
        if (apart >= reach * reach) {
            continue;
        }
        float half_way = sqrt(reach * reach - apart);
        float into = max(nearer - half_way, 0.0);
        float out_ = min(nearer + half_way, radius * 2.0);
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
    filled = filled - (filled >> 1u & uint(1431655765));
    filled = (filled & uint(858993459)) + (filled >> 2u & uint(858993459));
    filled = filled + (filled >> 4u) & uint(252645135);
    filled = filled * uint(16843009) >> 24u;
    float ao = clamp(1.0 - float(filled) / 32.0 * intensity, 0.0, 1.0);
    ao = mix(1.0, ao, smoothstep(1.0, 4.0, pixels));
    FragColor = vec4(vec3(ao * weight, depth_of, weight), left);
}
