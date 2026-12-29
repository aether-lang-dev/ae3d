// ssr: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;

struct ae_Params {
    float strength;
    char ae_pad0[12];
    float4x4 inv_view_projection;
    packed_float3 view_pos;
    float road_height;
    float surface_roughness;
    char ae_pad1[12];
    float4x4 view_projection;
};
static_assert(sizeof(ae_Params) == 176, "ae_Params: std140");
static_assert(__builtin_offsetof(ae_Params, strength) == 0, "ae_Params.strength: std140");
static_assert(__builtin_offsetof(ae_Params, inv_view_projection) == 16, "ae_Params.inv_view_projection: std140");
static_assert(__builtin_offsetof(ae_Params, view_pos) == 80, "ae_Params.view_pos: std140");
static_assert(__builtin_offsetof(ae_Params, road_height) == 92, "ae_Params.road_height: std140");
static_assert(__builtin_offsetof(ae_Params, surface_roughness) == 96, "ae_Params.surface_roughness: std140");
static_assert(__builtin_offsetof(ae_Params, view_projection) == 112, "ae_Params.view_projection: std140");

struct ae_ssr_in {
    float2 uv [[user(locn0)]];
};

struct ae_ssr_frag_out {
    float4 FragColor [[color(0)]];
};

static float ae3d_shaders_film_film_holds(float alpha) {
    if (alpha < 1.5) {
        return clamp(alpha, 0.0, 1.0);
    }
    return min(floor(log2(alpha)), 15.0) / 15.0;
}

static bool ae3d_shaders_depth_camera_sky(float d) {
    if ((0.0) == 0.0) {
        return d <= 0.0;
    }
    return d >= 0.99999;
}

static float4 ae3d_shaders_depth_camera_unproject(float4x4 inv_view_projection, float2 uv, float depth) {
    return (inv_view_projection * float4(float3(uv.x * 2.0 - 1.0, uv.y * 2.0 - 1.0, depth), 1.0));
}

static float ae3d_shaders_ssr_hash2(float2 p) {
    return fract(sin(dot(p, float2(127.1, 311.7))) * 43758.5453);
}

static float ae3d_shaders_ssr_value_noise(float2 p) {
    float2 i = floor(p);
    float2 f = fract(p);
    f = f * f * (float2(3.0, 3.0) - f * 2.0);
    return mix(mix(ae3d_shaders_ssr_hash2(i), ae3d_shaders_ssr_hash2(i + float2(1.0, 0.0)), f.x), mix(ae3d_shaders_ssr_hash2(i + float2(0.0, 1.0)), ae3d_shaders_ssr_hash2(i + float2(1.0, 1.0)), f.x), f.y);
}

static float ae3d_shaders_ssr_puddle(float2 xz) {
    float n = ae3d_shaders_ssr_value_noise(xz * 0.35) * 0.6 + ae3d_shaders_ssr_value_noise(xz * 0.9) * 0.3 + ae3d_shaders_ssr_value_noise(xz * 2.7) * 0.1;
    return smoothstep(0.55, 0.62, n);
}

static float ae3d_shaders_ssr_passed(float3 eye, float3 at, float3 drawn, float plane, float texel_angle) {
    float away = distance(eye, drawn);
    if (drawn.y - plane < 1.5 * texel_angle * away) {
        return 0.0 - 1.0;
    }
    return distance(eye, at) - away;
}

static float3 ae3d_shaders_ssao_world_at(float4x4 inv_view_projection, float2 uv, float depth) {
    float4 world = ae3d_shaders_depth_camera_unproject(inv_view_projection, uv, depth);
    return world.xyz / world.w;
}

