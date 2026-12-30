#version 450
// sea: written by ae3d.gpu from its quote.

struct WorldLight {
    vec3 position;
    vec3 colour;
    float intensity;
    float temperature;
    int kind;
    vec3 direction;
    float constant;
    float linear;
    float quadratic;
    float cos_outer;
    float cos_inner;
};
struct KeyLight {
    vec3 position;
    vec3 direction;
    vec3 colour;
    float intensity;
};
struct Eye {
    mat4 view_projection;
    mat4 prev_view_projection;
    mat4 inv_view_projection;
    vec3 position;
    float far;
    vec2 jitter;
    vec2 screen_size;
    int depth_on;
    vec4 depth_plane;
    int history;
    int capture;
    float ray_reach;
    int ray_frame;
    int film;
    int wide_lights;
    float least_light;
};
struct Water {
    float time;
    float speed;
    float height;
    vec3 directions[4];
    float amplitudes[4];
    float frequencies[4];
    float speeds[4];
    float phases[4];
    vec3 colour;
    float opacity;
    int foam;
    float foam_intensity;
    int caustics;
    float caustics_intensity;
    float caustics_scale;
    int reflection;
    float reflection_intensity;
    int distortion;
    float distortion_intensity;
    int normal_mapping;
    float normal_intensity;
    float depth_fade;
    float shore_foam;
    vec3 sky_colour;
    vec3 horizon_colour;
    int sky_texture;
    int sky_capture;
    int ripples;
    vec3 ripple_area;
    vec3 crest_colour;
    float crest_strength;
    float shadow_intensity;
    float shadow_softness;
    float glitter;
};
struct ShadowCascades {
    int on;
    mat4 matrices[4];
    vec4 splits;
    vec4 texel_world;
    int count;
};
struct WorldState {
    WorldLight lights[16];
    int light_count;
    vec3 shadow_direction;
    float cloud_cover;
    vec3 cloud_sun;
    float time;
    float wetness;
    float normal_strength;
    float occlusion_strength;
    int gi_off;
    int rays;
    float sun_angle;
    float ray_occlusion;
    float ray_occlusion_strength;
    float ray_lamp_radius;
    int sun_rays;
    vec4 wind;
    vec4 wind_clock;
    vec4 wind_drift;
    vec4 cloud_shadow;
    vec4 cloud_drift;
    vec4 dry[12];
    int dry_count;
    float rain_rate;
    float rain_clock;
};
struct Grid {
    vec4 dims;
    vec4 depth;
    mat4 view_projection;
    int lamp_base;
    int key_lamp;
    int decals;
    int decal_base;
    int decal_words;
};
struct Weather {
    int fog;
    float fog_start;
    float fog_end;
    vec3 fog_radiance;
    float fog_intensity;
    vec4 fog_height;
    float overcast;
    vec3 overcast_colour;
};
layout(std140, set = 1, binding = 0) uniform CameraBlock {
    Eye eye;
    ShadowCascades cascades;
    Grid grid;
};
layout(std140, set = 2, binding = 0) uniform WorldBlock {
    WorldState world;
};
layout(std140, set = 0, binding = 0) uniform Params {
    KeyLight key;
    Water water;
    Weather climate;
};
layout(set = 0, binding = 1) uniform sampler2D ripple_mask;
layout(set = 1, binding = 1) uniform sampler2D shadow_map;
layout(set = 1, binding = 4) uniform sampler2D lamp_shadow_map;
layout(set = 0, binding = 2) uniform sampler2D sky_irradiance;
layout(set = 0, binding = 3) uniform sampler2D scene_depth;
layout(set = 0, binding = 4) uniform sampler2D sky_light_map;
layout(set = 0, binding = 5) uniform sampler2D sky_image;
layout(std430, set = 1, binding = 2) readonly buffer cluster_lights_buffer { vec4 cluster_lights[]; };
layout(std430, set = 1, binding = 3) readonly buffer cluster_words_buffer { float cluster_words[]; };

struct ClusterLamp {
    WorldLight light;
    float reach;
    int slot;
    float skip_ray;
};

layout(location = 2) in vec3 world_pos;
layout(location = 3) in vec4 clip_now;
layout(location = 4) in vec4 clip_prev;
layout(location = 5) in float eye_below;

float ae3d_shaders_sea_sea_hash(vec2 p) {
    vec3 p3_0 = fract(vec3(p.x, p.y, p.x) * 0.1031);
    vec3 p3 = p3_0 + vec3(dot(p3_0, vec3(p3_0.y, p3_0.z, p3_0.x) + vec3(33.33)));
    return fract((p3.x + p3.y) * p3.z);
}

float ae3d_shaders_sea_sea_noise(vec2 st) {
    vec2 i = floor(st);
    vec2 f = fract(st);
    float a = ae3d_shaders_sea_sea_hash(i);
    float b = ae3d_shaders_sea_sea_hash(i + vec2(1.0, 0.0));
    float c = ae3d_shaders_sea_sea_hash(i + vec2(0.0, 1.0));
    float d = ae3d_shaders_sea_sea_hash(i + vec2(1.0, 1.0));
    vec2 u = f * f * f * (f * (f * 6.0 - vec2(15.0)) + vec2(10.0));
    return mix(a, b, u.x) + (c - a) * u.y * (1.0 - u.x) + (d - b) * u.x * u.y;
}

vec3 ae3d_shaders_sea_sea_noised(vec2 st) {
    vec2 i = floor(st);
    vec2 f = fract(st);
    float a = ae3d_shaders_sea_sea_hash(i);
    float b = ae3d_shaders_sea_sea_hash(i + vec2(1.0, 0.0));
    float c = ae3d_shaders_sea_sea_hash(i + vec2(0.0, 1.0));
    float d = ae3d_shaders_sea_sea_hash(i + vec2(1.0, 1.0));
    vec2 u = f * f * f * (f * (f * 6.0 - vec2(15.0)) + vec2(10.0));
    vec2 du = f * 30.0 * f * (f * (f - vec2(2.0)) + vec2(1.0));
    float k1 = b - a;
    float k2 = c - a;
    float k3 = a - b - c + d;
    return vec3(a + k1 * u.x + k2 * u.y + k3 * u.x * u.y, du * vec2(k1 + k3 * u.y, k2 + k3 * u.x));
}

