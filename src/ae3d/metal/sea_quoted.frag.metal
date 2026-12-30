// sea: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;
static inline float2 ae_mod(float2 x, float y) { return x - y * floor(x / y); }

struct WorldLight {
    packed_float3 position;
    char ae_pad0[4];
    packed_float3 colour;
    float intensity;
    float temperature;
    int kind;
    char ae_pad1[8];
    packed_float3 direction;
    float constant_;
    float linear;
    float quadratic;
    float cos_outer;
    float cos_inner;
};
static_assert(sizeof(WorldLight) == 80, "WorldLight: std140");
static_assert(__builtin_offsetof(WorldLight, position) == 0, "WorldLight.position: std140");
static_assert(__builtin_offsetof(WorldLight, colour) == 16, "WorldLight.colour: std140");
static_assert(__builtin_offsetof(WorldLight, intensity) == 28, "WorldLight.intensity: std140");
static_assert(__builtin_offsetof(WorldLight, temperature) == 32, "WorldLight.temperature: std140");
static_assert(__builtin_offsetof(WorldLight, kind) == 36, "WorldLight.kind: std140");
static_assert(__builtin_offsetof(WorldLight, direction) == 48, "WorldLight.direction: std140");
static_assert(__builtin_offsetof(WorldLight, constant_) == 60, "WorldLight.constant_: std140");
static_assert(__builtin_offsetof(WorldLight, linear) == 64, "WorldLight.linear: std140");
static_assert(__builtin_offsetof(WorldLight, quadratic) == 68, "WorldLight.quadratic: std140");
static_assert(__builtin_offsetof(WorldLight, cos_outer) == 72, "WorldLight.cos_outer: std140");
static_assert(__builtin_offsetof(WorldLight, cos_inner) == 76, "WorldLight.cos_inner: std140");
static inline WorldLight ae_make_WorldLight(float3 position, float3 colour, float intensity, float temperature, int kind, float3 direction, float constant_, float linear, float quadratic, float cos_outer, float cos_inner) {
    WorldLight ae_r;
    ae_r.position = position;
    ae_r.colour = colour;
    ae_r.intensity = intensity;
    ae_r.temperature = temperature;
    ae_r.kind = kind;
    ae_r.direction = direction;
    ae_r.constant_ = constant_;
    ae_r.linear = linear;
    ae_r.quadratic = quadratic;
    ae_r.cos_outer = cos_outer;
    ae_r.cos_inner = cos_inner;
    return ae_r;
}

struct KeyLight {
    packed_float3 position;
    char ae_pad0[4];
    packed_float3 direction;
    char ae_pad1[4];
    packed_float3 colour;
    float intensity;
};
static_assert(sizeof(KeyLight) == 48, "KeyLight: std140");
static_assert(__builtin_offsetof(KeyLight, position) == 0, "KeyLight.position: std140");
static_assert(__builtin_offsetof(KeyLight, direction) == 16, "KeyLight.direction: std140");
static_assert(__builtin_offsetof(KeyLight, colour) == 32, "KeyLight.colour: std140");
static_assert(__builtin_offsetof(KeyLight, intensity) == 44, "KeyLight.intensity: std140");

struct Eye {
    float4x4 view_projection;
    float4x4 prev_view_projection;
    float4x4 inv_view_projection;
    packed_float3 position;
    float far;
    float2 jitter;
    float2 screen_size;
    int depth_on;
    char ae_pad0[12];
    float4 depth_plane;
    int history;
    int capture;
    float ray_reach;
    int ray_frame;
    int film;
    int wide_lights;
    float least_light;
    char ae_pad1[4];
};
static_assert(sizeof(Eye) == 288, "Eye: std140");
static_assert(__builtin_offsetof(Eye, view_projection) == 0, "Eye.view_projection: std140");
static_assert(__builtin_offsetof(Eye, prev_view_projection) == 64, "Eye.prev_view_projection: std140");
static_assert(__builtin_offsetof(Eye, inv_view_projection) == 128, "Eye.inv_view_projection: std140");
static_assert(__builtin_offsetof(Eye, position) == 192, "Eye.position: std140");
static_assert(__builtin_offsetof(Eye, far) == 204, "Eye.far: std140");
static_assert(__builtin_offsetof(Eye, jitter) == 208, "Eye.jitter: std140");
static_assert(__builtin_offsetof(Eye, screen_size) == 216, "Eye.screen_size: std140");
static_assert(__builtin_offsetof(Eye, depth_on) == 224, "Eye.depth_on: std140");
static_assert(__builtin_offsetof(Eye, depth_plane) == 240, "Eye.depth_plane: std140");
static_assert(__builtin_offsetof(Eye, history) == 256, "Eye.history: std140");
static_assert(__builtin_offsetof(Eye, capture) == 260, "Eye.capture: std140");
static_assert(__builtin_offsetof(Eye, ray_reach) == 264, "Eye.ray_reach: std140");
static_assert(__builtin_offsetof(Eye, ray_frame) == 268, "Eye.ray_frame: std140");
static_assert(__builtin_offsetof(Eye, film) == 272, "Eye.film: std140");
static_assert(__builtin_offsetof(Eye, wide_lights) == 276, "Eye.wide_lights: std140");
static_assert(__builtin_offsetof(Eye, least_light) == 280, "Eye.least_light: std140");

struct Water {
    float time;
    float speed;
    float height;
    char ae_pad0[4];
    float4 directions[4];
    float4 amplitudes[4];
    float4 frequencies[4];
    float4 speeds[4];
    float4 phases[4];
    packed_float3 colour;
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
    char ae_pad1[12];
    packed_float3 sky_colour;
    char ae_pad2[4];
    packed_float3 horizon_colour;
    int sky_texture;
    int sky_capture;
    int ripples;
    char ae_pad3[8];
    packed_float3 ripple_area;
    char ae_pad4[4];
    packed_float3 crest_colour;
    float crest_strength;
    float shadow_intensity;
    float shadow_softness;
    float glitter;
    char ae_pad5[4];
};
static_assert(sizeof(Water) == 512, "Water: std140");
static_assert(__builtin_offsetof(Water, time) == 0, "Water.time: std140");
static_assert(__builtin_offsetof(Water, speed) == 4, "Water.speed: std140");
static_assert(__builtin_offsetof(Water, height) == 8, "Water.height: std140");
static_assert(__builtin_offsetof(Water, directions) == 16, "Water.directions: std140");
static_assert(__builtin_offsetof(Water, amplitudes) == 80, "Water.amplitudes: std140");
static_assert(__builtin_offsetof(Water, frequencies) == 144, "Water.frequencies: std140");
static_assert(__builtin_offsetof(Water, speeds) == 208, "Water.speeds: std140");
static_assert(__builtin_offsetof(Water, phases) == 272, "Water.phases: std140");
static_assert(__builtin_offsetof(Water, colour) == 336, "Water.colour: std140");
static_assert(__builtin_offsetof(Water, opacity) == 348, "Water.opacity: std140");
static_assert(__builtin_offsetof(Water, foam) == 352, "Water.foam: std140");
static_assert(__builtin_offsetof(Water, foam_intensity) == 356, "Water.foam_intensity: std140");
static_assert(__builtin_offsetof(Water, caustics) == 360, "Water.caustics: std140");
static_assert(__builtin_offsetof(Water, caustics_intensity) == 364, "Water.caustics_intensity: std140");
static_assert(__builtin_offsetof(Water, caustics_scale) == 368, "Water.caustics_scale: std140");
static_assert(__builtin_offsetof(Water, reflection) == 372, "Water.reflection: std140");
static_assert(__builtin_offsetof(Water, reflection_intensity) == 376, "Water.reflection_intensity: std140");
static_assert(__builtin_offsetof(Water, distortion) == 380, "Water.distortion: std140");
static_assert(__builtin_offsetof(Water, distortion_intensity) == 384, "Water.distortion_intensity: std140");
static_assert(__builtin_offsetof(Water, normal_mapping) == 388, "Water.normal_mapping: std140");
static_assert(__builtin_offsetof(Water, normal_intensity) == 392, "Water.normal_intensity: std140");
static_assert(__builtin_offsetof(Water, depth_fade) == 396, "Water.depth_fade: std140");
static_assert(__builtin_offsetof(Water, shore_foam) == 400, "Water.shore_foam: std140");
static_assert(__builtin_offsetof(Water, sky_colour) == 416, "Water.sky_colour: std140");
static_assert(__builtin_offsetof(Water, horizon_colour) == 432, "Water.horizon_colour: std140");
static_assert(__builtin_offsetof(Water, sky_texture) == 444, "Water.sky_texture: std140");
static_assert(__builtin_offsetof(Water, sky_capture) == 448, "Water.sky_capture: std140");
static_assert(__builtin_offsetof(Water, ripples) == 452, "Water.ripples: std140");
static_assert(__builtin_offsetof(Water, ripple_area) == 464, "Water.ripple_area: std140");
static_assert(__builtin_offsetof(Water, crest_colour) == 480, "Water.crest_colour: std140");
static_assert(__builtin_offsetof(Water, crest_strength) == 492, "Water.crest_strength: std140");
static_assert(__builtin_offsetof(Water, shadow_intensity) == 496, "Water.shadow_intensity: std140");
static_assert(__builtin_offsetof(Water, shadow_softness) == 500, "Water.shadow_softness: std140");
static_assert(__builtin_offsetof(Water, glitter) == 504, "Water.glitter: std140");