static float3 ae3d_shaders_ssr_reflection_at(texture2d<float> screen, sampler ae_smp_screen, texture2d<float> blur, sampler ae_smp_blur, float2 uv, float radius, float2 seed) {
    if (radius < 0.0005) {
        return screen.sample(ae_smp_screen, uv).rgb;
    }
    float turn = ae3d_shaders_ssr_hash2(seed) * 6.2831853;
    float c = cos(turn);
    float s = sin(turn);
    float2 size = float2(float(screen.get_width()), float(screen.get_height()));
    float2 aspect = float2(1.0, size.x / size.y);
    bool wide = radius * size.x > 8.0;
    float3 sum = float3(0.0, 0.0, 0.0);
    float2 axis = float2(c, s);
    float2 across = float2(-s, c);
    float2 d0 = axis * (radius * 0.35355339) * aspect;
    float2 d1 = (axis + across) * (radius * 0.43301270) * aspect;
    float2 d2 = across * (radius * 0.79056942) * aspect;
    float2 d3 = (across - axis) * (radius * 0.66143783) * aspect;
    float2 low = float2(0.001, 0.001);
    float2 high = float2(0.999, 0.999);
    if (wide) {
        sum = sum + blur.sample(ae_smp_blur, clamp(uv + d0, low, high)).rgb;
        sum = sum + blur.sample(ae_smp_blur, clamp(uv - d0, low, high)).rgb;
        sum = sum + blur.sample(ae_smp_blur, clamp(uv + d1, low, high)).rgb;
        sum = sum + blur.sample(ae_smp_blur, clamp(uv - d1, low, high)).rgb;
        sum = sum + blur.sample(ae_smp_blur, clamp(uv + d2, low, high)).rgb;
        sum = sum + blur.sample(ae_smp_blur, clamp(uv - d2, low, high)).rgb;
        sum = sum + blur.sample(ae_smp_blur, clamp(uv + d3, low, high)).rgb;
        sum = sum + blur.sample(ae_smp_blur, clamp(uv - d3, low, high)).rgb;
    } else {
        sum = sum + screen.sample(ae_smp_screen, clamp(uv + d0, low, high)).rgb;
        sum = sum + screen.sample(ae_smp_screen, clamp(uv - d0, low, high)).rgb;
        sum = sum + screen.sample(ae_smp_screen, clamp(uv + d1, low, high)).rgb;
        sum = sum + screen.sample(ae_smp_screen, clamp(uv - d1, low, high)).rgb;
        sum = sum + screen.sample(ae_smp_screen, clamp(uv + d2, low, high)).rgb;
        sum = sum + screen.sample(ae_smp_screen, clamp(uv - d2, low, high)).rgb;
        sum = sum + screen.sample(ae_smp_screen, clamp(uv + d3, low, high)).rgb;
        sum = sum + screen.sample(ae_smp_screen, clamp(uv - d3, low, high)).rgb;
    }
    return sum * 0.125;
}

static float ae3d_shaders_film_film_share(float alpha) {
    if (alpha < 1.5) {
        return 0.0;
    }
    return clamp((alpha * exp2(0.0 - floor(log2(alpha))) - 1.002) / 0.996, 0.0, 1.0);
}