float ae3d_shaders_lit_cascade_lit(int c, vec3 surface, vec3 to_light, float slope) {
    float texel_metres = cascades.texel_world[c];
    float radius = max(water.shadow_softness, 1.0);
    vec3 off = surface * texel_metres * (1.0 + slope) + to_light * texel_metres * radius;
    vec4 light_space = (cascades.matrices[c] * vec4(world_pos + off, 1.0));
    vec3 projected = light_space.xyz / light_space.w;
    vec2 pxy = projected.xy * 0.5 + vec2(0.5);
    float pz = projected.z;
    if (pz > 1.0) {
        return 1.0;
    }
    if (pxy.x < 0.0 || pxy.x > 1.0 || pxy.y < 0.0 || pxy.y > 1.0) {
        return 1.0;
    }
    vec2 texel = vec2(1.0) / vec2(textureSize(shadow_map, 0));
    vec2 tile = vec2(float((c % 2)), float((c / 2))) * 0.5;
    vec2 centre = tile + pxy * 0.5;
    vec2 lo = tile + texel * (radius + 0.5);
    vec2 hi = tile + vec2(0.5) - texel * (radius + 0.5);
    float lit = 0.0;
    for (int sx = -1; sx <= 1; sx += 1) {
        for (int sy = -1; sy <= 1; sy += 1) {
            vec2 at = clamp(centre + vec2(float(sx), float(sy)) * texel * radius, lo, hi);
            float closest = texture(shadow_map, at).x;
            lit = lit + (pz > closest ? 0.0 : 1.0);
        }
    }
    return lit / 9.0;
}

float ae3d_shaders_lit_shadow_factor(vec3 normal) {
    vec3 surface = normalize(normal);
    vec3 to_light = normalize(-world.shadow_direction);
    float facing = max(dot(surface, to_light), 0.0);
    float slope = min(sqrt(1.0 - facing * facing) / max(facing, 0.02), 32.0);
    float depth = dot(eye.depth_plane.xyz, world_pos) + eye.depth_plane.w;
    int c = -1;
    for (int i = 0; i < 4; i += 1) {
        if (i < cascades.count && depth <= cascades.splits[i]) {
            c = i;
            break;
        }
    }
    if (c < 0) {
        return 1.0;
    }
    float lit = ae3d_shaders_lit_cascade_lit(c, surface, to_light, slope);
    if (c + 1 < cascades.count) {
        float start = c == 0 ? 0.0 : cascades.splits[(c - 1)];
        float band = (cascades.splits[c] - start) * 0.1;
        float into = (cascades.splits[c] - depth) / max(band, 0.0001);
        if (into < 1.0) {
            lit = mix(ae3d_shaders_lit_cascade_lit(c + 1, surface, to_light, slope), lit, into);
        }
    }
    return mix(water.shadow_intensity, 1.0, lit);
}

float ae3d_shaders_lit_lamp_distance(float depth, float near, float far) {
    return near * far / (far - depth * (far - near));
}

float ae3d_shaders_lit_lamp_shadow(int slot, vec3 surface) {
    int base = grid.lamp_base + slot * 26;
    vec4 head = cluster_lights[base];
    vec4 more = cluster_lights[(base + 1)];
    vec3 v = world_pos - head.xyz;
    float far = head.w;
    float strength = more.x;
    float near = more.y;
    vec3 a = abs(v);
    int face = 0;
    float along = 0.0;
    if (a.x >= a.y && a.x >= a.z) {
        face = v.x > 0.0 ? 0 : 1;
        along = a.x;
    } else if (a.y >= a.z) {
        face = v.y > 0.0 ? 2 : 3;
        along = a.y;
    } else {
        face = v.z > 0.0 ? 4 : 5;
        along = a.z;
    }
    if (strength <= 0.0 || along >= far || along <= near) {
        return 1.0;
    }
    vec3 to_lamp = -v / max(length(v), 0.0001);
    float facing = max(dot(surface, to_lamp), 0.0);
    float slope = min(sqrt(1.0 - facing * facing) / max(facing, 0.02), 32.0);
    float texel_world = 2.0 * along / (vec2(textureSize(lamp_shadow_map, 0)).x / 8.0);
    int m = base + 2 + face * 4;
    mat4 face_matrix = mat4(cluster_lights[m], cluster_lights[(m + 1)], cluster_lights[(m + 2)], cluster_lights[(m + 3)]);
    vec4 light_space = (face_matrix * vec4(world_pos + surface * texel_world * (1.0 + slope), 1.0));
    vec3 projected = light_space.xyz / light_space.w;
    vec2 pxy = clamp(projected.xy * 0.5 + vec2(0.5), vec2(0.0), vec2(1.0));
    float mine = ae3d_shaders_lit_lamp_distance(projected.z, near, far);
    int tile = slot * 6 + face;
    float share = 1.0 / 8.0;
    vec2 origin = vec2(float((tile % 8)), float((tile / 8))) * share;
    vec2 texel = vec2(1.0) / vec2(textureSize(lamp_shadow_map, 0));
    float radius = max(water.shadow_softness, 1.0);
    vec2 centre = origin + pxy * share;
    vec2 lo = origin + texel * (radius + 0.5);
    vec2 hi = origin + vec2(share) - texel * (radius + 0.5);
    float bias = texel_world * 1.5;
    float lit = 0.0;
    for (int sx = -1; sx <= 1; sx += 1) {
        for (int sy = -1; sy <= 1; sy += 1) {
            vec2 at = clamp(centre + vec2(float(sx), float(sy)) * texel * radius, lo, hi);
            float closest = ae3d_shaders_lit_lamp_distance(texture(lamp_shadow_map, at).x, near, far);
            lit = lit + (mine - bias > closest ? 0.0 : 1.0);
        }
    }
    return mix(1.0, mix(water.shadow_intensity, 1.0, lit / 9.0), strength);
}

float ae3d_shaders_lit_cloud_coverage_from(vec2 weather) {
    float threshold = 1.0 - world.cloud_cover * (0.45 + 1.1 * weather.y);
    return smoothstep(threshold, threshold + 0.5, weather.x) * 0.9;
}

float ae3d_shaders_lit_cloud_hash(vec3 p) {
    uint vx = uint(int(floor(p.x)));
    uint vy = uint(int(floor(p.y)));
    uint vz = uint(int(floor(p.z)));
    vx = vx * 0x5F356495;
    vy = vy * uint(-482951495);
    vz = vz * uint(-1496170881);
    uint n5 = (vx ^ vy ^ vz) * 0x5F356495;
    n5 = n5 ^ n5 >> 16u;
    n5 = n5 * 0x7FEB352D;
    n5 = n5 ^ n5 >> 15u;
    n5 = n5 * uint(-2073254261);
    n5 = n5 ^ n5 >> 16u;
    return float(n5) * (1.0 / 4294967296.0);
}