struct ShadowCascades {
    int on;
    char ae_pad0[12];
    float4x4 matrices[4];
    float4 splits;
    float4 texel_world;
    int count;
    char ae_pad1[12];
};
static_assert(sizeof(ShadowCascades) == 320, "ShadowCascades: std140");
static_assert(__builtin_offsetof(ShadowCascades, on) == 0, "ShadowCascades.on: std140");
static_assert(__builtin_offsetof(ShadowCascades, matrices) == 16, "ShadowCascades.matrices: std140");
static_assert(__builtin_offsetof(ShadowCascades, splits) == 272, "ShadowCascades.splits: std140");
static_assert(__builtin_offsetof(ShadowCascades, texel_world) == 288, "ShadowCascades.texel_world: std140");
static_assert(__builtin_offsetof(ShadowCascades, count) == 304, "ShadowCascades.count: std140");

struct WorldState {
    WorldLight lights[16];
    int light_count;
    char ae_pad0[12];
    packed_float3 shadow_direction;
    float cloud_cover;
    packed_float3 cloud_sun;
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
    char ae_pad1[8];
    float4 wind;
    float4 wind_clock;
    float4 wind_drift;
    float4 cloud_shadow;
    float4 cloud_drift;
    float4 dry[12];
    int dry_count;
    float rain_rate;
    float rain_clock;
    char ae_pad2[4];
};
static_assert(sizeof(WorldState) == 1664, "WorldState: std140");
static_assert(__builtin_offsetof(WorldState, lights) == 0, "WorldState.lights: std140");
static_assert(__builtin_offsetof(WorldState, light_count) == 1280, "WorldState.light_count: std140");
static_assert(__builtin_offsetof(WorldState, shadow_direction) == 1296, "WorldState.shadow_direction: std140");
static_assert(__builtin_offsetof(WorldState, cloud_cover) == 1308, "WorldState.cloud_cover: std140");
static_assert(__builtin_offsetof(WorldState, cloud_sun) == 1312, "WorldState.cloud_sun: std140");
static_assert(__builtin_offsetof(WorldState, time) == 1324, "WorldState.time: std140");
static_assert(__builtin_offsetof(WorldState, wetness) == 1328, "WorldState.wetness: std140");
static_assert(__builtin_offsetof(WorldState, normal_strength) == 1332, "WorldState.normal_strength: std140");
static_assert(__builtin_offsetof(WorldState, occlusion_strength) == 1336, "WorldState.occlusion_strength: std140");
static_assert(__builtin_offsetof(WorldState, gi_off) == 1340, "WorldState.gi_off: std140");
static_assert(__builtin_offsetof(WorldState, rays) == 1344, "WorldState.rays: std140");
static_assert(__builtin_offsetof(WorldState, sun_angle) == 1348, "WorldState.sun_angle: std140");
static_assert(__builtin_offsetof(WorldState, ray_occlusion) == 1352, "WorldState.ray_occlusion: std140");
static_assert(__builtin_offsetof(WorldState, ray_occlusion_strength) == 1356, "WorldState.ray_occlusion_strength: std140");
static_assert(__builtin_offsetof(WorldState, ray_lamp_radius) == 1360, "WorldState.ray_lamp_radius: std140");
static_assert(__builtin_offsetof(WorldState, sun_rays) == 1364, "WorldState.sun_rays: std140");
static_assert(__builtin_offsetof(WorldState, wind) == 1376, "WorldState.wind: std140");
static_assert(__builtin_offsetof(WorldState, wind_clock) == 1392, "WorldState.wind_clock: std140");
static_assert(__builtin_offsetof(WorldState, wind_drift) == 1408, "WorldState.wind_drift: std140");
static_assert(__builtin_offsetof(WorldState, cloud_shadow) == 1424, "WorldState.cloud_shadow: std140");
static_assert(__builtin_offsetof(WorldState, cloud_drift) == 1440, "WorldState.cloud_drift: std140");
static_assert(__builtin_offsetof(WorldState, dry) == 1456, "WorldState.dry: std140");
static_assert(__builtin_offsetof(WorldState, dry_count) == 1648, "WorldState.dry_count: std140");
static_assert(__builtin_offsetof(WorldState, rain_rate) == 1652, "WorldState.rain_rate: std140");
static_assert(__builtin_offsetof(WorldState, rain_clock) == 1656, "WorldState.rain_clock: std140");

struct Grid {
    float4 dims;
    float4 depth;
    float4x4 view_projection;
    int lamp_base;
    int key_lamp;
    int decals;
    int decal_base;
    int decal_words;
    char ae_pad0[12];
};
static_assert(sizeof(Grid) == 128, "Grid: std140");
static_assert(__builtin_offsetof(Grid, dims) == 0, "Grid.dims: std140");
static_assert(__builtin_offsetof(Grid, depth) == 16, "Grid.depth: std140");
static_assert(__builtin_offsetof(Grid, view_projection) == 32, "Grid.view_projection: std140");
static_assert(__builtin_offsetof(Grid, lamp_base) == 96, "Grid.lamp_base: std140");
static_assert(__builtin_offsetof(Grid, key_lamp) == 100, "Grid.key_lamp: std140");
static_assert(__builtin_offsetof(Grid, decals) == 104, "Grid.decals: std140");
static_assert(__builtin_offsetof(Grid, decal_base) == 108, "Grid.decal_base: std140");
static_assert(__builtin_offsetof(Grid, decal_words) == 112, "Grid.decal_words: std140");