fragment ae_ssr_frag_out ae_ssr_fragment(
    ae_ssr_in ae_in [[stage_in]],
    constant ae_Params& ae_params [[buffer(0)]],
    texture2d<float> screen [[texture(0)]], sampler ae_smp_screen [[sampler(0)]],
    texture2d<float> depth [[texture(1)]], sampler ae_smp_depth [[sampler(1)]],
    texture2d<float> blur [[texture(2)]], sampler ae_smp_blur [[sampler(2)]]) {
    ae_ssr_frag_out ae_out;
    float2 uv = ae_in.uv;
    constant float& strength = ae_params.strength;
    constant float4x4& inv_view_projection = ae_params.inv_view_projection;
    constant packed_float3& view_pos = ae_params.view_pos;
    constant float& road_height = ae_params.road_height;
    constant float& surface_roughness = ae_params.surface_roughness;
    constant float4x4& view_projection = ae_params.view_projection;
    float3 scene = screen.sample(ae_smp_screen, uv).rgb;
    float film = screen.read(uint2(int2((uv * float2(float(screen.get_width()), float(screen.get_height()))))), 0).w;
    float holds = ae3d_shaders_film_film_holds(film);
    if (strength <= 0.0 || holds <= 0.002) {
        ae_out.FragColor = float4(scene, 1.0);
        return ae_out;
    }
    float stored = depth.sample(ae_smp_depth, uv).x;
    if (ae3d_shaders_depth_camera_sky(stored)) {
        ae_out.FragColor = float4(scene, 1.0);
        return ae_out;
    }
    float4 here = ae3d_shaders_depth_camera_unproject(inv_view_projection, uv, stored);
    float3 p = here.xyz / here.w;
    float2 size = float2(float(depth.get_width()), float(depth.get_height()));
    float2 texel = float2(1.0 / size.x, 1.0 / size.y);
    float4 next = here + inv_view_projection[0] * (2.0 * texel.x) + inv_view_projection[1] * (2.0 * texel.y);
    float3 v = normalize(p - view_pos);
    float pixel_angle = length(normalize(next.xyz - view_pos * next.w) - v);
    float tolerance = 0.06 + distance(view_pos, p) * pixel_angle;
    float offset_y = abs(p.y - road_height);
    if (offset_y > tolerance) {
        ae_out.FragColor = float4(scene, 1.0);
        return ae_out;
    }
    float3 r = reflect(v, float3(0.0, 1.0, 0.0));
    float cos_look = clamp(-v.y, 0.0, 1.0);
    float fresnel = 0.02 + 0.98 * pow(1.0 - cos_look, 5.0);
    float pool = 1.0;
    if (surface_roughness < 0.0) {
        pool = ae3d_shaders_ssr_puddle(float2(p.x, p.z));
    }
    float road = 1.0 - smoothstep(tolerance - 0.03, tolerance, offset_y);
    float wet = mix(0.6, 1.0, pool) * road * holds;
    float rough = surface_roughness;
    if (surface_roughness < 0.0) {
        rough = mix(0.35, 0.02, pool);
    }
    float step_len = 0.25;
    float3 pos = p + r * step_len;
    float3 prev = p;
    float3 hit = scene;
    float edge_fade = 0.0;
    int i = 0;
    int steps = 64;
    if (surface_roughness < 0.0) {
        steps = 51;
    }
    while (i < steps) {
        float4 clip = (view_projection * float4(pos, 1.0));
        if (clip.w <= 0.0) {
            break;
        }
        float2 suv = float2(clip.x / clip.w * 0.5 + 0.5, clip.y / clip.w * 0.5 + 0.5);
        if (suv.x < 0.0 || suv.x > 1.0 || suv.y < 0.0 || suv.y > 1.0) {
            break;
        }
        float behind = ae3d_shaders_ssr_passed(view_pos, pos, ae3d_shaders_ssao_world_at(inv_view_projection, suv, depth.sample(ae_smp_depth, suv).x), p.y, pixel_angle);
        if (behind > 0.03 && behind < step_len * 2.0 + 0.2) {
            float3 lo = prev;
            float3 hi = pos;
            float residual = behind;
            int k = 0;
            while (k < 4) {
                float3 mid = (lo + hi) * 0.5;
                float4 mclip = (view_projection * float4(mid, 1.0));
                float2 muv = float2(mclip.x / mclip.w * 0.5 + 0.5, mclip.y / mclip.w * 0.5 + 0.5);
                float gap = ae3d_shaders_ssr_passed(view_pos, mid, ae3d_shaders_ssao_world_at(inv_view_projection, muv, depth.sample(ae_smp_depth, muv).x), p.y, pixel_angle);
                if (gap > 0.0) {
                    hi = mid;
                    residual = gap;
                } else {
                    lo = mid;
                }
                k = k + 1;
            }
            float4 hclip = (view_projection * float4(hi, 1.0));
            float2 huv = float2(hclip.x / hclip.w * 0.5 + 0.5, hclip.y / hclip.w * 0.5 + 0.5);
            float travelled = distance(p, hi);
            float radius = min(rough * travelled / max(distance(view_pos, hi), 0.5) * 0.35, 0.06);
            hit = ae3d_shaders_ssr_reflection_at(screen, ae_smp_screen, blur, ae_smp_blur, huv, radius, uv * 1024.0);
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
    ae_out.FragColor = float4(scene * (1.0 - hides * ae3d_shaders_film_film_share(film)) + hit * (strength * fresnel * wet * edge_fade), 1.0);
    return ae_out;
}