float ae3d_shaders_lit_cloud_noise2(vec2 x, float period, float seed) {
    vec2 i = floor(x);
    vec2 f0 = fract(x);
    vec2 f = f0 * f0 * (vec2(3.0) - f0 * 2.0);
    vec2 i0 = mod(i, period);
    vec2 i1 = mod(i + vec2(1.0), period);
    float a = ae3d_shaders_lit_cloud_hash(vec3(i0.x, i0.y, seed));
    float b = ae3d_shaders_lit_cloud_hash(vec3(i1.x, i0.y, seed));
    float c = ae3d_shaders_lit_cloud_hash(vec3(i0.x, i1.y, seed));
    float d = ae3d_shaders_lit_cloud_hash(vec3(i1.x, i1.y, seed));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

vec2 ae3d_shaders_lit_cloud_weather_at(vec2 uv) {
    float shape = 0.0;
    float amp = 0.5;
    float freq = 6.0;
    for (int o = 0; o < 5; o += 1) {
        shape = shape + amp * ae3d_shaders_lit_cloud_noise2(uv * freq, freq, float((41 + o * 17)));
        amp = amp * 0.5;
        freq = freq * 2.0;
    }
    float shaped = clamp((shape - 0.3) / 0.4, 0.0, 1.0);
    float bank = ae3d_shaders_lit_cloud_noise2(uv * 3.0, 3.0, 8.0);
    return vec2(shaped, bank);
}

vec2 ae3d_shaders_lit_cloud_weather_uv(vec2 at, vec2 drift) {
    return (at - drift) / 24000.0;
}

float ae3d_shaders_lit_cloud_coverage(vec2 at, vec2 drift) {
    return ae3d_shaders_lit_cloud_coverage_from(ae3d_shaders_lit_cloud_weather_at(ae3d_shaders_lit_cloud_weather_uv(at, drift)));
}

float ae3d_shaders_lit_cloud_shadow(vec3 world_pos, vec2 drift) {
    if (world.cloud_cover <= 0.0 || world.cloud_sun.y <= 0.05) {
        return 1.0;
    }
    vec3 sun = normalize(world.cloud_sun);
    float up = (1400.0 + (2600.0 - 1400.0) * 0.35 - world_pos.y) / max(sun.y, 0.05);
    vec2 at = world_pos.xz + sun.xz * up;
    return 1.0 - 0.65 * ae3d_shaders_lit_cloud_coverage(at, drift);
}

float ae3d_shaders_skydome_aces_inverse(float y_in) {
    float y = clamp(y_in, 0.0, 0.9999);
    float a = 2.51 - 2.43 * y;
    float b = 0.03 - 0.59 * y;
    return (-b + sqrt(b * b + 4.0 * a * 0.14 * y)) / (2.0 * a);
}

float ae3d_shaders_skydome_srgb_decode(float c) {
    return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4);
}

vec3 ae3d_shaders_skydome_display_radiance(vec3 shown) {
    vec3 c = clamp(shown, vec3(0.0), vec3(1.0));
    return vec3(ae3d_shaders_skydome_aces_inverse(ae3d_shaders_skydome_srgb_decode(c.x)), ae3d_shaders_skydome_aces_inverse(ae3d_shaders_skydome_srgb_decode(c.y)), ae3d_shaders_skydome_aces_inverse(ae3d_shaders_skydome_srgb_decode(c.z)));
}

vec3 ae3d_shaders_skydome_covered_sky(float up, float clear) {
    return ae3d_shaders_skydome_display_radiance(climate.overcast_colour * (0.35 + 0.65 * clear)) * (0.5 + clamp(up, 0.0, 1.0));
}

vec3 ae3d_shaders_sea_overcast_sky(vec3 shown, float up, float clear) {
    vec3 radiance = ae3d_shaders_skydome_display_radiance(shown);
    if (climate.overcast > 0.0) {
        radiance = mix(radiance, ae3d_shaders_skydome_covered_sky(up, clear), clamp(climate.overcast, 0.0, 1.0));
    }
    return radiance;
}

vec2 ae3d_shaders_sea_sea_oct_uv(vec3 d_in, float size) {
    vec3 d = d_in / (abs(d_in.x) + abs(d_in.y) + abs(d_in.z));
    vec2 p = d.xz;
    if (d.y < 0.0) {
        p = (vec2(1.0) - abs(p.yx)) * vec2(p.x >= 0.0 ? 1.0 : -1.0, p.y >= 0.0 ? 1.0 : -1.0);
    }
    return ((p * 0.5 + vec2(0.5)) * (size - 2.0) + vec2(1.0)) / size;
}

int ae3d_shaders_lit_cluster_of(vec3 p) {
    vec4 clip = (grid.view_projection * vec4(p, 1.0));
    float w = clip.w != 0.0 ? clip.w : 1.0;
    vec2 ndc = clip.xy / w;
    float depth = dot(eye.depth_plane.xyz, p) + eye.depth_plane.w;
    vec3 dims = grid.dims.xyz + vec3(0.5);
    int dx = int(dims.x);
    int dy = int(dims.y);
    int dz = int(dims.z);
    int x = clamp(int(floor((ndc.x * 0.5 + 0.5) * float(dx))), 0, dx - 1);
    int y = clamp(int(floor((ndc.y * 0.5 + 0.5) * float(dy))), 0, dy - 1);
    int z = 0;
    if (depth > grid.depth.x) {
        z = clamp(int(floor(log(depth) * grid.depth.z + grid.depth.w)), 0, dz - 1);
    }
    return (z * dy + y) * dx + x;
}

ClusterLamp ae3d_shaders_lit_clustered_light(int i) {
    vec4 a = cluster_lights[(i * 5)];
    vec4 b = cluster_lights[(i * 5 + 1)];
    vec4 c = cluster_lights[(i * 5 + 2)];
    vec4 d = cluster_lights[(i * 5 + 3)];
    vec4 e = cluster_lights[(i * 5 + 4)];
    return ClusterLamp(WorldLight(a.xyz, b.rgb, b.w, d.w, int((c.w + 0.5)), c.xyz, d.x, d.y, d.z, e.x, e.y), a.w, int(floor(e.z + 0.5)), e.w);
}

vec3 ae3d_shaders_lit_kelvin_to_rgb(float kelvin_in) {
    float kelvin = clamp(kelvin_in, 1000.0, 12000.0);
    if (kelvin < 3000.0) {
        return mix(vec3(1.0, 0.4, 0.0), vec3(1.0, 0.7, 0.3), (kelvin - 1000.0) / 2000.0);
    } else if (kelvin < 6500.0) {
        return mix(vec3(1.0, 0.7, 0.3), vec3(1.0, 1.0, 1.0), (kelvin - 3000.0) / 3500.0);
    } else {
        return mix(vec3(1.0, 1.0, 1.0), vec3(0.7, 0.8, 1.0), (kelvin - 6500.0) / 5500.0);
    }
}

float ae3d_shaders_sea_sea_fbm(vec2 st_in) {
    vec2 st = st_in;
    float value = 0.0;
    float amplitude = 0.5;
    mat2 rotation = mat2(cos(0.5), sin(0.5), -sin(0.5), cos(0.5));
    for (int i = 0; i < 6; i += 1) {
        value = value + amplitude * ae3d_shaders_sea_sea_noise(st);
        st = (rotation * st) * 2.31;
        amplitude = amplitude * 0.53;
    }
    return value;
}