struct Weather {
    int fog;
    float fog_start;
    float fog_end;
    char ae_pad0[4];
    packed_float3 fog_radiance;
    float fog_intensity;
    float4 fog_height;
    float overcast;
    char ae_pad1[12];
    packed_float3 overcast_colour;
    char ae_pad2[4];
};
static_assert(sizeof(Weather) == 80, "Weather: std140");
static_assert(__builtin_offsetof(Weather, fog) == 0, "Weather.fog: std140");
static_assert(__builtin_offsetof(Weather, fog_start) == 4, "Weather.fog_start: std140");
static_assert(__builtin_offsetof(Weather, fog_end) == 8, "Weather.fog_end: std140");
static_assert(__builtin_offsetof(Weather, fog_radiance) == 16, "Weather.fog_radiance: std140");
static_assert(__builtin_offsetof(Weather, fog_intensity) == 28, "Weather.fog_intensity: std140");
static_assert(__builtin_offsetof(Weather, fog_height) == 32, "Weather.fog_height: std140");
static_assert(__builtin_offsetof(Weather, overcast) == 48, "Weather.overcast: std140");
static_assert(__builtin_offsetof(Weather, overcast_colour) == 64, "Weather.overcast_colour: std140");

struct ae_Params {
    KeyLight key;
    Water water;
    Weather climate;
};
static_assert(sizeof(ae_Params) == 640, "ae_Params: std140");
static_assert(__builtin_offsetof(ae_Params, key) == 0, "ae_Params.key: std140");
static_assert(__builtin_offsetof(ae_Params, water) == 48, "ae_Params.water: std140");
static_assert(__builtin_offsetof(ae_Params, climate) == 560, "ae_Params.climate: std140");

struct CameraBlock {
    Eye eye;
    ShadowCascades cascades;
    Grid grid;
};
static_assert(sizeof(CameraBlock) == 736, "CameraBlock: std140");
static_assert(__builtin_offsetof(CameraBlock, eye) == 0, "CameraBlock.eye: std140");
static_assert(__builtin_offsetof(CameraBlock, cascades) == 288, "CameraBlock.cascades: std140");
static_assert(__builtin_offsetof(CameraBlock, grid) == 608, "CameraBlock.grid: std140");

struct WorldBlock {
    WorldState world;
};
static_assert(sizeof(WorldBlock) == 1664, "WorldBlock: std140");
static_assert(__builtin_offsetof(WorldBlock, world) == 0, "WorldBlock.world: std140");

struct ClusterLamp {
    WorldLight light;
    float reach;
    int slot;
    float skip_ray;
};

struct ae_sea_in {
    float4 ae_frag_coord [[position]];
    float3 world_pos [[user(locn2)]];
    float4 clip_now [[user(locn3)]];
    float4 clip_prev [[user(locn4)]];
    float eye_below [[user(locn5)]];
};

struct ae_sea_frag_out {
    float4 out_colour [[color(0)]];
    float4 out_velocity [[color(1)]];
};

static float ae3d_shaders_sea_sea_hash(float2 p) {
    float3 p3_0 = fract(float3(p.x, p.y, p.x) * 0.1031);
    float3 p3 = p3_0 + float3(dot(p3_0, float3(p3_0.y, p3_0.z, p3_0.x) + float3(33.33)));
    return fract((p3.x + p3.y) * p3.z);
}

static float ae3d_shaders_sea_sea_noise(float2 st) {
    float2 i = floor(st);
    float2 f = fract(st);
    float a = ae3d_shaders_sea_sea_hash(i);
    float b = ae3d_shaders_sea_sea_hash(i + float2(1.0, 0.0));
    float c = ae3d_shaders_sea_sea_hash(i + float2(0.0, 1.0));
    float d = ae3d_shaders_sea_sea_hash(i + float2(1.0, 1.0));
    float2 u = f * f * f * (f * (f * 6.0 - float2(15.0)) + float2(10.0));
    return mix(a, b, u.x) + (c - a) * u.y * (1.0 - u.x) + (d - b) * u.x * u.y;
}

static float3 ae3d_shaders_sea_sea_noised(float2 st) {
    float2 i = floor(st);
    float2 f = fract(st);
    float a = ae3d_shaders_sea_sea_hash(i);
    float b = ae3d_shaders_sea_sea_hash(i + float2(1.0, 0.0));
    float c = ae3d_shaders_sea_sea_hash(i + float2(0.0, 1.0));
    float d = ae3d_shaders_sea_sea_hash(i + float2(1.0, 1.0));
    float2 u = f * f * f * (f * (f * 6.0 - float2(15.0)) + float2(10.0));
    float2 du = f * 30.0 * f * (f * (f - float2(2.0)) + float2(1.0));
    float k1 = b - a;
    float k2 = c - a;
    float k3 = a - b - c + d;
    return float3(a + k1 * u.x + k2 * u.y + k3 * u.x * u.y, du * float2(k1 + k3 * u.y, k2 + k3 * u.x));
}

static float ae3d_shaders_lit_cascade_lit(int c, float3 surface, float3 to_light, float slope, constant ShadowCascades& cascades, float3 world_pos, texture2d<float> shadow_map, sampler ae_smp_shadow_map, constant Water& water) {
    float texel_metres = cascades.texel_world[c];
    float radius = max(water.shadow_softness, 1.0);
    float3 off = surface * texel_metres * (1.0 + slope) + to_light * texel_metres * radius;
    float4 light_space = (cascades.matrices[c] * float4(world_pos + off, 1.0));
    float3 projected = light_space.xyz / light_space.w;
    float2 pxy = projected.xy * 0.5 + float2(0.5);
    float pz = projected.z;
    if (pz > 1.0) {
        return 1.0;
    }
    if (pxy.x < 0.0 || pxy.x > 1.0 || pxy.y < 0.0 || pxy.y > 1.0) {
        return 1.0;
    }
    float2 texel = float2(1.0) / float2(float(shadow_map.get_width()), float(shadow_map.get_height()));
    float2 tile = float2(float((c % 2)), float((c / 2))) * 0.5;
    float2 centre = tile + pxy * 0.5;
    float2 lo = tile + texel * (radius + 0.5);
    float2 hi = tile + float2(0.5) - texel * (radius + 0.5);
    float lit = 0.0;
    for (int sx = -1; sx <= 1; sx += 1) {
        for (int sy = -1; sy <= 1; sy += 1) {
            float2 at = clamp(centre + float2(float(sx), float(sy)) * texel * radius, lo, hi);
            float closest = shadow_map.sample(ae_smp_shadow_map, at).x;
            lit = lit + (pz > closest ? 0.0 : 1.0);
        }
    }
    return lit / 9.0;
}

static float ae3d_shaders_lit_shadow_factor(float3 normal, constant WorldState& world, constant Eye& eye, float3 world_pos, constant ShadowCascades& cascades, constant Water& water, texture2d<float> shadow_map, sampler ae_smp_shadow_map) {
    float3 surface = normalize(normal);
    float3 to_light = normalize(-world.shadow_direction);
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
    float lit = ae3d_shaders_lit_cascade_lit(c, surface, to_light, slope, cascades, world_pos, shadow_map, ae_smp_shadow_map, water);
    if (c + 1 < cascades.count) {
        float start = c == 0 ? 0.0 : cascades.splits[(c - 1)];
        float band = (cascades.splits[c] - start) * 0.1;
        float into = (cascades.splits[c] - depth) / max(band, 0.0001);
        if (into < 1.0) {
            lit = mix(ae3d_shaders_lit_cascade_lit(c + 1, surface, to_light, slope, cascades, world_pos, shadow_map, ae_smp_shadow_map, water), lit, into);
        }
    }
    return mix(water.shadow_intensity, 1.0, lit);
}

static float ae3d_shaders_lit_lamp_distance(float depth, float near, float far) {
    return near * far / (far - depth * (far - near));
}

