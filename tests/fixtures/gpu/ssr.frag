#version 450
// ssr: written by ae3d.gpu from its quote.

layout(std140, set = 0, binding = 0) uniform Params {
    float strength;
    mat4 inv_view_projection;
    vec3 view_pos;
    float road_height;
    float surface_roughness;
    mat4 view_projection;
};
layout(set = 0, binding = 1) uniform sampler2D screen;
layout(set = 0, binding = 2) uniform sampler2D depth;
layout(set = 0, binding = 3) uniform sampler2D blur;

float ae3d_shaders_film_film_holds(float alpha) {
    if (alpha < 1.5) {
        return clamp(alpha, 0.0, 1.0);
    }
    return min(floor(log2(alpha)), 15.0) / 15.0;
}

bool ae3d_shaders_depth_camera_sky(float d) {
    if ((0.0) == 0.0) {
        return d <= 0.0;
    }
    return d >= 0.99999;
}

vec4 ae3d_shaders_depth_camera_unproject(mat4 inv_view_projection, vec2 uv, float depth) {
    return (inv_view_projection * vec4(vec3(uv.x * 2.0 - 1.0, uv.y * 2.0 - 1.0, depth), 1.0));
}

float ae3d_shaders_ssr_hash2(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ae3d_shaders_ssr_value_noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (vec2(3.0, 3.0) - f * 2.0);
    return mix(mix(ae3d_shaders_ssr_hash2(i), ae3d_shaders_ssr_hash2(i + vec2(1.0, 0.0)), f.x), mix(ae3d_shaders_ssr_hash2(i + vec2(0.0, 1.0)), ae3d_shaders_ssr_hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}

float ae3d_shaders_ssr_puddle(vec2 xz) {
    float n = ae3d_shaders_ssr_value_noise(xz * 0.35) * 0.6 + ae3d_shaders_ssr_value_noise(xz * 0.9) * 0.3 + ae3d_shaders_ssr_value_noise(xz * 2.7) * 0.1;
    return smoothstep(0.55, 0.62, n);
}

float ae3d_shaders_ssr_passed(vec3 eye, vec3 at, vec3 drawn, float plane, float texel_angle) {
    float away = distance(eye, drawn);
    if (drawn.y - plane < 1.5 * texel_angle * away) {
        return 0.0 - 1.0;
    }
    return distance(eye, at) - away;
}

vec3 ae3d_shaders_ssao_world_at(mat4 inv_view_projection, vec2 uv, float depth) {
    vec4 world = ae3d_shaders_depth_camera_unproject(inv_view_projection, uv, depth);
    return world.xyz / world.w;
}

vec3 ae3d_shaders_ssr_reflection_at(sampler2D screen, sampler2D blur, vec2 uv, float radius, vec2 seed) {
    if (radius < 0.0005) {
        return texture(screen, uv).rgb;
    }
    float turn = ae3d_shaders_ssr_hash2(seed) * 6.2831853;
    float c = cos(turn);
    float s = sin(turn);
    vec2 size = vec2(textureSize(screen, 0));
    vec2 aspect = vec2(1.0, size.x / size.y);
    bool wide = radius * size.x > 8.0;
    vec3 sum = vec3(0.0, 0.0, 0.0);
    vec2 axis = vec2(c, s);
    vec2 across = vec2(-s, c);
    vec2 d0 = axis * (radius * 0.35355339) * aspect;
    vec2 d1 = (axis + across) * (radius * 0.43301270) * aspect;
    vec2 d2 = across * (radius * 0.79056942) * aspect;
    vec2 d3 = (across - axis) * (radius * 0.66143783) * aspect;
    vec2 low = vec2(0.001, 0.001);
    vec2 high = vec2(0.999, 0.999);
    if (wide) {
        sum = sum + texture(blur, clamp(uv + d0, low, high)).rgb;
        sum = sum + texture(blur, clamp(uv - d0, low, high)).rgb;
        sum = sum + texture(blur, clamp(uv + d1, low, high)).rgb;
        sum = sum + texture(blur, clamp(uv - d1, low, high)).rgb;
        sum = sum + texture(blur, clamp(uv + d2, low, high)).rgb;
        sum = sum + texture(blur, clamp(uv - d2, low, high)).rgb;
        sum = sum + texture(blur, clamp(uv + d3, low, high)).rgb;
        sum = sum + texture(blur, clamp(uv - d3, low, high)).rgb;
    } else {
        sum = sum + texture(screen, clamp(uv + d0, low, high)).rgb;
        sum = sum + texture(screen, clamp(uv - d0, low, high)).rgb;
        sum = sum + texture(screen, clamp(uv + d1, low, high)).rgb;
        sum = sum + texture(screen, clamp(uv - d1, low, high)).rgb;
        sum = sum + texture(screen, clamp(uv + d2, low, high)).rgb;
        sum = sum + texture(screen, clamp(uv - d2, low, high)).rgb;
        sum = sum + texture(screen, clamp(uv + d3, low, high)).rgb;
        sum = sum + texture(screen, clamp(uv - d3, low, high)).rgb;
    }
    return sum * 0.125;
}

float ae3d_shaders_film_film_share(float alpha) {
    if (alpha < 1.5) {
        return 0.0;
    }
    return clamp((alpha * exp2(0.0 - floor(log2(alpha))) - 1.002) / 0.996, 0.0, 1.0);
}

layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 FragColor;

void main() {
    vec3 scene = texture(screen, uv).rgb;
    float film = texelFetch(screen, ivec2((uv * vec2(textureSize(screen, 0)))), 0).w;
    float holds = ae3d_shaders_film_film_holds(film);
    if (strength <= 0.0 || holds <= 0.002) {
        FragColor = vec4(scene, 1.0);
        return;
    }
    float stored = texture(depth, uv).x;
    if (ae3d_shaders_depth_camera_sky(stored)) {
        FragColor = vec4(scene, 1.0);
        return;
    }
    vec4 here = ae3d_shaders_depth_camera_unproject(inv_view_projection, uv, stored);
    vec3 p = here.xyz / here.w;
    vec2 size = vec2(textureSize(depth, 0));
    vec2 texel = vec2(1.0 / size.x, 1.0 / size.y);
    vec4 next = here + inv_view_projection[0] * (2.0 * texel.x) + inv_view_projection[1] * (2.0 * texel.y);
    vec3 v = normalize(p - view_pos);
    float pixel_angle = length(normalize(next.xyz - view_pos * next.w) - v);
    float tolerance = 0.06 + distance(view_pos, p) * pixel_angle;
    float offset_y = abs(p.y - road_height);
    if (offset_y > tolerance) {
        FragColor = vec4(scene, 1.0);
        return;
    }
    vec3 r = reflect(v, vec3(0.0, 1.0, 0.0));
    float cos_look = clamp(-v.y, 0.0, 1.0);
    float fresnel = 0.02 + 0.98 * pow(1.0 - cos_look, 5.0);
    float pool = 1.0;
    if (surface_roughness < 0.0) {
        pool = ae3d_shaders_ssr_puddle(vec2(p.x, p.z));
    }
    float road = 1.0 - smoothstep(tolerance - 0.03, tolerance, offset_y);
    float wet = mix(0.6, 1.0, pool) * road * holds;
    float rough = surface_roughness;
    if (surface_roughness < 0.0) {
        rough = mix(0.35, 0.02, pool);
    }
    float step_len = 0.25;
    vec3 pos = p + r * step_len;
    vec3 prev = p;
    vec3 hit = scene;
    float edge_fade = 0.0;
    int i = 0;
    int steps = 64;
    if (surface_roughness < 0.0) {
        steps = 51;
    }
    while (i < steps) {
        vec4 clip = (view_projection * vec4(pos, 1.0));
        if (clip.w <= 0.0) {
            break;
        }
        vec2 suv = vec2(clip.x / clip.w * 0.5 + 0.5, clip.y / clip.w * 0.5 + 0.5);
        if (suv.x < 0.0 || suv.x > 1.0 || suv.y < 0.0 || suv.y > 1.0) {
            break;
        }
        float behind = ae3d_shaders_ssr_passed(view_pos, pos, ae3d_shaders_ssao_world_at(inv_view_projection, suv, texture(depth, suv).x), p.y, pixel_angle);
        if (behind > 0.03 && behind < step_len * 2.0 + 0.2) {
            vec3 lo = prev;
            vec3 hi = pos;
            float residual = behind;
            int k = 0;
            while (k < 4) {
                vec3 mid = (lo + hi) * 0.5;
                vec4 mclip = (view_projection * vec4(mid, 1.0));
                vec2 muv = vec2(mclip.x / mclip.w * 0.5 + 0.5, mclip.y / mclip.w * 0.5 + 0.5);
                float gap = ae3d_shaders_ssr_passed(view_pos, mid, ae3d_shaders_ssao_world_at(inv_view_projection, muv, texture(depth, muv).x), p.y, pixel_angle);
                if (gap > 0.0) {
                    hi = mid;
                    residual = gap;
                } else {
                    lo = mid;
                }
                k = k + 1;
            }
            vec4 hclip = (view_projection * vec4(hi, 1.0));
            vec2 huv = vec2(hclip.x / hclip.w * 0.5 + 0.5, hclip.y / hclip.w * 0.5 + 0.5);
            float travelled = distance(p, hi);
            float radius = min(rough * travelled / max(distance(view_pos, hi), 0.5) * 0.35, 0.06);
            hit = ae3d_shaders_ssr_reflection_at(screen, blur, huv, radius, uv * 1024.0);
            float edge = min(min(huv.x, 1.0 - huv.x), min(huv.y, 1.0 - huv.y));
            edge_fade = smoothstep(0.0, 0.125 + radius, edge);
            if (surface_roughness < 0.0) {
                edge_fade = edge_fade * (1.0 - smoothstep(15.0, 55.0, travelled));
            }
            float thickness = step_len * 2.0 + 0.2;
            edge_fade = edge_fade * (1.0 - smoothstep(thickness * 0.25, thickness, residual));
            break;
        }
        prev = pos;
        pos = pos + r * step_len;
        step_len = step_len * 1.05;
        i = i + 1;
    }
    float hides = min(strength, 1.0) * road * holds * edge_fade;
    FragColor = vec4(scene * (1.0 - hides * ae3d_shaders_film_film_share(film)) + hit * (strength * fresnel * wet * edge_fade), 1.0);
}