float ae3d_shaders_sea_sea_ridged(vec2 st) {
    float n = ae3d_shaders_sea_sea_fbm(st);
    return 1.0 - abs(n * 2.0 - 1.0);
}

bool ae3d_shaders_depth_camera_sky(float d) {
    if ((0.0) == 0.0) {
        return d <= 0.0;
    }
    return d >= 0.99999;
}

vec4 ae3d_shaders_depth_camera_unproject(vec2 uv, float depth) {
    return (eye.inv_view_projection * vec4(vec3(uv.x * 2.0 - 1.0, uv.y * 2.0 - 1.0, depth), 1.0));
}

vec3 ae3d_shaders_skydome_dusk_sky(vec3 dir, vec3 sun, vec3 sun_colour) {
    float elevation = sun.y;
    float day = smoothstep(-0.14, 0.06, elevation);
    float low = 1.0 - smoothstep(-0.05, 0.35, elevation);
    vec3 zenith_day = vec3(0.20, 0.42, 0.85);
    vec3 zenith_dusk = vec3(0.16, 0.20, 0.45);
    vec3 zenith_night = vec3(0.02, 0.03, 0.08);
    vec3 horizon_day = vec3(0.72, 0.82, 0.93);
    vec3 horizon_dusk = vec3(1.0, 0.52, 0.22);
    vec3 horizon_night = vec3(0.06, 0.07, 0.13);
    float toward = 0.5 + 0.5 * dot(normalize(vec2(dir.x, dir.z) + vec2(0.00001)), normalize(vec2(sun.x, sun.z) + vec2(0.00001)));
    vec3 horizon = mix(horizon_day, horizon_dusk, low * (0.25 + 0.75 * toward * toward));
    horizon = mix(horizon_night, horizon, day);
    vec3 zenith = mix(zenith_night, mix(zenith_day, zenith_dusk, low), day);
    float up = clamp(dir.y, 0.0, 1.0);
    vec3 sky_colour = mix(horizon, zenith, pow(up, 0.55));
    if (dir.y < 0.0) {
        sky_colour = mix(horizon, horizon * 0.6, clamp(-dir.y * 4.0, 0.0, 1.0));
    }
    float cos_angle = dot(dir, sun);
    float glow = pow(max(cos_angle, 0.0), 4.0) * 0.16 + pow(max(cos_angle, 0.0), 40.0) * 0.5;
    sky_colour = sky_colour + sun_colour * glow * (0.3 + 0.7 * day) * (1.0 + low * 1.6);
    return sky_colour;
}

float ae3d_shaders_skydome_shown_channel(float x) {
    float t = clamp(x * (2.51 * x + 0.03) / (x * (2.43 * x + 0.59) + 0.14), 0.0, 1.0);
    return t <= 0.0031308 ? t * 12.92 : 1.055 * pow(t, 1.0 / 2.4) - 0.055;
}

vec3 ae3d_shaders_skydome_shown_of(vec3 c) {
    return vec3(ae3d_shaders_skydome_shown_channel(c.x), ae3d_shaders_skydome_shown_channel(c.y), ae3d_shaders_skydome_shown_channel(c.z));
}

float ae3d_shaders_skydome_perez(float cos_theta, float gamma, float a, float b, float c, float d, float e) {
    return (1.0 + a * exp(b / max(cos_theta, 0.01))) * (1.0 + c * exp(d * gamma) + e * cos(gamma) * cos(gamma));
}

float ae3d_shaders_skydome_daylight_locus(float x) {
    return -3.0 * x * x + 2.870 * x - 0.275;
}

vec3 ae3d_shaders_skydome_daylight(vec3 dir_in, vec3 sun, float turbidity) {
    vec3 dir = dir_in;
    float tt = turbidity;
    float theta_s = acos(clamp(sun.y, 0.0, 1.0));
    float below = 1.0;
    if (dir.y < 0.0) {
        below = mix(1.0, 0.6, clamp(-dir.y * 4.0, 0.0, 1.0));
        dir = normalize(vec3(dir.x, 0.0, dir.z));
    }
    float cos_theta = dir.y;
    float gamma = acos(clamp(dot(dir, sun), -1.0, 1.0));
    float chi = (4.0 / 9.0 - tt / 120.0) * (3.14159265 - 2.0 * theta_s);
    float yz_lum = ((4.0453 * tt - 4.9710) * tan(chi) - 0.2155 * tt + 2.4192) * 1000.0;
    float t1 = theta_s;
    float t2 = theta_s * theta_s;
    float t3 = t2 * theta_s;
    float xz_c = tt * tt * (0.00166 * t3 - 0.00375 * t2 + 0.00209 * t1) + tt * (-0.02903 * t3 + 0.06377 * t2 - 0.03202 * t1 + 0.00394) + (0.11693 * t3 - 0.21196 * t2 + 0.06052 * t1 + 0.25886);
    float yz_c = tt * tt * (0.00275 * t3 - 0.00610 * t2 + 0.00317 * t1) + tt * (-0.04214 * t3 + 0.08970 * t2 - 0.04153 * t1 + 0.00516) + (0.15346 * t3 - 0.26756 * t2 + 0.06670 * t1 + 0.26688);
    float lum = yz_lum * ae3d_shaders_skydome_perez(cos_theta, gamma, 0.1787 * tt - 1.4630, -0.3554 * tt + 0.4275, -0.0227 * tt + 5.3251, 0.1206 * tt - 2.5771, -0.0670 * tt + 0.3703) / ae3d_shaders_skydome_perez(1.0, theta_s, 0.1787 * tt - 1.4630, -0.3554 * tt + 0.4275, -0.0227 * tt + 5.3251, 0.1206 * tt - 2.5771, -0.0670 * tt + 0.3703);
    float cx = xz_c * ae3d_shaders_skydome_perez(cos_theta, gamma, -0.0193 * tt - 0.2592, -0.0665 * tt + 0.0008, -0.0004 * tt + 0.2125, -0.0641 * tt - 0.8989, -0.0033 * tt + 0.0452) / ae3d_shaders_skydome_perez(1.0, theta_s, -0.0193 * tt - 0.2592, -0.0665 * tt + 0.0008, -0.0004 * tt + 0.2125, -0.0641 * tt - 0.8989, -0.0033 * tt + 0.0452);
    float cy = yz_c * ae3d_shaders_skydome_perez(cos_theta, gamma, -0.0167 * tt - 0.2608, -0.0950 * tt + 0.0092, -0.0079 * tt + 0.2102, -0.0441 * tt - 1.6537, -0.0109 * tt + 0.0529) / ae3d_shaders_skydome_perez(1.0, theta_s, -0.0167 * tt - 0.2608, -0.0950 * tt + 0.0092, -0.0079 * tt + 0.2102, -0.0441 * tt - 1.6537, -0.0109 * tt + 0.0529);
    cy = clamp(cy, ae3d_shaders_skydome_daylight_locus(cx), ae3d_shaders_skydome_daylight_locus(cx) + 0.005);
    vec3 xyz_c = vec3(cx / cy * lum, lum, (1.0 - cx - cy) / cy * lum);
    vec3 lin = vec3(3.2406 * xyz_c.x - 1.5372 * xyz_c.y - 0.4986 * xyz_c.z, -0.9689 * xyz_c.x + 1.8758 * xyz_c.y + 0.0415 * xyz_c.z, 0.0557 * xyz_c.x - 0.2040 * xyz_c.y + 1.0570 * xyz_c.z);
    return max(lin, vec3(0.0)) * (2.0e-5 * below);
}