static float ae3d_shaders_lit_lamp_shadow(int slot, float3 surface, constant Grid& grid, const device float4* cluster_lights, float3 world_pos, texture2d<float> lamp_shadow_map, sampler ae_smp_lamp_shadow_map, constant Water& water) {
    int base = grid.lamp_base + slot * 26;
    float4 head = cluster_lights[base];
    float4 more = cluster_lights[(base + 1)];
    float3 v = world_pos - head.xyz;
    float far = head.w;
    float strength = more.x;
    float near = more.y;
    float3 a = abs(v);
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
    float3 to_lamp = -v / max(length(v), 0.0001);
    float facing = max(dot(surface, to_lamp), 0.0);
    float slope = min(sqrt(1.0 - facing * facing) / max(facing, 0.02), 32.0);
    float texel_world = 2.0 * along / (float2(float(lamp_shadow_map.get_width()), float(lamp_shadow_map.get_height())).x / 8.0);
    int m = base + 2 + face * 4;
    float4x4 face_matrix = float4x4(cluster_lights[m], cluster_lights[(m + 1)], cluster_lights[(m + 2)], cluster_lights[(m + 3)]);
    float4 light_space = (face_matrix * float4(world_pos + surface * texel_world * (1.0 + slope), 1.0));
    float3 projected = light_space.xyz / light_space.w;
    float2 pxy = clamp(projected.xy * 0.5 + float2(0.5), float2(0.0), float2(1.0));
    float mine = ae3d_shaders_lit_lamp_distance(projected.z, near, far);
    int tile = slot * 6 + face;
    float share = 1.0 / 8.0;
    float2 origin = float2(float((tile % 8)), float((tile / 8))) * share;
    float2 texel = float2(1.0) / float2(float(lamp_shadow_map.get_width()), float(lamp_shadow_map.get_height()));
    float radius = max(water.shadow_softness, 1.0);
    float2 centre = origin + pxy * share;
    float2 lo = origin + texel * (radius + 0.5);
    float2 hi = origin + float2(share) - texel * (radius + 0.5);
    float bias = texel_world * 1.5;
    float lit = 0.0;
    for (int sx = -1; sx <= 1; sx += 1) {
        for (int sy = -1; sy <= 1; sy += 1) {
            float2 at = clamp(centre + float2(float(sx), float(sy)) * texel * radius, lo, hi);
            float closest = ae3d_shaders_lit_lamp_distance(lamp_shadow_map.sample(ae_smp_lamp_shadow_map, at).x, near, far);
            lit = lit + (mine - bias > closest ? 0.0 : 1.0);
        }
    }
    return mix(1.0, mix(water.shadow_intensity, 1.0, lit / 9.0), strength);
}

static float ae3d_shaders_lit_cloud_coverage_from(float2 weather, constant WorldState& world) {
    float threshold = 1.0 - world.cloud_cover * (0.45 + 1.1 * weather.y);
    return smoothstep(threshold, threshold + 0.5, weather.x) * 0.9;
}

