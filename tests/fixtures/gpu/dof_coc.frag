#version 450
// dof_coc: written by ae3d.gpu from its quote.

layout(std140, set = 0, binding = 0) uniform Params {
    vec2 texel;
    mat4 inv_view_projection;
    float focus;
    float aperture;
    float max_radius;
};
layout(set = 0, binding = 1) uniform sampler2D screen;
layout(set = 0, binding = 2) uniform sampler2D depth;

bool ae3d_shaders_depth_camera_sky(float d) {
    if ((0.0) == 0.0) {
        return d <= 0.0;
    }
    return d >= 0.99999;
}

float ae3d_shaders_dof_disc_radius(float z, float d, float focus, float aperture, float max_radius) {
    float r = aperture;
    if (!ae3d_shaders_depth_camera_sky(d)) {
        r = aperture * (z - focus) / max(z, 0.0001);
    }
    return clamp(r, 0.0 - max_radius, max_radius);
}

vec4 ae3d_shaders_depth_camera_unproject(mat4 inv_view_projection, vec2 uv, float depth) {
    return (inv_view_projection * vec4(vec3(uv.x * 2.0 - 1.0, uv.y * 2.0 - 1.0, depth), 1.0));
}

float ae3d_shaders_dof_view_depth(mat4 inv_view_projection, vec2 uv, float d) {
    vec4 p = ae3d_shaders_depth_camera_unproject(inv_view_projection, uv, d);
    return 1.0 / max(abs(p.w), 0.0000001);
}

float ae3d_shaders_dof_texel_disc(sampler2D depth, vec2 dsize, vec2 p, mat4 inv_view_projection, float focus, float aperture, float max_radius) {
    vec2 q = clamp(p, vec2(0.0, 0.0), dsize - vec2(1.0, 1.0));
    float d = texelFetch(depth, ivec2(q), 0).x;
    vec2 uv = (q + vec2(0.5, 0.5)) / dsize;
    return ae3d_shaders_dof_disc_radius(ae3d_shaders_dof_view_depth(inv_view_projection, uv, d), d, focus, aperture, max_radius);
}

layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 FragColor;

void main() {
    vec2 q = texel * 0.25;
    vec3 c = (texture(screen, uv + vec2(-q.x, -q.y)).rgb + texture(screen, uv + vec2(q.x, -q.y)).rgb + texture(screen, uv + vec2(-q.x, q.y)).rgb + texture(screen, uv + vec2(q.x, q.y)).rgb) * 0.25;
    vec2 dsize = vec2(textureSize(depth, 0));
    vec2 b = floor(uv * dsize - vec2(0.5, 0.5));
    float r0 = ae3d_shaders_dof_texel_disc(depth, dsize, b, inv_view_projection, focus, aperture, max_radius);
    float r1 = ae3d_shaders_dof_texel_disc(depth, dsize, b + vec2(1.0, 0.0), inv_view_projection, focus, aperture, max_radius);
    float r2 = ae3d_shaders_dof_texel_disc(depth, dsize, b + vec2(0.0, 1.0), inv_view_projection, focus, aperture, max_radius);
    float r3 = ae3d_shaders_dof_texel_disc(depth, dsize, b + vec2(1.0, 1.0), inv_view_projection, focus, aperture, max_radius);
    float r = r0;
    if (abs(r1) > abs(r)) {
        r = r1;
    }
    if (abs(r2) > abs(r)) {
        r = r2;
    }
    if (abs(r3) > abs(r)) {
        r = r3;
    }
    FragColor = vec4(c, r);
}