vec3 ae3d_shaders_skydome_procedural_sky(vec3 dir, vec3 sun, vec3 sun_colour, float turbidity) {
    vec3 dusk = ae3d_shaders_skydome_dusk_sky(dir, sun, sun_colour);
    float day_share = smoothstep(0.0, 0.25, sun.y);
    vec3 sky_colour = dusk;
    if (day_share > 0.0) {
        sky_colour = mix(dusk, ae3d_shaders_skydome_shown_of(ae3d_shaders_skydome_daylight(dir, sun, turbidity)), day_share);
    }
    return sky_colour;
}

float ae3d_shaders_skydome_clear_brightness(int kind, vec3 sky_sun, vec3 cloud_sun_colour, float turbidity) {
    vec3 seen = water.sky_colour;
    if (kind == 1) {
        vec3 hour_sun = normalize(sky_sun);
        vec2 aside = normalize(vec2(0.0 - hour_sun.z, hour_sun.x) + vec2(0.00001)) * 0.8660254;
        seen = ae3d_shaders_skydome_procedural_sky(vec3(aside.x, 0.5, aside.y), hour_sun, cloud_sun_colour, turbidity);
    }
    if (kind == 0) {
        seen = (textureLod(sky_image, vec2(0.125, 0.6666667), 6.0).rgb + textureLod(sky_image, vec2(0.375, 0.6666667), 6.0).rgb + textureLod(sky_image, vec2(0.625, 0.6666667), 6.0).rgb + textureLod(sky_image, vec2(0.875, 0.6666667), 6.0).rgb) * 0.25;
    }
    return dot(seen, vec3(0.299, 0.587, 0.114));
}

vec3 ae3d_shaders_sea_reflected_sky(vec3 ray_in) {
    vec3 ray = vec3(ray_in.x, abs(ray_in.y), ray_in.z);
    if (water.sky_capture == 1) {
        return textureLod(sky_light_map, ae3d_shaders_sea_sea_oct_uv(normalize(ray), 256.0), 0.5).rgb;
    }
    if (water.sky_texture == 1) {
        float theta = atan(ray.z, ray.x);
        float phi = asin(clamp(ray.y, -1.0, 1.0));
        vec3 shown = textureLod(sky_image, vec2((theta + 3.14159265) / 6.28318531, (phi + 1.57079633) / 3.14159265), 0.0).rgb;
        float whole = ae3d_shaders_skydome_clear_brightness(0, vec3(0.0, 1.0, 0.0), vec3(0.0), 2.0);
        return ae3d_shaders_sea_overcast_sky(shown, ray.y, whole);
    }
    float clear = dot(water.sky_colour, vec3(0.299, 0.587, 0.114));
    vec3 zenith = ae3d_shaders_sea_overcast_sky(water.sky_colour, ray.y, clear);
    vec3 rim = ae3d_shaders_sea_overcast_sky(water.horizon_colour, ray.y, clear);
    return mix(rim, zenith, smoothstep(0.0, 0.35, ray.y));
}

float ae3d_shaders_sea_sea_perlin(vec2 p, int octaves) {
    float value = 0.0;
    float amplitude = 0.5;
    float frequency = 1.0;
    for (int i = 0; i < octaves; i += 1) {
        value = value + amplitude * ae3d_shaders_sea_sea_noise(p * frequency);
        amplitude = amplitude * 0.5;
        frequency = frequency * 2.0;
    }
    return value;
}

float ae3d_shaders_sea_sea_caustics() {
    if (water.caustics == 0) {
        return 0.0;
    }
    vec2 coord = world_pos.xz * water.caustics_scale;
    vec2 warp1 = vec2(ae3d_shaders_sea_sea_perlin(coord * 0.5 + vec2(water.time * 0.02), 2), ae3d_shaders_sea_sea_perlin(coord * 0.5 + vec2(water.time * 0.025) + vec2(5.2, 1.3), 2));
    float caustic1 = ae3d_shaders_sea_sea_perlin(coord + warp1 * 0.3 + vec2(water.time * 0.015), 3);
    vec2 warp2 = vec2(ae3d_shaders_sea_sea_perlin(coord * 0.8 - vec2(water.time * 0.018), 2), ae3d_shaders_sea_sea_perlin(coord * 0.8 - vec2(water.time * 0.022) + vec2(3.7, 2.1), 2));
    float caustic2 = ae3d_shaders_sea_sea_perlin(coord * 1.3 + warp2 * 0.25 - vec2(water.time * 0.012), 3);
    float caustic3 = ae3d_shaders_sea_sea_perlin(coord * 2.0 + vec2(water.time * 0.03), 2);
    float combined = caustic1 * 0.5 + caustic2 * 0.3 + caustic3 * 0.2;
    combined = pow(abs(combined), 2.5) * 1.3;
    combined = smoothstep(0.2, 0.8, combined);
    float attenuation = 1.0 / (1.0 + length(world_pos.xz - eye.position.xz) * 0.00005);
    return combined * water.caustics_intensity * attenuation;
}

layout(constant_id = 0) const bool ae_part = false;
bool ae3d_shaders_lit_guides_wanted() {
    return ae_part;
}

float ae3d_shaders_lit_fog_height_share() {
    float falloff = climate.fog_height.y;
    float h0 = max(eye.position.y - climate.fog_height.x, 0.0);
    float h1 = max(world_pos.y - climate.fog_height.x, 0.0);
    float d0 = exp(0.0 - falloff * h0);
    float rise = (h1 - h0) * falloff;
    float mean = d0;
    if (abs(rise) > 0.0001) {
        mean = (d0 - exp(0.0 - falloff * h1)) / rise;
    }
    return climate.fog_height.z + (1.0 - climate.fog_height.z) * mean;
}

vec2 ae3d_shaders_lit_oct_encode(vec3 d_in) {
    vec3 d = d_in / (abs(d_in.x) + abs(d_in.y) + abs(d_in.z));
    vec2 p = d.xz;
    if (d.y < 0.0) {
        p = (vec2(1.0) - abs(p.yx)) * vec2(p.x >= 0.0 ? 1.0 : -1.0, p.y >= 0.0 ? 1.0 : -1.0);
    }
    return p;
}