static float ae3d_shaders_lit_cloud_hash(float3 p) {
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

static float ae3d_shaders_lit_cloud_noise2(float2 x, float period, float seed) {
    float2 i = floor(x);
    float2 f0 = fract(x);
    float2 f = f0 * f0 * (float2(3.0) - f0 * 2.0);
    float2 i0 = ae_mod(i, period);
    float2 i1 = ae_mod(i + float2(1.0), period);
    float a = ae3d_shaders_lit_cloud_hash(float3(i0.x, i0.y, seed));
    float b = ae3d_shaders_lit_cloud_hash(float3(i1.x, i0.y, seed));
    float c = ae3d_shaders_lit_cloud_hash(float3(i0.x, i1.y, seed));
    float d = ae3d_shaders_lit_cloud_hash(float3(i1.x, i1.y, seed));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

static float2 ae3d_shaders_lit_cloud_weather_at(float2 uv) {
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
    return float2(shaped, bank);
}

static float2 ae3d_shaders_lit_cloud_weather_uv(float2 at, float2 drift) {
    return (at - drift) / 24000.0;
}

static float ae3d_shaders_lit_cloud_coverage(float2 at, float2 drift, constant WorldState& world) {
    return ae3d_shaders_lit_cloud_coverage_from(ae3d_shaders_lit_cloud_weather_at(ae3d_shaders_lit_cloud_weather_uv(at, drift)), world);
}

static float ae3d_shaders_lit_cloud_shadow(float3 world_pos, float2 drift, constant WorldState& world) {
    if (world.cloud_cover <= 0.0 || world.cloud_sun.y <= 0.05) {
        return 1.0;
    }
    float3 sun = normalize(world.cloud_sun);
    float up = (1400.0 + (2600.0 - 1400.0) * 0.35 - world_pos.y) / max(sun.y, 0.05);
    float2 at = world_pos.xz + sun.xz * up;
    return 1.0 - 0.65 * ae3d_shaders_lit_cloud_coverage(at, drift, world);
}

static float ae3d_shaders_skydome_aces_inverse(float y_in) {
    float y = clamp(y_in, 0.0, 0.9999);
    float a = 2.51 - 2.43 * y;
    float b = 0.03 - 0.59 * y;
    return (-b + sqrt(b * b + 4.0 * a * 0.14 * y)) / (2.0 * a);
}

static float ae3d_shaders_skydome_srgb_decode(float c) {
    return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4);
}

static float3 ae3d_shaders_skydome_display_radiance(float3 shown) {
    float3 c = clamp(shown, float3(0.0), float3(1.0));
    return float3(ae3d_shaders_skydome_aces_inverse(ae3d_shaders_skydome_srgb_decode(c.x)), ae3d_shaders_skydome_aces_inverse(ae3d_shaders_skydome_srgb_decode(c.y)), ae3d_shaders_skydome_aces_inverse(ae3d_shaders_skydome_srgb_decode(c.z)));
}

static float3 ae3d_shaders_skydome_covered_sky(float up, float clear, constant Weather& climate) {
    return ae3d_shaders_skydome_display_radiance(climate.overcast_colour * (0.35 + 0.65 * clear)) * (0.5 + clamp(up, 0.0, 1.0));
}

static float3 ae3d_shaders_sea_overcast_sky(float3 shown, float up, float clear, constant Weather& climate) {
    float3 radiance = ae3d_shaders_skydome_display_radiance(shown);
    if (climate.overcast > 0.0) {
        radiance = mix(radiance, ae3d_shaders_skydome_covered_sky(up, clear, climate), clamp(climate.overcast, 0.0, 1.0));
    }
    return radiance;
}

static float2 ae3d_shaders_sea_sea_oct_uv(float3 d_in, float size) {
    float3 d = d_in / (abs(d_in.x) + abs(d_in.y) + abs(d_in.z));
    float2 p = d.xz;
    if (d.y < 0.0) {
        p = (float2(1.0) - abs(p.yx)) * float2(p.x >= 0.0 ? 1.0 : -1.0, p.y >= 0.0 ? 1.0 : -1.0);
    }
    return ((p * 0.5 + float2(0.5)) * (size - 2.0) + float2(1.0)) / size;
}

static int ae3d_shaders_lit_cluster_of(float3 p, constant Grid& grid, constant Eye& eye) {
    float4 clip = (grid.view_projection * float4(p, 1.0));
    float w = clip.w != 0.0 ? clip.w : 1.0;
    float2 ndc = clip.xy / w;
    float depth = dot(eye.depth_plane.xyz, p) + eye.depth_plane.w;
    float3 dims = grid.dims.xyz + float3(0.5);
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

static ClusterLamp ae3d_shaders_lit_clustered_light(int i, const device float4* cluster_lights) {
    float4 a = cluster_lights[(i * 5)];
    float4 b = cluster_lights[(i * 5 + 1)];
    float4 c = cluster_lights[(i * 5 + 2)];
    float4 d = cluster_lights[(i * 5 + 3)];
    float4 e = cluster_lights[(i * 5 + 4)];
    return ClusterLamp{ae_make_WorldLight(a.xyz, b.rgb, b.w, d.w, int((c.w + 0.5)), c.xyz, d.x, d.y, d.z, e.x, e.y), a.w, int(floor(e.z + 0.5)), e.w};
}

static float3 ae3d_shaders_lit_kelvin_to_rgb(float kelvin_in) {
    float kelvin = clamp(kelvin_in, 1000.0, 12000.0);
    if (kelvin < 3000.0) {
        return mix(float3(1.0, 0.4, 0.0), float3(1.0, 0.7, 0.3), (kelvin - 1000.0) / 2000.0);
    } else if (kelvin < 6500.0) {
        return mix(float3(1.0, 0.7, 0.3), float3(1.0, 1.0, 1.0), (kelvin - 3000.0) / 3500.0);
    } else {
        return mix(float3(1.0, 1.0, 1.0), float3(0.7, 0.8, 1.0), (kelvin - 6500.0) / 5500.0);
    }
}

static float ae3d_shaders_sea_sea_fbm(float2 st_in) {
    float2 st = st_in;
    float value = 0.0;
    float amplitude = 0.5;
    float2x2 rotation = float2x2(cos(0.5), sin(0.5), -sin(0.5), cos(0.5));
    for (int i = 0; i < 6; i += 1) {
        value = value + amplitude * ae3d_shaders_sea_sea_noise(st);
        st = (rotation * st) * 2.31;
        amplitude = amplitude * 0.53;
    }
    return value;
}

static float ae3d_shaders_sea_sea_ridged(float2 st) {
    float n = ae3d_shaders_sea_sea_fbm(st);
    return 1.0 - abs(n * 2.0 - 1.0);
}

static bool ae3d_shaders_depth_camera_sky(float d) {
    if ((0.0) == 0.0) {
        return d <= 0.0;
    }
    return d >= 0.99999;
}

static float4 ae3d_shaders_depth_camera_unproject(float2 uv, float depth, constant Eye& eye) {
    return (eye.inv_view_projection * float4(float3(uv.x * 2.0 - 1.0, uv.y * 2.0 - 1.0, depth), 1.0));
}

static float3 ae3d_shaders_skydome_dusk_sky(float3 dir, float3 sun, float3 sun_colour) {
    float elevation = sun.y;
    float day = smoothstep(-0.14, 0.06, elevation);
    float low = 1.0 - smoothstep(-0.05, 0.35, elevation);
    float3 zenith_day = float3(0.20, 0.42, 0.85);
    float3 zenith_dusk = float3(0.16, 0.20, 0.45);
    float3 zenith_night = float3(0.02, 0.03, 0.08);
    float3 horizon_day = float3(0.72, 0.82, 0.93);
    float3 horizon_dusk = float3(1.0, 0.52, 0.22);
    float3 horizon_night = float3(0.06, 0.07, 0.13);
    float toward = 0.5 + 0.5 * dot(normalize(float2(dir.x, dir.z) + float2(0.00001)), normalize(float2(sun.x, sun.z) + float2(0.00001)));
    float3 horizon = mix(horizon_day, horizon_dusk, low * (0.25 + 0.75 * toward * toward));
    horizon = mix(horizon_night, horizon, day);
    float3 zenith = mix(zenith_night, mix(zenith_day, zenith_dusk, low), day);
    float up = clamp(dir.y, 0.0, 1.0);
    float3 sky_colour = mix(horizon, zenith, pow(up, 0.55));
    if (dir.y < 0.0) {
        sky_colour = mix(horizon, horizon * 0.6, clamp(-dir.y * 4.0, 0.0, 1.0));
    }
    float cos_angle = dot(dir, sun);
    float glow = pow(max(cos_angle, 0.0), 4.0) * 0.16 + pow(max(cos_angle, 0.0), 40.0) * 0.5;
    sky_colour = sky_colour + sun_colour * glow * (0.3 + 0.7 * day) * (1.0 + low * 1.6);
    return sky_colour;
}

static float ae3d_shaders_skydome_shown_channel(float x) {
    float t = clamp(x * (2.51 * x + 0.03) / (x * (2.43 * x + 0.59) + 0.14), 0.0, 1.0);
    return t <= 0.0031308 ? t * 12.92 : 1.055 * pow(t, 1.0 / 2.4) - 0.055;
}

static float3 ae3d_shaders_skydome_shown_of(float3 c) {
    return float3(ae3d_shaders_skydome_shown_channel(c.x), ae3d_shaders_skydome_shown_channel(c.y), ae3d_shaders_skydome_shown_channel(c.z));
}

static float ae3d_shaders_skydome_perez(float cos_theta, float gamma, float a, float b, float c, float d, float e) {
    return (1.0 + a * exp(b / max(cos_theta, 0.01))) * (1.0 + c * exp(d * gamma) + e * cos(gamma) * cos(gamma));
}

static float ae3d_shaders_skydome_daylight_locus(float x) {
    return -3.0 * x * x + 2.870 * x - 0.275;
}

static float3 ae3d_shaders_skydome_daylight(float3 dir_in, float3 sun, float turbidity) {
    float3 dir = dir_in;
    float tt = turbidity;
    float theta_s = acos(clamp(sun.y, 0.0, 1.0));
    float below = 1.0;
    if (dir.y < 0.0) {
        below = mix(1.0, 0.6, clamp(-dir.y * 4.0, 0.0, 1.0));
        dir = normalize(float3(dir.x, 0.0, dir.z));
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
    float3 xyz_c = float3(cx / cy * lum, lum, (1.0 - cx - cy) / cy * lum);
    float3 lin = float3(3.2406 * xyz_c.x - 1.5372 * xyz_c.y - 0.4986 * xyz_c.z, -0.9689 * xyz_c.x + 1.8758 * xyz_c.y + 0.0415 * xyz_c.z, 0.0557 * xyz_c.x - 0.2040 * xyz_c.y + 1.0570 * xyz_c.z);
    return max(lin, float3(0.0)) * (2.0e-5 * below);
}

static float3 ae3d_shaders_skydome_procedural_sky(float3 dir, float3 sun, float3 sun_colour, float turbidity) {
    float3 dusk = ae3d_shaders_skydome_dusk_sky(dir, sun, sun_colour);
    float day_share = smoothstep(0.0, 0.25, sun.y);
    float3 sky_colour = dusk;
    if (day_share > 0.0) {
        sky_colour = mix(dusk, ae3d_shaders_skydome_shown_of(ae3d_shaders_skydome_daylight(dir, sun, turbidity)), day_share);
    }
    return sky_colour;
}

static float ae3d_shaders_skydome_clear_brightness(int kind, float3 sky_sun, float3 cloud_sun_colour, float turbidity, texture2d<float> sky_image, sampler ae_smp_sky_image, constant Water& water) {
    float3 seen = water.sky_colour;
    if (kind == 1) {
        float3 hour_sun = normalize(sky_sun);
        float2 aside = normalize(float2(0.0 - hour_sun.z, hour_sun.x) + float2(0.00001)) * 0.8660254;
        seen = ae3d_shaders_skydome_procedural_sky(float3(aside.x, 0.5, aside.y), hour_sun, cloud_sun_colour, turbidity);
    }
    if (kind == 0) {
        seen = (sky_image.sample(ae_smp_sky_image, float2(0.125, 0.6666667), level(6.0)).rgb + sky_image.sample(ae_smp_sky_image, float2(0.375, 0.6666667), level(6.0)).rgb + sky_image.sample(ae_smp_sky_image, float2(0.625, 0.6666667), level(6.0)).rgb + sky_image.sample(ae_smp_sky_image, float2(0.875, 0.6666667), level(6.0)).rgb) * 0.25;
    }
    return dot(seen, float3(0.299, 0.587, 0.114));
}

static float3 ae3d_shaders_sea_reflected_sky(float3 ray_in, constant Water& water, texture2d<float> sky_light_map, sampler ae_smp_sky_light_map, texture2d<float> sky_image, sampler ae_smp_sky_image, constant Weather& climate) {
    float3 ray = float3(ray_in.x, abs(ray_in.y), ray_in.z);
    if (water.sky_capture == 1) {
        return sky_light_map.sample(ae_smp_sky_light_map, ae3d_shaders_sea_sea_oct_uv(normalize(ray), 256.0), level(0.5)).rgb;
    }
    if (water.sky_texture == 1) {
        float theta = atan2(ray.z, ray.x);
        float phi = asin(clamp(ray.y, -1.0, 1.0));
        float3 shown = sky_image.sample(ae_smp_sky_image, float2((theta + 3.14159265) / 6.28318531, (phi + 1.57079633) / 3.14159265), level(0.0)).rgb;
        float whole = ae3d_shaders_skydome_clear_brightness(0, float3(0.0, 1.0, 0.0), float3(0.0), 2.0, sky_image, ae_smp_sky_image, water);
        return ae3d_shaders_sea_overcast_sky(shown, ray.y, whole, climate);
    }
    float clear = dot(water.sky_colour, float3(0.299, 0.587, 0.114));
    float3 zenith = ae3d_shaders_sea_overcast_sky(water.sky_colour, ray.y, clear, climate);
    float3 rim = ae3d_shaders_sea_overcast_sky(water.horizon_colour, ray.y, clear, climate);
    return mix(rim, zenith, smoothstep(0.0, 0.35, ray.y));
}

static float ae3d_shaders_sea_sea_perlin(float2 p, int octaves) {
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

static float ae3d_shaders_sea_sea_caustics(float3 world_pos, constant Water& water, constant Eye& eye) {
    if (water.caustics == 0) {
        return 0.0;
    }
    float2 coord = world_pos.xz * water.caustics_scale;
    float2 warp1 = float2(ae3d_shaders_sea_sea_perlin(coord * 0.5 + float2(water.time * 0.02), 2), ae3d_shaders_sea_sea_perlin(coord * 0.5 + float2(water.time * 0.025) + float2(5.2, 1.3), 2));
    float caustic1 = ae3d_shaders_sea_sea_perlin(coord + warp1 * 0.3 + float2(water.time * 0.015), 3);
    float2 warp2 = float2(ae3d_shaders_sea_sea_perlin(coord * 0.8 - float2(water.time * 0.018), 2), ae3d_shaders_sea_sea_perlin(coord * 0.8 - float2(water.time * 0.022) + float2(3.7, 2.1), 2));
    float caustic2 = ae3d_shaders_sea_sea_perlin(coord * 1.3 + warp2 * 0.25 - float2(water.time * 0.012), 3);
    float caustic3 = ae3d_shaders_sea_sea_perlin(coord * 2.0 + float2(water.time * 0.03), 2);
    float combined = caustic1 * 0.5 + caustic2 * 0.3 + caustic3 * 0.2;
    combined = pow(abs(combined), 2.5) * 1.3;
    combined = smoothstep(0.2, 0.8, combined);
    float attenuation = 1.0 / (1.0 + length(world_pos.xz - eye.position.xz) * 0.00005);
    return combined * water.caustics_intensity * attenuation;
}

static float ae3d_shaders_lit_fog_height_share(constant Weather& climate, constant Eye& eye, float3 world_pos) {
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

static float2 ae3d_shaders_lit_oct_encode(float3 d_in) {
    float3 d = d_in / (abs(d_in.x) + abs(d_in.y) + abs(d_in.z));
    float2 p = d.xz;
    if (d.y < 0.0) {
        p = (float2(1.0) - abs(p.yx)) * float2(p.x >= 0.0 ? 1.0 : -1.0, p.y >= 0.0 ? 1.0 : -1.0);
    }
    return p;
}

static float2 ae3d_shaders_lit_oct_uv(float3 d, float size) {
    return ((ae3d_shaders_lit_oct_encode(d) * 0.5 + float2(0.5)) * (size - 2.0) + float2(1.0)) / size;
}

static float3 ae3d_shaders_lit_sky_reflection(float3 r, float rough, texture2d<float> sky_light_map, sampler ae_smp_sky_light_map) {
    float level_ = clamp(rough, 0.0, 1.0) * (6.0 - 1.0);
    return sky_light_map.sample(ae_smp_sky_light_map, ae3d_shaders_lit_oct_uv(r, 256.0), level(level_)).rgb;
}

static float3 ae3d_shaders_lit_fog_light(float3 toward, constant Weather& climate, texture2d<float> sky_light_map, sampler ae_smp_sky_light_map) {
    if (climate.fog_height.w <= 0.0) {
        return climate.fog_radiance;
    }
    float3 ahead = normalize(toward);
    float height = max(ahead.y, 0.02);
    float wide = 0.2 * min((height - 0.02) / 0.14, 1.0);
    return mix(climate.fog_radiance, ae3d_shaders_lit_sky_reflection(normalize(float3(ahead.x, height, ahead.z)), wide, sky_light_map, ae_smp_sky_light_map), climate.fog_height.w);
}

static float4 ae3d_shaders_skydome_of_most(float2 v, float cover) {
    return float4(float3(v.x, v.y, 0.0), cover > 0.5 ? 1.0 : 0.0);
}

static float2 ae3d_shaders_skydome_velocity(float4 now, float4 prev, float2 nudge) {
    if (now.w <= 0.0 || prev.w <= 0.0) {
        return float2(0.0);
    }
    float2 uv_now = now.xy / now.w * 0.5 + float2(0.5) - nudge;
    float2 uv_prev = prev.xy / prev.w * 0.5 + float2(0.5);
    return uv_now - uv_prev;
}

fragment ae_sea_frag_out ae_sea_fragment(
    ae_sea_in ae_in [[stage_in]],
    constant ae_Params& ae_params [[buffer(0)]],
    constant CameraBlock& ae_set1 [[buffer(1)]],
    constant WorldBlock& ae_set2 [[buffer(4)]],
    texture2d<float> ripple_mask [[texture(0)]], sampler ae_smp_ripple_mask [[sampler(0)]],
    texture2d<float> shadow_map [[texture(5)]], sampler ae_smp_shadow_map [[sampler(5)]],
    texture2d<float> lamp_shadow_map [[texture(6)]], sampler ae_smp_lamp_shadow_map [[sampler(6)]],
    texture2d<float> sky_irradiance [[texture(1)]], sampler ae_smp_sky_irradiance [[sampler(1)]],
    texture2d<float> scene_depth [[texture(2)]], sampler ae_smp_scene_depth [[sampler(2)]],
    texture2d<float> sky_light_map [[texture(3)]], sampler ae_smp_sky_light_map [[sampler(3)]],
    texture2d<float> sky_image [[texture(4)]], sampler ae_smp_sky_image [[sampler(4)]],
    const device float4* cluster_lights [[buffer(2)]],
    const device float* cluster_words [[buffer(3)]]) {
    ae_sea_frag_out ae_out;
    float4 ae_frag_coord = ae_in.ae_frag_coord;
    float3 world_pos = ae_in.world_pos;
    float4 clip_now = ae_in.clip_now;
    float4 clip_prev = ae_in.clip_prev;
    float eye_below = ae_in.eye_below;
    constant KeyLight& key = ae_params.key;
    constant Water& water = ae_params.water;
    constant Weather& climate = ae_params.climate;
    constant Eye& eye = ae_set1.eye;
    constant ShadowCascades& cascades = ae_set1.cascades;
    constant Grid& grid = ae_set1.grid;
    constant WorldState& world = ae_set2.world;
    float3 light_dir = float3(0.0);
    if (key.direction.x != 0.0 || key.direction.y != 0.0 || key.direction.z != 0.0) {
        light_dir = normalize(key.direction);
    } else {
        light_dir = normalize(key.position - world_pos);
    }
    float3 view_dir = normalize(eye.position - world_pos);
    float distance_from_camera = length(eye.position - world_pos);
    float far = smoothstep(0.0, eye.far * 0.35, distance_from_camera);
    float2 p = world_pos.xz;
    float t = water.time;
    float dhx = 0.0;
    float dhz = 0.0;
    float sx = 0.0;
    float sz = 0.0;
    float slope_max = 0.0;
    float speed_mul = max(water.speed, 0.001);
    float field_height = 0.0;
    for (int i = 0; i < 4; i += 1) {
        float2 td = normalize(water.directions[i].xyz.xz);
        float tk = water.frequencies[i].x;
        float ta = water.amplitudes[i].x * water.height * 1.5;
        float t_lambda = 6.28318531 / max(tk, 0.000001);
        float t_fade = 1.0 - smoothstep(t_lambda * 40.0, t_lambda * 160.0, distance_from_camera);
        float t_phase = dot(td, p) * tk + t * water.speeds[i].x * speed_mul + water.phases[i].x + ae3d_shaders_sea_sea_noise(p * tk * 0.2 + float2(float(i) * 4.1, 0.0)) * 1.2;
        float tc = cos(t_phase) * ta * tk * t_fade;
        field_height = field_height + ta * sin(t_phase) * t_fade;
        sx = sx + td.x * tc;
        sz = sz + td.y * tc;
        slope_max = slope_max + ta * tk * t_fade;
    }
    dhx = sx;
    dhz = sz;
    float2 wind = normalize(water.directions[0].xyz.xz);
    float k0 = water.frequencies[3].x;
    float sets = 0.55 + 0.9 * ae3d_shaders_sea_sea_noise(p * k0 * 0.03 + float2(t * 0.004, 0.0));
    float2 warp = float2(ae3d_shaders_sea_sea_noise(p * k0 * 0.12 + float2(3.1, 7.7)), ae3d_shaders_sea_sea_noise(p * k0 * 0.12 + float2(9.2, 1.3))) * 2.0 - float2(1.0);
    for (int j = 1; j <= 4; j += 1) {
        float wk = k0 * pow(1.65, float(j));
        float turn = sin(float(j) * 2.3 + float((j * j)) * 0.61) * 0.5;
        float2 wd = float2(wind.x * cos(turn) - wind.y * sin(turn), wind.x * sin(turn) + wind.y * cos(turn));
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
        float2 st = p * (ck / 6.28318531) - wind * (t * sqrt(9.81 * ck) * speed_mul / 6.28318531) + float2(float(m) * 17.3, float(m) * 5.9);
        float3 cn = ae3d_shaders_sea_sea_noised(st);
        field_height = field_height + ca * (cn.x - 0.5) * c_fade;
        float c_slope = ca * ck / 6.28318531 * c_fade;
        dhx = dhx + cn.y * c_slope;
        dhz = dhz + cn.z * c_slope;
        slope_max = slope_max + c_slope * 1.5;
    }
    float3 norm = normalize(float3(-dhx, 1.0, -dhz));
    float3 swell = normalize(float3(-sx, 1.0, -sz));
    float steep = clamp(length(float2(dhx, dhz)) / max(slope_max * 0.5, 0.0001), 0.0, 1.0);
    if (water.normal_mapping != 0) {
        norm = normalize(mix(float3(0.0, 1.0, 0.0), norm, water.normal_intensity));
        swell = normalize(mix(float3(0.0, 1.0, 0.0), swell, water.normal_intensity));
    }
    if (water.ripples == 1) {
        float2 ruv = (p - float2(water.ripple_area.x, water.ripple_area.y)) * water.ripple_area.z;
        if (ruv.x > 0.0 && ruv.y > 0.0 && ruv.x < 1.0 && ruv.y < 1.0) {
            float2 slope = (ripple_mask.sample(ae_smp_ripple_mask, ruv).xy * 2.0 - float2(1.0)) * 0.6;
            float3 tilt = float3(-slope.x, 0.0, -slope.y);
            norm = normalize(norm + tilt);
            swell = normalize(swell + tilt);
        }
    }
    float ripple_freq = water.frequencies[3].x * 9.0 / 6.28318531;
    float ripple_time = water.time * water.speeds[3].x * max(water.speed, 0.001) * 0.35;
    float bend = water.distortion != 0 ? clamp(water.distortion_intensity, 0.0, 1.0) * 0.6 : 0.12;
    bend = bend * (1.0 - 0.7 * far);
    float3 mirror_norm = normalize(mix(swell, norm, bend));
    float3 half_dir = normalize(light_dir + view_dir);
    float n_dot_v = max(dot(norm, view_dir), 0.001);
    float n_dot_l = max(dot(norm, light_dir), 0.0);
    float n_dot_h = max(dot(norm, half_dir), 0.0);
    float v_dot_h = max(dot(view_dir, half_dir), 0.0);
    float fresnel = 0.02 + 0.98 * pow(1.0 - max(dot(mirror_norm, view_dir), 0.001), 5.0);
    float mirror = water.reflection != 0 ? clamp(water.reflection_intensity, 0.0, 1.0) : 0.0;
    float shaded = 1.0;
    if (cascades.on != 0) {
        shaded = ae3d_shaders_lit_shadow_factor(swell, world, eye, world_pos, cascades, water, shadow_map, ae_smp_shadow_map);
    }
    if (grid.key_lamp >= 0 && grid.lamp_base >= 0) {
        shaded = ae3d_shaders_lit_lamp_shadow(grid.key_lamp, swell, grid, cluster_lights, world_pos, lamp_shadow_map, ae_smp_lamp_shadow_map, water);
    }
    shaded = shaded * ae3d_shaders_lit_cloud_shadow(world_pos, float2(world.cloud_drift.z, world.cloud_drift.w), world);
    float3 sun = key.colour * key.intensity * shaded;
    float3 sky_lit = ae3d_shaders_sea_overcast_sky(water.sky_colour, 0.6666667, dot(water.sky_colour, float3(0.299, 0.587, 0.114)), climate);
    if (water.sky_capture == 1) {
        sky_lit = sky_irradiance.sample(ae_smp_sky_irradiance, ae3d_shaders_sea_sea_oct_uv(float3(0.0, 1.0, 0.0), 16.0)).rgb / 3.14159265;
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
    float3 glitter = sun * (ggx_d * ggx_g * ggx_fs) / (4.0 * n_dot_l * n_dot_v + 0.0001) * n_dot_l;
    float3 lamp_body = float3(0.0);
    if (grid.dims.w > 0.5) {
        int cell_at = ae3d_shaders_lit_cluster_of(world_pos, grid, eye);
        int first = int((cluster_words[(cell_at * 2)] + 0.5));
        int count = int((cluster_words[(cell_at * 2 + 1)] + 0.5));
        for (int k2 = 0; k2 < count; k2 += 1) {
            ClusterLamp cl = ae3d_shaders_lit_clustered_light(int((cluster_words[(first + k2)] + 0.5)), cluster_lights);
            WorldLight lamp = cl.light;
            float3 lgap = lamp.position - world_pos;
            float far2 = dot(lgap, lgap);
            if (far2 >= cl.reach * cl.reach) {
                continue;
            }
            float l_dist = sqrt(far2);
            float3 l_dir = lgap / max(l_dist, 0.0001);
            float attenuation = 1.0 / (lamp.constant_ + lamp.linear * l_dist + lamp.quadratic * far2);
            if (lamp.kind == 2) {
                attenuation = attenuation * smoothstep(lamp.cos_outer, lamp.cos_inner, dot(-l_dir, normalize(lamp.direction)));
            }
            float fade_out = 1.0 - smoothstep(0.75 * cl.reach, cl.reach, l_dist);
            float3 radiance = lamp.colour * ae3d_shaders_lit_kelvin_to_rgb(lamp.temperature) * (lamp.intensity * attenuation * fade_out);
            if (cl.slot >= 0 && grid.lamp_base >= 0 && dot(radiance, float3(0.333)) > eye.least_light) {
                radiance = radiance * ae3d_shaders_lit_lamp_shadow(cl.slot, swell, grid, cluster_lights, world_pos, lamp_shadow_map, ae_smp_lamp_shadow_map, water);
            }
            float3 l_half = normalize(l_dir + view_dir);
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
    float3 base = water.colour;
    if (base.x == 0.0 && base.y == 0.0 && base.z == 0.0) {
        base = float3(0.02, 0.08, 0.14);
    }
    float3 body = base * (sky_lit * 0.7 + sun * (0.12 + 0.30 * n_dot_l) + lamp_body);
    float tallest = (water.amplitudes[0].x + water.amplitudes[1].x + water.amplitudes[2].x + water.amplitudes[3].x) * water.height;
    float crest = clamp(field_height / max(tallest, 0.001), 0.0, 1.0);
    float through = pow(clamp(dot(view_dir, -light_dir), 0.0, 1.0), 3.0) * (0.3 + 0.7 * crest) + crest * 0.25 * n_dot_l;
    float3 scatter = (base * 2.5 + water.crest_colour) * sun * (0.30 * water.crest_strength) * through;
    float foam = 0.0;
    if (water.foam != 0 && water.foam_intensity > 0.0 && tallest > 0.0 && steep > 0.45) {
        float torn = ae3d_shaders_sea_sea_ridged(p * ripple_freq * 0.08 + float2(water.time * 0.02));
        float breaking = smoothstep(0.45, 0.9, steep) * (0.4 + 0.6 * crest);
        foam = breaking * (0.35 + 0.65 * smoothstep(0.35, 0.8, torn));
        foam = foam * (0.55 + 0.45 * ae3d_shaders_sea_sea_noise(p * ripple_freq * 1.5 + float2(ripple_time * 0.5)));
        foam = foam * (clamp(water.foam_intensity, 0.0, 2.0) * (1.0 - 0.7 * far));
        foam = clamp(foam, 0.0, 1.0);
    }
    float below = 1000.0;
    bool sky_behind = false;
    if (eye.depth_on == 1) {
        float2 suv = ae_frag_coord.xy / eye.screen_size;
        float dd = scene_depth.sample(ae_smp_scene_depth, suv).x;
        sky_behind = ae3d_shaders_depth_camera_sky(dd);
        if (!sky_behind) {
            float4 at = ae3d_shaders_depth_camera_unproject(suv, dd, eye);
            float3 ground = at.xyz / at.w;
            below = max(distance(eye.position, ground) - distance(eye.position, world_pos), 0.0);
        }
    }
    float clear = 1.0 - exp(-below / max(water.depth_fade, 0.01));
    float below_px = abs(dfdx(below)) + abs(dfdy(below));
    float opacity = water.opacity;
    if (opacity <= 0.01) {
        opacity = 0.85;
    }
    float body_cover = opacity * clear;
    float reflected = fresnel * mirror;
    float cover = body_cover + reflected - body_cover * reflected;
    float3 sky_hit = ae3d_shaders_sea_reflected_sky(reflect(-view_dir, mirror_norm), water, sky_light_map, ae_smp_sky_light_map, sky_image, ae_smp_sky_image, climate);
    float3 lit = (body + scatter) * (body_cover * (1.0 - reflected)) + sky_hit * reflected + glitter * (1.0 - 0.6 * foam);
    float3 foam_lit = float3(0.85) * (sun * 0.5 * max(light_dir.y, 0.0) + sky_lit * 0.6);
    lit = mix(lit, foam_lit, foam);
    cover = mix(cover, 1.0, foam);
    float caustic = ae3d_shaders_sea_sea_caustics(world_pos, water, eye);
    lit = lit + sun * (caustic * 0.1 * cover);
    if (eye.depth_on == 1 && below < 999.0 && water.shore_foam > 0.0) {
        float wash = 1.0 - smoothstep(0.0, water.shore_foam, below);
        float lace = 0.5 + 0.5 * ae3d_shaders_sea_sea_noise(p * ripple_freq * 0.8 + float2(ripple_time * 0.3));
        float band = water.shore_foam / max(below_px, 0.00001);
        float shore_foam = clamp(wash * wash * lace * 0.9, 0.0, 1.0) * clamp(band * 0.5, 0.0, 1.0);
        float3 shore_lit = float3(0.9) * (sun * 0.5 * max(light_dir.y, 0.0) + sky_lit * 0.6);
        lit = mix(lit, shore_lit, shore_foam);
        cover = mix(cover, 1.0, shore_foam);
    }
    float visibility = 1.0;
    if (climate.fog != 0) {
        float fog_reach = distance_from_camera;
        if (climate.fog_height.y > 0.0) {
            fog_reach = distance_from_camera * ae3d_shaders_lit_fog_height_share(climate, eye, world_pos);
        }
        float haze = smoothstep(climate.fog_start, climate.fog_end, fog_reach) * climate.fog_intensity;
        if (sky_behind && eye_below <= 0.0 && water.sky_capture == 1) {
            visibility = 1.0 - clamp(haze, 0.0, 1.0);
        } else {
            float3 air = ae3d_shaders_lit_fog_light(world_pos - eye.position, climate, sky_light_map, ae_smp_sky_light_map);
            lit = mix(lit, air * cover, clamp(haze, 0.0, 1.0));
        }
    }
    float underwater_depth = max(0.0, eye_below);
    if (underwater_depth > 0.0) {
        float3 sky_through = ae3d_shaders_sea_overcast_sky(water.sky_colour, 1.0, dot(water.sky_colour, float3(0.299, 0.587, 0.114)), climate);
        float3 through_sky = mix(sky_through, water.colour * sky_through, 0.35);
        float3 under = normalize(mix(float3(0.0, 1.0, 0.0), norm, 0.35));
        float overhead = clamp(dot(under, -view_dir), 0.0, 1.0);
        float window = smoothstep(0.15, 0.75, overhead);
        float3 underside = mix(water.colour * sky_through * 0.55, through_sky, window);
        float deep = clamp(underwater_depth * 0.0025, 0.0, 0.5);
        float3 seen_under = mix(underside, water.colour * sky_through * 0.5, deep);
        float3 refracted = normalize(reflect(-view_dir, under));
        float glint = pow(max(0.0, dot(refracted, light_dir)), 48.0);
        seen_under = seen_under + key.colour * glint * 0.8 * window;
        seen_under = seen_under + float3(caustic * 0.35) * window;
        float underwater_fog = clamp(distance_from_camera * 0.0002, 0.0, 0.85);
        float3 murk = water.colour * sky_through * 0.4;
        if (climate.fog != 0) {
            underwater_fog = smoothstep(climate.fog_start, climate.fog_end, distance_from_camera) * climate.fog_intensity;
            murk = climate.fog_radiance;
        }
        lit = mix(seen_under, murk, underwater_fog) * cover;
    }
    float alpha = clamp(cover, 0.001, 0.98);
    ae_out.out_colour = float4(lit / alpha, alpha * visibility);
    ae_out.out_velocity = ae3d_shaders_skydome_of_most(ae3d_shaders_skydome_velocity(clip_now, clip_prev, eye.jitter), alpha * visibility);
    return ae_out;
}