vec2 ae3d_shaders_lit_oct_uv(vec3 d, float size) {
    return ((ae3d_shaders_lit_oct_encode(d) * 0.5 + vec2(0.5)) * (size - 2.0) + vec2(1.0)) / size;
}

vec3 ae3d_shaders_lit_sky_reflection(vec3 r, float rough) {
    float level = clamp(rough, 0.0, 1.0) * (6.0 - 1.0);
    return textureLod(sky_light_map, ae3d_shaders_lit_oct_uv(r, 256.0), level).rgb;
}

vec3 ae3d_shaders_lit_fog_light(vec3 toward) {
    if (climate.fog_height.w <= 0.0) {
        return climate.fog_radiance;
    }
    vec3 ahead = normalize(toward);
    float height = max(ahead.y, 0.02);
    float wide = 0.2 * min((height - 0.02) / 0.14, 1.0);
    return mix(climate.fog_radiance, ae3d_shaders_lit_sky_reflection(normalize(vec3(ahead.x, height, ahead.z)), wide), climate.fog_height.w);
}

vec4 ae3d_shaders_skydome_of_most(vec2 v, float cover) {
    return vec4(vec3(v.x, v.y, 0.0), cover > 0.5 ? 1.0 : 0.0);
}

vec2 ae3d_shaders_skydome_velocity(vec4 now, vec4 prev, vec2 nudge) {
    if (now.w <= 0.0 || prev.w <= 0.0) {
        return vec2(0.0);
    }
    vec2 uv_now = now.xy / now.w * 0.5 + vec2(0.5) - nudge;
    vec2 uv_prev = prev.xy / prev.w * 0.5 + vec2(0.5);
    return uv_now - uv_prev;
}
layout(location = 0) out vec4 out_colour;
layout(location = 1) out vec4 out_velocity;
layout(location = 2) out vec4 out_diffuse_of;
layout(location = 3) out vec4 out_mirror_of;
layout(location = 4) out vec4 out_facing;
layout(location = 5) out float out_reach;

void main() {
    vec3 light_dir = vec3(0.0);
    if (key.direction.x != 0.0 || key.direction.y != 0.0 || key.direction.z != 0.0) {
        light_dir = normalize(key.direction);
    } else {
        light_dir = normalize(key.position - world_pos);
    }
    vec3 view_dir = normalize(eye.position - world_pos);
    float distance_from_camera = length(eye.position - world_pos);
    float far = smoothstep(0.0, eye.far * 0.35, distance_from_camera);
    vec2 p = world_pos.xz;
    float t = water.time;
    float dhx = 0.0;
    float dhz = 0.0;
    float sx = 0.0;
    float sz = 0.0;
    float slope_max = 0.0;
    float speed_mul = max(water.speed, 0.001);
    float field_height = 0.0;
    for (int i = 0; i < 4; i += 1) {
        vec2 td = normalize(water.directions[i].xz);
        float tk = water.frequencies[i];
        float ta = water.amplitudes[i] * water.height * 1.5;
        float t_lambda = 6.28318531 / max(tk, 0.000001);
        float t_fade = 1.0 - smoothstep(t_lambda * 40.0, t_lambda * 160.0, distance_from_camera);
        float t_phase = dot(td, p) * tk + t * water.speeds[i] * speed_mul + water.phases[i] + ae3d_shaders_sea_sea_noise(p * tk * 0.2 + vec2(float(i) * 4.1, 0.0)) * 1.2;
        float tc = cos(t_phase) * ta * tk * t_fade;
        field_height = field_height + ta * sin(t_phase) * t_fade;
        sx = sx + td.x * tc;
        sz = sz + td.y * tc;
        slope_max = slope_max + ta * tk * t_fade;
    }
    dhx = sx;
    dhz = sz;
    vec2 wind = normalize(water.directions[0].xz);
    float k0 = water.frequencies[3];
    float sets = 0.55 + 0.9 * ae3d_shaders_sea_sea_noise(p * k0 * 0.03 + vec2(t * 0.004, 0.0));
    vec2 warp = vec2(ae3d_shaders_sea_sea_noise(p * k0 * 0.12 + vec2(3.1, 7.7)), ae3d_shaders_sea_sea_noise(p * k0 * 0.12 + vec2(9.2, 1.3))) * 2.0 - vec2(1.0);
    for (int j = 1; j <= 4; j += 1) {
        float wk = k0 * pow(1.65, float(j));
        float turn = sin(float(j) * 2.3 + float((j * j)) * 0.61) * 0.5;
        vec2 wd = vec2(wind.x * cos(turn) - wind.y * sin(turn), wind.x * sin(turn) + wind.y * cos(turn));
        float wa = 0.028 / wk;
        float w_lambda = 6.28318531 / wk;
        float w_fade = (1.0 - smoothstep(w_lambda * 40.0, w_lambda * 160.0, distance_from_camera)) * sets;
        if (w_fade <= 0.0) {
            continue;
        }
        float w_bend = (warp.x * wd.y - warp.y * wd.x) * 2.4;
        float w_phase = dot(wd, p) * wk + t * sqrt(9.81 * wk) * speed_mul + float(j) * 1.7 + w_bend;
        float wc = cos(w_phase) * wa * wk * w_fade;
        field_height = field_height + wa * sin(w_phase) * w_fade;
        dhx = dhx + wd.x * wc;
        dhz = dhz + wd.y * wc;
        slope_max = slope_max + wa * wk * w_fade;
    }
    float kc = k0 * pow(1.65, 5.0);
    for (int m = 0; m < 3; m += 1) {
        float ck = kc * pow(2.1, float(m));
        float c_lambda = 6.28318531 / ck;
        float c_fade = (1.0 - smoothstep(c_lambda * 40.0, c_lambda * 160.0, distance_from_camera)) * sets;
        if (c_fade <= 0.0) {
            continue;
        }
        float ca = 0.16 / ck;
        vec2 st = p * (ck / 6.28318531) - wind * (t * sqrt(9.81 * ck) * speed_mul / 6.28318531) + vec2(float(m) * 17.3, float(m) * 5.9);
        vec3 cn = ae3d_shaders_sea_sea_noised(st);
        field_height = field_height + ca * (cn.x - 0.5) * c_fade;
        float c_slope = ca * ck / 6.28318531 * c_fade;
        dhx = dhx + cn.y * c_slope;
        dhz = dhz + cn.z * c_slope;
        slope_max = slope_max + c_slope * 1.5;
    }
    vec3 norm = normalize(vec3(-dhx, 1.0, -dhz));
    vec3 swell = normalize(vec3(-sx, 1.0, -sz));
    float steep = clamp(length(vec2(dhx, dhz)) / max(slope_max * 0.5, 0.0001), 0.0, 1.0);
    if (water.normal_mapping != 0) {
        norm = normalize(mix(vec3(0.0, 1.0, 0.0), norm, water.normal_intensity));
        swell = normalize(mix(vec3(0.0, 1.0, 0.0), swell, water.normal_intensity));
    }
    if (water.ripples == 1) {
        vec2 ruv = (p - vec2(water.ripple_area.x, water.ripple_area.y)) * water.ripple_area.z;
        if (ruv.x > 0.0 && ruv.y > 0.0 && ruv.x < 1.0 && ruv.y < 1.0) {
            vec2 slope = (texture(ripple_mask, ruv).xy * 2.0 - vec2(1.0)) * 0.6;
            vec3 tilt = vec3(-slope.x, 0.0, -slope.y);
            norm = normalize(norm + tilt);
            swell = normalize(swell + tilt);
        }
    }
    float ripple_freq = water.frequencies[3] * 9.0 / 6.28318531;
    float ripple_time = water.time * water.speeds[3] * max(water.speed, 0.001) * 0.35;
    float bend = water.distortion != 0 ? clamp(water.distortion_intensity, 0.0, 1.0) * 0.6 : 0.12;
    bend = bend * (1.0 - 0.7 * far);
    vec3 mirror_norm = normalize(mix(swell, norm, bend));
    vec3 half_dir = normalize(light_dir + view_dir);
    float n_dot_v = max(dot(norm, view_dir), 0.001);
    float n_dot_l = max(dot(norm, light_dir), 0.0);
    float n_dot_h = max(dot(norm, half_dir), 0.0);
    float v_dot_h = max(dot(view_dir, half_dir), 0.0);
    float fresnel = 0.02 + 0.98 * pow(1.0 - max(dot(mirror_norm, view_dir), 0.001), 5.0);
    float mirror = water.reflection != 0 ? clamp(water.reflection_intensity, 0.0, 1.0) : 0.0;
    float shaded = 1.0;
    if (cascades.on != 0) {
        shaded = ae3d_shaders_lit_shadow_factor(swell);
    }
    if (grid.key_lamp >= 0 && grid.lamp_base >= 0) {
        shaded = ae3d_shaders_lit_lamp_shadow(grid.key_lamp, swell);
    }
    shaded = shaded * ae3d_shaders_lit_cloud_shadow(world_pos, vec2(world.cloud_drift.z, world.cloud_drift.w));
    vec3 sun = key.colour * key.intensity * shaded;
    vec3 sky_lit = ae3d_shaders_sea_overcast_sky(water.sky_colour, 0.6666667, dot(water.sky_colour, vec3(0.299, 0.587, 0.114)));
    if (water.sky_capture == 1) {
        sky_lit = texture(sky_irradiance, ae3d_shaders_sea_sea_oct_uv(vec3(0.0, 1.0, 0.0), 16.0)).rgb / 3.14159265;
    }
    float near_rough = clamp(water.glitter, 0.07, 1.0);
    float roughness = eye.wide_lights != 0 ? 1.0 : mix(near_rough, max(near_rough, 0.22), far);
    float alpha_r = roughness * roughness;
    float alpha2 = alpha_r * alpha_r;
    float denom = n_dot_h * n_dot_h * (alpha2 - 1.0) + 1.0;
    float ggx_d = alpha2 / (3.14159265 * denom * denom);
    float ggx_k = (roughness + 1.0) * (roughness + 1.0) / 8.0;
    float ggx_g = n_dot_v / (n_dot_v * (1.0 - ggx_k) + ggx_k) * (n_dot_l / (n_dot_l * (1.0 - ggx_k) + ggx_k));
    float ggx_fs = 0.02 + 0.98 * pow(1.0 - v_dot_h, 5.0);
    vec3 glitter = sun * (ggx_d * ggx_g * ggx_fs) / (4.0 * n_dot_l * n_dot_v + 0.0001) * n_dot_l;
    vec3 lamp_body = vec3(0.0);
    if (grid.dims.w > 0.5) {
        int cell_at = ae3d_shaders_lit_cluster_of(world_pos);
        int first = int((cluster_words[(cell_at * 2)] + 0.5));
        int count = int((cluster_words[(cell_at * 2 + 1)] + 0.5));
        for (int k2 = 0; k2 < count; k2 += 1) {
            ClusterLamp cl = ae3d_shaders_lit_clustered_light(int((cluster_words[(first + k2)] + 0.5)));
            WorldLight lamp = cl.light;
            vec3 lgap = lamp.position - world_pos;
            float far2 = dot(lgap, lgap);
            if (far2 >= cl.reach * cl.reach) {
                continue;
            }
            float l_dist = sqrt(far2);
            vec3 l_dir = lgap / max(l_dist, 0.0001);
            float attenuation = 1.0 / (lamp.constant + lamp.linear * l_dist + lamp.quadratic * far2);
            if (lamp.kind == 2) {
                attenuation = attenuation * smoothstep(lamp.cos_outer, lamp.cos_inner, dot(-l_dir, normalize(lamp.direction)));
            }
            float fade_out = 1.0 - smoothstep(0.75 * cl.reach, cl.reach, l_dist);
            vec3 radiance = lamp.colour * ae3d_shaders_lit_kelvin_to_rgb(lamp.temperature) * (lamp.intensity * attenuation * fade_out);
            if (cl.slot >= 0 && grid.lamp_base >= 0 && dot(radiance, vec3(0.333)) > eye.least_light) {
                radiance = radiance * ae3d_shaders_lit_lamp_shadow(cl.slot, swell);
            }
            vec3 l_half = normalize(l_dir + view_dir);
            float l_ndl = max(dot(norm, l_dir), 0.0);
            float l_ndh = max(dot(norm, l_half), 0.0);
            float l_vdh = max(dot(view_dir, l_half), 0.0);
            float l_denom = l_ndh * l_ndh * (alpha2 - 1.0) + 1.0;
            float l_d = alpha2 / (3.14159265 * l_denom * l_denom);
            float l_g = n_dot_v / (n_dot_v * (1.0 - ggx_k) + ggx_k) * (l_ndl / (l_ndl * (1.0 - ggx_k) + ggx_k));
            float l_f = 0.02 + 0.98 * pow(1.0 - l_vdh, 5.0);
            glitter = glitter + radiance * (l_d * l_g * l_f) / (4.0 * l_ndl * n_dot_v + 0.0001) * l_ndl;
            lamp_body = lamp_body + radiance * (0.12 + 0.30 * l_ndl);
        }
    }
    vec3 base = water.colour;
    if (base.x == 0.0 && base.y == 0.0 && base.z == 0.0) {
        base = vec3(0.02, 0.08, 0.14);
    }
    vec3 body = base * (sky_lit * 0.7 + sun * (0.12 + 0.30 * n_dot_l) + lamp_body);
    float tallest = (water.amplitudes[0] + water.amplitudes[1] + water.amplitudes[2] + water.amplitudes[3]) * water.height;
    float crest = clamp(field_height / max(tallest, 0.001), 0.0, 1.0);
    float through = pow(clamp(dot(view_dir, -light_dir), 0.0, 1.0), 3.0) * (0.3 + 0.7 * crest) + crest * 0.25 * n_dot_l;
    vec3 scatter = (base * 2.5 + water.crest_colour) * sun * (0.30 * water.crest_strength) * through;
    float foam = 0.0;
    if (water.foam != 0 && water.foam_intensity > 0.0 && tallest > 0.0 && steep > 0.45) {
        float torn = ae3d_shaders_sea_sea_ridged(p * ripple_freq * 0.08 + vec2(water.time * 0.02));
        float breaking = smoothstep(0.45, 0.9, steep) * (0.4 + 0.6 * crest);
        foam = breaking * (0.35 + 0.65 * smoothstep(0.35, 0.8, torn));
        foam = foam * (0.55 + 0.45 * ae3d_shaders_sea_sea_noise(p * ripple_freq * 1.5 + vec2(ripple_time * 0.5)));
        foam = foam * (clamp(water.foam_intensity, 0.0, 2.0) * (1.0 - 0.7 * far));
        foam = clamp(foam, 0.0, 1.0);
    }
    float below = 1000.0;
    bool sky_behind = false;
    if (eye.depth_on == 1) {
        vec2 suv = gl_FragCoord.xy / eye.screen_size;
        float dd = texture(scene_depth, suv).x;
        sky_behind = ae3d_shaders_depth_camera_sky(dd);
        if (!sky_behind) {
            vec4 at = ae3d_shaders_depth_camera_unproject(suv, dd);
            vec3 ground = at.xyz / at.w;
            below = max(distance(eye.position, ground) - distance(eye.position, world_pos), 0.0);
        }
    }
    float clear = 1.0 - exp(-below / max(water.depth_fade, 0.01));
    float below_px = abs(dFdx(below)) + abs(dFdy(below));
    float opacity = water.opacity;
    if (opacity <= 0.01) {
        opacity = 0.85;
    }
    float body_cover = opacity * clear;
    float reflected = fresnel * mirror;
    float cover = body_cover + reflected - body_cover * reflected;
    vec3 sky_hit = ae3d_shaders_sea_reflected_sky(reflect(-view_dir, mirror_norm));
    vec3 lit = (body + scatter) * (body_cover * (1.0 - reflected)) + sky_hit * reflected + glitter * (1.0 - 0.6 * foam);
    vec3 foam_lit = vec3(0.85) * (sun * 0.5 * max(light_dir.y, 0.0) + sky_lit * 0.6);
    lit = mix(lit, foam_lit, foam);
    cover = mix(cover, 1.0, foam);
    float caustic = ae3d_shaders_sea_sea_caustics();
    lit = lit + sun * (caustic * 0.1 * cover);
    if (eye.depth_on == 1 && below < 999.0 && water.shore_foam > 0.0) {
        float wash = 1.0 - smoothstep(0.0, water.shore_foam, below);
        float lace = 0.5 + 0.5 * ae3d_shaders_sea_sea_noise(p * ripple_freq * 0.8 + vec2(ripple_time * 0.3));
        float band = water.shore_foam / max(below_px, 0.00001);
        float shore_foam = clamp(wash * wash * lace * 0.9, 0.0, 1.0) * clamp(band * 0.5, 0.0, 1.0);
        vec3 shore_lit = vec3(0.9) * (sun * 0.5 * max(light_dir.y, 0.0) + sky_lit * 0.6);
        lit = mix(lit, shore_lit, shore_foam);
        cover = mix(cover, 1.0, shore_foam);
        if (ae3d_shaders_lit_guides_wanted()) {
            foam = mix(foam, 1.0, shore_foam);
        }
    }
    float visibility = 1.0;
    if (climate.fog != 0) {
        float fog_reach = distance_from_camera;
        if (climate.fog_height.y > 0.0) {
            fog_reach = distance_from_camera * ae3d_shaders_lit_fog_height_share();
        }
        float haze = smoothstep(climate.fog_start, climate.fog_end, fog_reach) * climate.fog_intensity;
        if (sky_behind && eye_below <= 0.0 && water.sky_capture == 1) {
            visibility = 1.0 - clamp(haze, 0.0, 1.0);
        } else {
            vec3 air = ae3d_shaders_lit_fog_light(world_pos - eye.position);
            lit = mix(lit, air * cover, clamp(haze, 0.0, 1.0));
        }
    }
    float underwater_depth = max(0.0, eye_below);
    if (underwater_depth > 0.0) {
        vec3 sky_through = ae3d_shaders_sea_overcast_sky(water.sky_colour, 1.0, dot(water.sky_colour, vec3(0.299, 0.587, 0.114)));
        vec3 through_sky = mix(sky_through, water.colour * sky_through, 0.35);
        vec3 under = normalize(mix(vec3(0.0, 1.0, 0.0), norm, 0.35));
        float overhead = clamp(dot(under, -view_dir), 0.0, 1.0);
        float window = smoothstep(0.15, 0.75, overhead);
        vec3 underside = mix(water.colour * sky_through * 0.55, through_sky, window);
        float deep = clamp(underwater_depth * 0.0025, 0.0, 0.5);
        vec3 seen_under = mix(underside, water.colour * sky_through * 0.5, deep);
        vec3 refracted = normalize(reflect(-view_dir, under));
        float glint = pow(max(0.0, dot(refracted, light_dir)), 48.0);
        seen_under = seen_under + key.colour * glint * 0.8 * window;
        seen_under = seen_under + vec3(caustic * 0.35) * window;
        float underwater_fog = clamp(distance_from_camera * 0.0002, 0.0, 0.85);
        vec3 murk = water.colour * sky_through * 0.4;
        if (climate.fog != 0) {
            underwater_fog = smoothstep(climate.fog_start, climate.fog_end, distance_from_camera) * climate.fog_intensity;
            murk = climate.fog_radiance;
        }
        lit = mix(seen_under, murk, underwater_fog) * cover;
    }
    float alpha = clamp(cover, 0.001, 0.98);
    out_colour = vec4(lit / alpha, alpha * visibility);
    out_velocity = ae3d_shaders_skydome_of_most(ae3d_shaders_skydome_velocity(clip_now, clip_prev, eye.jitter), alpha * visibility);
    out_diffuse_of = vec4(mix(base * (body_cover * (1.0 - reflected)), vec3(0.85), foam) / alpha, alpha * visibility);
    out_mirror_of = vec4(vec3(reflected * (1.0 - foam) / alpha), alpha * visibility);
    out_facing = vec4(mirror_norm, 0.0);
    out_reach = 65504.0;
}
