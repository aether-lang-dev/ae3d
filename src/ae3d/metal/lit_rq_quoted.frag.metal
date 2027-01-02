// lit_rq: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;
#include <metal_raytracing>
using namespace metal::raytracing;
static inline intersection_params ae_ray_params(int flags) {
    intersection_params p;
    p.assume_geometry_type(geometry_type::triangle);
    if ((flags & 1) != 0) { p.force_opacity(forced_opacity::opaque); }
    if ((flags & 4) != 0) { p.accept_any_intersection(true); }
    return p;
}
static inline float ae_mod(float x, float y) { return x - y * floor(x / y); }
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

struct Wounds {
    int count;
    char ae_pad0[12];
    float4 data[96];
    float4 layers[4];
    float core;
    char ae_pad1[12];
};
static_assert(sizeof(Wounds) == 1632, "Wounds: std140");
static_assert(__builtin_offsetof(Wounds, count) == 0, "Wounds.count: std140");
static_assert(__builtin_offsetof(Wounds, data) == 16, "Wounds.data: std140");
static_assert(__builtin_offsetof(Wounds, layers) == 1552, "Wounds.layers: std140");
static_assert(__builtin_offsetof(Wounds, core) == 1616, "Wounds.core: std140");

struct Cut {
    int on;
    char ae_pad0[12];
    float4 plane;
    int detached;
    float noise;
    float noise_scale;
    int joints0;
    int joints1;
    int joints2;
    int joints3;
    int joints4;
    int joints5;
    int joints6;
    int joints7;
    float fade;
    float fade_turn;
    int section_on;
    char ae_pad1[8];
    float4 section_plane;
    float4 section_cap;
};
static_assert(sizeof(Cut) == 128, "Cut: std140");
static_assert(__builtin_offsetof(Cut, on) == 0, "Cut.on: std140");
static_assert(__builtin_offsetof(Cut, plane) == 16, "Cut.plane: std140");
static_assert(__builtin_offsetof(Cut, detached) == 32, "Cut.detached: std140");
static_assert(__builtin_offsetof(Cut, noise) == 36, "Cut.noise: std140");
static_assert(__builtin_offsetof(Cut, noise_scale) == 40, "Cut.noise_scale: std140");
static_assert(__builtin_offsetof(Cut, joints0) == 44, "Cut.joints0: std140");
static_assert(__builtin_offsetof(Cut, joints1) == 48, "Cut.joints1: std140");
static_assert(__builtin_offsetof(Cut, joints2) == 52, "Cut.joints2: std140");
static_assert(__builtin_offsetof(Cut, joints3) == 56, "Cut.joints3: std140");
static_assert(__builtin_offsetof(Cut, joints4) == 60, "Cut.joints4: std140");
static_assert(__builtin_offsetof(Cut, joints5) == 64, "Cut.joints5: std140");
static_assert(__builtin_offsetof(Cut, joints6) == 68, "Cut.joints6: std140");
static_assert(__builtin_offsetof(Cut, joints7) == 72, "Cut.joints7: std140");
static_assert(__builtin_offsetof(Cut, fade) == 76, "Cut.fade: std140");
static_assert(__builtin_offsetof(Cut, fade_turn) == 80, "Cut.fade_turn: std140");
static_assert(__builtin_offsetof(Cut, section_on) == 84, "Cut.section_on: std140");
static_assert(__builtin_offsetof(Cut, section_plane) == 96, "Cut.section_plane: std140");
static_assert(__builtin_offsetof(Cut, section_cap) == 112, "Cut.section_cap: std140");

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

struct DrawMaterial {
    packed_float3 diffuse;
    char ae_pad0[4];
    packed_float3 specular;
    float metallic;
    float roughness;
    float exposure;
    float alpha;
    float cutout;
    float normal_strength;
    float tile_breakup;
    float tile_rotation;
    float variation;
    float variation_scale;
    float detail_scale;
    float detail_strength;
    float detail_fade;
    float fire;
    float triplanar;
    float soft;
    float glitter;
    float glitter_grains;
    float glitter_strength;
    float embers;
    float ember_cover;
    float ember_glow;
    int blend;
    float reflectivity;
    int normal_map;
    packed_float3 emissive;
    int emissive_map;
    int rough_metal_map;
    int occlusion_map;
    float occlusion_strength;
    float clearcoat;
    float clearcoat_roughness;
    int layers;
    char ae_pad1[8];
    float4 layer_scale;
    float4 layer_roughness;
    float layer_blend;
    char ae_pad2[12];
    float4 parallax;
    float4 parallax_steps;
    float4 diffuse_transmission;
    float4 anisotropy;
    float porosity;
    float brush;
    float glass_ior;
    float rain;
    float reflection_limit;
    float grazing_loss;
    float2 sheet;
    float sheet_faces;
    float wet_roughness;
    float water_depth;
    char ae_pad3[4];
};
static_assert(sizeof(DrawMaterial) == 336, "DrawMaterial: std140");
static_assert(__builtin_offsetof(DrawMaterial, diffuse) == 0, "DrawMaterial.diffuse: std140");
static_assert(__builtin_offsetof(DrawMaterial, specular) == 16, "DrawMaterial.specular: std140");
static_assert(__builtin_offsetof(DrawMaterial, metallic) == 28, "DrawMaterial.metallic: std140");
static_assert(__builtin_offsetof(DrawMaterial, roughness) == 32, "DrawMaterial.roughness: std140");
static_assert(__builtin_offsetof(DrawMaterial, exposure) == 36, "DrawMaterial.exposure: std140");
static_assert(__builtin_offsetof(DrawMaterial, alpha) == 40, "DrawMaterial.alpha: std140");
static_assert(__builtin_offsetof(DrawMaterial, cutout) == 44, "DrawMaterial.cutout: std140");
static_assert(__builtin_offsetof(DrawMaterial, normal_strength) == 48, "DrawMaterial.normal_strength: std140");
static_assert(__builtin_offsetof(DrawMaterial, tile_breakup) == 52, "DrawMaterial.tile_breakup: std140");
static_assert(__builtin_offsetof(DrawMaterial, tile_rotation) == 56, "DrawMaterial.tile_rotation: std140");
static_assert(__builtin_offsetof(DrawMaterial, variation) == 60, "DrawMaterial.variation: std140");
static_assert(__builtin_offsetof(DrawMaterial, variation_scale) == 64, "DrawMaterial.variation_scale: std140");
static_assert(__builtin_offsetof(DrawMaterial, detail_scale) == 68, "DrawMaterial.detail_scale: std140");
static_assert(__builtin_offsetof(DrawMaterial, detail_strength) == 72, "DrawMaterial.detail_strength: std140");
static_assert(__builtin_offsetof(DrawMaterial, detail_fade) == 76, "DrawMaterial.detail_fade: std140");
static_assert(__builtin_offsetof(DrawMaterial, fire) == 80, "DrawMaterial.fire: std140");
static_assert(__builtin_offsetof(DrawMaterial, triplanar) == 84, "DrawMaterial.triplanar: std140");
static_assert(__builtin_offsetof(DrawMaterial, soft) == 88, "DrawMaterial.soft: std140");
static_assert(__builtin_offsetof(DrawMaterial, glitter) == 92, "DrawMaterial.glitter: std140");
static_assert(__builtin_offsetof(DrawMaterial, glitter_grains) == 96, "DrawMaterial.glitter_grains: std140");
static_assert(__builtin_offsetof(DrawMaterial, glitter_strength) == 100, "DrawMaterial.glitter_strength: std140");
static_assert(__builtin_offsetof(DrawMaterial, embers) == 104, "DrawMaterial.embers: std140");
static_assert(__builtin_offsetof(DrawMaterial, ember_cover) == 108, "DrawMaterial.ember_cover: std140");
static_assert(__builtin_offsetof(DrawMaterial, ember_glow) == 112, "DrawMaterial.ember_glow: std140");
static_assert(__builtin_offsetof(DrawMaterial, blend) == 116, "DrawMaterial.blend: std140");
static_assert(__builtin_offsetof(DrawMaterial, reflectivity) == 120, "DrawMaterial.reflectivity: std140");
static_assert(__builtin_offsetof(DrawMaterial, normal_map) == 124, "DrawMaterial.normal_map: std140");
static_assert(__builtin_offsetof(DrawMaterial, emissive) == 128, "DrawMaterial.emissive: std140");
static_assert(__builtin_offsetof(DrawMaterial, emissive_map) == 140, "DrawMaterial.emissive_map: std140");
static_assert(__builtin_offsetof(DrawMaterial, rough_metal_map) == 144, "DrawMaterial.rough_metal_map: std140");
static_assert(__builtin_offsetof(DrawMaterial, occlusion_map) == 148, "DrawMaterial.occlusion_map: std140");
static_assert(__builtin_offsetof(DrawMaterial, occlusion_strength) == 152, "DrawMaterial.occlusion_strength: std140");
static_assert(__builtin_offsetof(DrawMaterial, clearcoat) == 156, "DrawMaterial.clearcoat: std140");
static_assert(__builtin_offsetof(DrawMaterial, clearcoat_roughness) == 160, "DrawMaterial.clearcoat_roughness: std140");
static_assert(__builtin_offsetof(DrawMaterial, layers) == 164, "DrawMaterial.layers: std140");
static_assert(__builtin_offsetof(DrawMaterial, layer_scale) == 176, "DrawMaterial.layer_scale: std140");
static_assert(__builtin_offsetof(DrawMaterial, layer_roughness) == 192, "DrawMaterial.layer_roughness: std140");
static_assert(__builtin_offsetof(DrawMaterial, layer_blend) == 208, "DrawMaterial.layer_blend: std140");
static_assert(__builtin_offsetof(DrawMaterial, parallax) == 224, "DrawMaterial.parallax: std140");
static_assert(__builtin_offsetof(DrawMaterial, parallax_steps) == 240, "DrawMaterial.parallax_steps: std140");
static_assert(__builtin_offsetof(DrawMaterial, diffuse_transmission) == 256, "DrawMaterial.diffuse_transmission: std140");
static_assert(__builtin_offsetof(DrawMaterial, anisotropy) == 272, "DrawMaterial.anisotropy: std140");
static_assert(__builtin_offsetof(DrawMaterial, porosity) == 288, "DrawMaterial.porosity: std140");
static_assert(__builtin_offsetof(DrawMaterial, brush) == 292, "DrawMaterial.brush: std140");
static_assert(__builtin_offsetof(DrawMaterial, glass_ior) == 296, "DrawMaterial.glass_ior: std140");
static_assert(__builtin_offsetof(DrawMaterial, rain) == 300, "DrawMaterial.rain: std140");
static_assert(__builtin_offsetof(DrawMaterial, reflection_limit) == 304, "DrawMaterial.reflection_limit: std140");
static_assert(__builtin_offsetof(DrawMaterial, grazing_loss) == 308, "DrawMaterial.grazing_loss: std140");
static_assert(__builtin_offsetof(DrawMaterial, sheet) == 312, "DrawMaterial.sheet: std140");
static_assert(__builtin_offsetof(DrawMaterial, sheet_faces) == 320, "DrawMaterial.sheet_faces: std140");
static_assert(__builtin_offsetof(DrawMaterial, wet_roughness) == 324, "DrawMaterial.wet_roughness: std140");
static_assert(__builtin_offsetof(DrawMaterial, water_depth) == 328, "DrawMaterial.water_depth: std140");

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

struct Surface {
    int shadows;
    float shadow_intensity;
    float shadow_softness;
    int clearcoat;
    float clearcoat_roughness;
    float clearcoat_intensity;
    int sheen;
    char ae_pad0[4];
    packed_float3 sheen_colour;
    float sheen_roughness;
    int transmission;
    float transmission_factor;
    int multiple_scattering;
    int energy_conservation;
    int ibl;
    float ibl_intensity;
    int perlin;
    float noise_scale;
    int noise_octaves;
    float noise_intensity;
    int caustics;
    float caustics_intensity;
    float caustics_scale;
    float caustics_speed;
    float caustics_water_level;
    float caustics_depth;
};
static_assert(sizeof(Surface) == 112, "Surface: std140");
static_assert(__builtin_offsetof(Surface, shadows) == 0, "Surface.shadows: std140");
static_assert(__builtin_offsetof(Surface, shadow_intensity) == 4, "Surface.shadow_intensity: std140");
static_assert(__builtin_offsetof(Surface, shadow_softness) == 8, "Surface.shadow_softness: std140");
static_assert(__builtin_offsetof(Surface, clearcoat) == 12, "Surface.clearcoat: std140");
static_assert(__builtin_offsetof(Surface, clearcoat_roughness) == 16, "Surface.clearcoat_roughness: std140");
static_assert(__builtin_offsetof(Surface, clearcoat_intensity) == 20, "Surface.clearcoat_intensity: std140");
static_assert(__builtin_offsetof(Surface, sheen) == 24, "Surface.sheen: std140");
static_assert(__builtin_offsetof(Surface, sheen_colour) == 32, "Surface.sheen_colour: std140");
static_assert(__builtin_offsetof(Surface, sheen_roughness) == 44, "Surface.sheen_roughness: std140");
static_assert(__builtin_offsetof(Surface, transmission) == 48, "Surface.transmission: std140");
static_assert(__builtin_offsetof(Surface, transmission_factor) == 52, "Surface.transmission_factor: std140");
static_assert(__builtin_offsetof(Surface, multiple_scattering) == 56, "Surface.multiple_scattering: std140");
static_assert(__builtin_offsetof(Surface, energy_conservation) == 60, "Surface.energy_conservation: std140");
static_assert(__builtin_offsetof(Surface, ibl) == 64, "Surface.ibl: std140");
static_assert(__builtin_offsetof(Surface, ibl_intensity) == 68, "Surface.ibl_intensity: std140");
static_assert(__builtin_offsetof(Surface, perlin) == 72, "Surface.perlin: std140");
static_assert(__builtin_offsetof(Surface, noise_scale) == 76, "Surface.noise_scale: std140");
static_assert(__builtin_offsetof(Surface, noise_octaves) == 80, "Surface.noise_octaves: std140");
static_assert(__builtin_offsetof(Surface, noise_intensity) == 84, "Surface.noise_intensity: std140");
static_assert(__builtin_offsetof(Surface, caustics) == 88, "Surface.caustics: std140");
static_assert(__builtin_offsetof(Surface, caustics_intensity) == 92, "Surface.caustics_intensity: std140");
static_assert(__builtin_offsetof(Surface, caustics_scale) == 96, "Surface.caustics_scale: std140");
static_assert(__builtin_offsetof(Surface, caustics_speed) == 100, "Surface.caustics_speed: std140");
static_assert(__builtin_offsetof(Surface, caustics_water_level) == 104, "Surface.caustics_water_level: std140");
static_assert(__builtin_offsetof(Surface, caustics_depth) == 108, "Surface.caustics_depth: std140");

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

struct SmokeLight {
    float4 across;
    float4 up;
    float4 toward;
    float4 low[3];
};
static_assert(sizeof(SmokeLight) == 96, "SmokeLight: std140");
static_assert(__builtin_offsetof(SmokeLight, across) == 0, "SmokeLight.across: std140");
static_assert(__builtin_offsetof(SmokeLight, up) == 16, "SmokeLight.up: std140");
static_assert(__builtin_offsetof(SmokeLight, toward) == 32, "SmokeLight.toward: std140");
static_assert(__builtin_offsetof(SmokeLight, low) == 48, "SmokeLight.low: std140");

struct Draw {
    float4x4 model;
    float4x4 prev_model;
    float4x4 light_space;
    int instanced;
    int instance_colour;
    int points;
    int billboard;
    int flip_columns;
    int flip_rows;
    float lift;
    int skinned;
    int impostor;
    int apart;
    int pick;
    int vertex_colour;
    int sway_mode;
    char ae_pad0[12];
    float4 sway;
    int meadow;
    float streak_rest;
    int last_places;
    int shelter;
    float shelter_fall;
    float point_pixel;
    float lens_spread;
    float lens_focus;
    float4 streak;
    float4 drift_low;
    float4 drift_size;
    float4 drift_way;
    float4 meadow_field;
    float4 meadow_heights;
    float4 meadow_blade;
    float4 meadow_lod;
    float4 meadow_fade;
    float4 meadow_root;
    float4 meadow_tip;
};
static_assert(sizeof(Draw) == 480, "Draw: std140");
static_assert(__builtin_offsetof(Draw, model) == 0, "Draw.model: std140");
static_assert(__builtin_offsetof(Draw, prev_model) == 64, "Draw.prev_model: std140");
static_assert(__builtin_offsetof(Draw, light_space) == 128, "Draw.light_space: std140");
static_assert(__builtin_offsetof(Draw, instanced) == 192, "Draw.instanced: std140");
static_assert(__builtin_offsetof(Draw, instance_colour) == 196, "Draw.instance_colour: std140");
static_assert(__builtin_offsetof(Draw, points) == 200, "Draw.points: std140");
static_assert(__builtin_offsetof(Draw, billboard) == 204, "Draw.billboard: std140");
static_assert(__builtin_offsetof(Draw, flip_columns) == 208, "Draw.flip_columns: std140");
static_assert(__builtin_offsetof(Draw, flip_rows) == 212, "Draw.flip_rows: std140");
static_assert(__builtin_offsetof(Draw, lift) == 216, "Draw.lift: std140");
static_assert(__builtin_offsetof(Draw, skinned) == 220, "Draw.skinned: std140");
static_assert(__builtin_offsetof(Draw, impostor) == 224, "Draw.impostor: std140");
static_assert(__builtin_offsetof(Draw, apart) == 228, "Draw.apart: std140");
static_assert(__builtin_offsetof(Draw, pick) == 232, "Draw.pick: std140");
static_assert(__builtin_offsetof(Draw, vertex_colour) == 236, "Draw.vertex_colour: std140");
static_assert(__builtin_offsetof(Draw, sway_mode) == 240, "Draw.sway_mode: std140");
static_assert(__builtin_offsetof(Draw, sway) == 256, "Draw.sway: std140");
static_assert(__builtin_offsetof(Draw, meadow) == 272, "Draw.meadow: std140");
static_assert(__builtin_offsetof(Draw, streak_rest) == 276, "Draw.streak_rest: std140");
static_assert(__builtin_offsetof(Draw, last_places) == 280, "Draw.last_places: std140");
static_assert(__builtin_offsetof(Draw, shelter) == 284, "Draw.shelter: std140");
static_assert(__builtin_offsetof(Draw, shelter_fall) == 288, "Draw.shelter_fall: std140");
static_assert(__builtin_offsetof(Draw, point_pixel) == 292, "Draw.point_pixel: std140");
static_assert(__builtin_offsetof(Draw, lens_spread) == 296, "Draw.lens_spread: std140");
static_assert(__builtin_offsetof(Draw, lens_focus) == 300, "Draw.lens_focus: std140");
static_assert(__builtin_offsetof(Draw, streak) == 304, "Draw.streak: std140");
static_assert(__builtin_offsetof(Draw, drift_low) == 320, "Draw.drift_low: std140");
static_assert(__builtin_offsetof(Draw, drift_size) == 336, "Draw.drift_size: std140");
static_assert(__builtin_offsetof(Draw, drift_way) == 352, "Draw.drift_way: std140");
static_assert(__builtin_offsetof(Draw, meadow_field) == 368, "Draw.meadow_field: std140");
static_assert(__builtin_offsetof(Draw, meadow_heights) == 384, "Draw.meadow_heights: std140");
static_assert(__builtin_offsetof(Draw, meadow_blade) == 400, "Draw.meadow_blade: std140");
static_assert(__builtin_offsetof(Draw, meadow_lod) == 416, "Draw.meadow_lod: std140");
static_assert(__builtin_offsetof(Draw, meadow_fade) == 432, "Draw.meadow_fade: std140");
static_assert(__builtin_offsetof(Draw, meadow_root) == 448, "Draw.meadow_root: std140");
static_assert(__builtin_offsetof(Draw, meadow_tip) == 464, "Draw.meadow_tip: std140");

struct Probes {
    int on;
    char ae_pad0[12];
    float4 dims;
    float4 base[2];
    float4 spacing;
    float4 atlas;
};
static_assert(sizeof(Probes) == 96, "Probes: std140");
static_assert(__builtin_offsetof(Probes, on) == 0, "Probes.on: std140");
static_assert(__builtin_offsetof(Probes, dims) == 16, "Probes.dims: std140");
static_assert(__builtin_offsetof(Probes, base) == 32, "Probes.base: std140");
static_assert(__builtin_offsetof(Probes, spacing) == 64, "Probes.spacing: std140");
static_assert(__builtin_offsetof(Probes, atlas) == 80, "Probes.atlas: std140");

struct Weather {
    int fog;
    float fog_start;
    float fog_end;
    char ae_pad0[4];
    packed_float3 fog_radiance;
    float fog_intensity;
    float4 fog_height;
};
static_assert(sizeof(Weather) == 48, "Weather: std140");
static_assert(__builtin_offsetof(Weather, fog) == 0, "Weather.fog: std140");
static_assert(__builtin_offsetof(Weather, fog_start) == 4, "Weather.fog_start: std140");
static_assert(__builtin_offsetof(Weather, fog_end) == 8, "Weather.fog_end: std140");
static_assert(__builtin_offsetof(Weather, fog_radiance) == 16, "Weather.fog_radiance: std140");
static_assert(__builtin_offsetof(Weather, fog_intensity) == 28, "Weather.fog_intensity: std140");
static_assert(__builtin_offsetof(Weather, fog_height) == 32, "Weather.fog_height: std140");

struct Damage {
    int on;
    char ae_pad0[12];
    float4 colours[4];
    float4 rect;
    float clamp;
    char ae_pad1[12];
};
static_assert(sizeof(Damage) == 112, "Damage: std140");
static_assert(__builtin_offsetof(Damage, on) == 0, "Damage.on: std140");
static_assert(__builtin_offsetof(Damage, colours) == 16, "Damage.colours: std140");
static_assert(__builtin_offsetof(Damage, rect) == 80, "Damage.rect: std140");
static_assert(__builtin_offsetof(Damage, clamp) == 96, "Damage.clamp: std140");

struct Reflections {
    int count;
    float reach;
    float rough_limit;
    int lamp_limit;
    float4 at[8];
    float4 low[8];
    float4 high[8];
    float4 air_low;
    float4 air_cell;
    float4 air_colour;
};
static_assert(sizeof(Reflections) == 448, "Reflections: std140");
static_assert(__builtin_offsetof(Reflections, count) == 0, "Reflections.count: std140");
static_assert(__builtin_offsetof(Reflections, reach) == 4, "Reflections.reach: std140");
static_assert(__builtin_offsetof(Reflections, rough_limit) == 8, "Reflections.rough_limit: std140");
static_assert(__builtin_offsetof(Reflections, lamp_limit) == 12, "Reflections.lamp_limit: std140");
static_assert(__builtin_offsetof(Reflections, at) == 16, "Reflections.at: std140");
static_assert(__builtin_offsetof(Reflections, low) == 144, "Reflections.low: std140");
static_assert(__builtin_offsetof(Reflections, high) == 272, "Reflections.high: std140");
static_assert(__builtin_offsetof(Reflections, air_low) == 400, "Reflections.air_low: std140");
static_assert(__builtin_offsetof(Reflections, air_cell) == 416, "Reflections.air_cell: std140");
static_assert(__builtin_offsetof(Reflections, air_colour) == 432, "Reflections.air_colour: std140");

struct DrawBlock {
    Draw draw;
    DrawMaterial material;
    Surface shading;
    Cut cut;
    Wounds wounds;
    Damage damage;
};
static_assert(sizeof(DrawBlock) == 2800, "DrawBlock: std140");
static_assert(__builtin_offsetof(DrawBlock, draw) == 0, "DrawBlock.draw: std140");
static_assert(__builtin_offsetof(DrawBlock, material) == 480, "DrawBlock.material: std140");
static_assert(__builtin_offsetof(DrawBlock, shading) == 816, "DrawBlock.shading: std140");
static_assert(__builtin_offsetof(DrawBlock, cut) == 928, "DrawBlock.cut: std140");
static_assert(__builtin_offsetof(DrawBlock, wounds) == 1056, "DrawBlock.wounds: std140");
static_assert(__builtin_offsetof(DrawBlock, damage) == 2688, "DrawBlock.damage: std140");

struct CameraBlock {
    Eye eye;
    ShadowCascades cascades;
    Grid grid;
    Probes probes;
    Reflections reflections;
    SmokeLight smoke;
};
static_assert(sizeof(CameraBlock) == 1376, "CameraBlock: std140");
static_assert(__builtin_offsetof(CameraBlock, eye) == 0, "CameraBlock.eye: std140");
static_assert(__builtin_offsetof(CameraBlock, cascades) == 288, "CameraBlock.cascades: std140");
static_assert(__builtin_offsetof(CameraBlock, grid) == 608, "CameraBlock.grid: std140");
static_assert(__builtin_offsetof(CameraBlock, probes) == 736, "CameraBlock.probes: std140");
static_assert(__builtin_offsetof(CameraBlock, reflections) == 832, "CameraBlock.reflections: std140");
static_assert(__builtin_offsetof(CameraBlock, smoke) == 1280, "CameraBlock.smoke: std140");

struct WorldBlock {
    WorldState world;
    Weather weather;
};
static_assert(sizeof(WorldBlock) == 1712, "WorldBlock: std140");
static_assert(__builtin_offsetof(WorldBlock, world) == 0, "WorldBlock.world: std140");
static_assert(__builtin_offsetof(WorldBlock, weather) == 1664, "WorldBlock.weather: std140");

struct SmokePuff {
    float3 seen;
    float3 view;
    float square;
    float dense;
};

struct ClusterLamp {
    WorldLight light;
    float reach;
    int slot;
    float skip_ray;
};

struct Probed {
    float3 irradiance;
    float3 reflected;
    float overhead;
    float total;
};

struct Parallax {
    float2 uv;
    float height;
    float2 slope;
};

struct Tri {
    float3 weights;
    float2 x;
    float2 y;
    float2 z;
};

struct Hex {
    float2 uv0;
    float2 uv1;
    float2 uv2;
    float2x2 turn0;
    float2x2 turn1;
    float2x2 turn2;
    float2 dx;
    float2 dy;
    float3 weights;
};

struct Ground {
    float4 colour;
    float3 normal;
    float rough;
    float variance;
    float height;
    float4 shares;
};

struct TriGrad {
    float2 xdx;
    float2 xdy;
    float2 ydx;
    float2 ydy;
    float2 zdx;
    float2 zdy;
};

struct HexColour {
    float4 colour;
    float3 weights;
};

struct Frame {
    float3 tangent;
    float3 bitangent;
    float3 normal;
};

struct MappedNormal {
    float3 normal;
    float variance;
};

struct Laid {
    float share;
    float3 colour;
    float3 normal;
    float rough;
    float metal_;
    float variance;
};

struct DecalSurface {
    float3 albedo;
    float3 normal;
    float rough;
};

struct OnGlass {
    float3 normal;
    float2 off;
    float steep;
    float pixel;
    float3 u_way;
    float3 v_way;
    float cover;
    float3 face;
    float veil;
    float dirt;
    float3 dust;
};

struct OnSheet {
    float veil;
    float thick;
    float3 dust;
};

struct DropHere {
    float2 off;
    float radius;
    float steep;
    float share;
};

struct Grain {
    float3 along;
    float strength;
};

struct DirectLight {
    float3 lit;
    float3 through;
};

struct Lobe {
    float3 n;
    float3 v;
    float rough;
    float f0;
    float f90;
    float share;
    int first;
    int count;
};

struct BoxSeen {
    float cover;
    float into;
    float outof;
};

struct AirSeen {
    float left;
    float at;
};

struct Mirrored {
    float4 light;
    float far;
};

struct SkyProbed {
    float3 light;
    float3 around;
    float over;
    float laid;
    float3 reflected;
};

struct HookSurface {
    float3 albedo;
    float3 normal;
    float rough;
    float metal_;
    float occlusion;
    float3 emissive;
    float alpha;
    float3 position;
    float2 uv;
    float3 colour;
    float3 eye;
    float time;
    float4 data;
};

struct HookShadow {
    float3 position;
    float3 face;
    float3 moved;
    float3 normal;
    float4 data;
};

struct HookWater {
    float depth;
    float2 uv;
    float alpha;
    float4 data;
};

struct ae_lit_rq_in {
    float4 ae_frag_coord [[position]];
    float2 fragTexCoord [[user(locn0)]];
    float3 Normal [[user(locn1)]];
    float3 FragPos [[user(locn2)]];
    float3 InstanceColor [[user(locn3)]];
    float Occlusion [[user(locn5)]];
    float4 ClipNow [[user(locn6)]];
    float4 ClipPrev [[user(locn7)]];
    float3 BindPos [[user(locn8)]];
    float ClipLimb [[user(locn9)]];
    float2 MaskUV [[user(locn10)]];
    float ParticleAlpha [[user(locn11)]];
    float3 FlipNext [[user(locn12)]];
    float4 Splat [[user(locn13)]];
    float4 HookData [[user(locn14)]];
};

struct ae_lit_rq_frag_out {
    float4 out_colour [[color(0)]];
    float4 out_velocity [[color(1)]];
};

static float3 ae3d_shaders_lit_wound_unturn(float4 q, float3 v) {
    float3 u = -q.xyz;
    float3 t = cross(u, v) * 2.0;
    return v + t * q.w + cross(u, t);
}

static float ae3d_shaders_lit_wound_depth(float3 p, constant Wounds& wounds) {
    float best = 2.0;
    for (int i = 0; i < 32; i += 1) {
        if (i >= wounds.count) {
            break;
        }
        if (wounds.data[i * 3].w > 0.5) {
            continue;
        }
        float3 r = max(wounds.data[i * 3 + 1].xyz, float3(0.0001));
        float3 local = ae3d_shaders_lit_wound_unturn(wounds.data[i * 3 + 2], p - wounds.data[i * 3].xyz) / r;
        best = min(best, length(local));
    }
    return best;
}

static bool ae3d_shaders_lit_left_out(bool gone) {
    if (((gone ? 0.0 : 1.0) + abs(dfdx(gone ? 0.0 : 1.0)) + abs(dfdy((gone ? 0.0 : 1.0) + abs(dfdx(gone ? 0.0 : 1.0)))) == 0.0)) {
        discard_fragment();
    }
    if (gone) {
        discard_fragment();
    }
    return gone;
}

static float ae3d_shaders_lit_clip_hash(float3 p_in) {
    float3 p0 = fract(p_in * 0.3183099 + float3(0.71, 0.113, 0.419));
    float3 p = p0 * 17.0;
    return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

static float ae3d_shaders_lit_clip_value_noise(float3 p) {
    float3 i = floor(p);
    float3 f0 = fract(p);
    float3 f = f0 * f0 * (float3(3.0) - f0 * 2.0);
    return mix(mix(mix(ae3d_shaders_lit_clip_hash(i + float3(0.0, 0.0, 0.0)), ae3d_shaders_lit_clip_hash(i + float3(1.0, 0.0, 0.0)), f.x), mix(ae3d_shaders_lit_clip_hash(i + float3(0.0, 1.0, 0.0)), ae3d_shaders_lit_clip_hash(i + float3(1.0, 1.0, 0.0)), f.x), f.y), mix(mix(ae3d_shaders_lit_clip_hash(i + float3(0.0, 0.0, 1.0)), ae3d_shaders_lit_clip_hash(i + float3(1.0, 0.0, 1.0)), f.x), mix(ae3d_shaders_lit_clip_hash(i + float3(0.0, 1.0, 1.0)), ae3d_shaders_lit_clip_hash(i + float3(1.0, 1.0, 1.0)), f.x), f.y), f.z);
}

static bool ae3d_shaders_lit_clipped_away(float3 bind_pos, constant Cut& cut, float ClipLimb) {
    if (cut.on == 0) {
        return false;
    }
    bool on_limb = ClipLimb >= 0.5;
    if (cut.detached != 0 && !on_limb) {
        return true;
    }
    if (!on_limb) {
        return false;
    }
    float side0 = dot(cut.plane.xyz, bind_pos) - cut.plane.w;
    float side = side0;
    if (cut.noise > 0.0) {
        side = side0 + cut.noise * (ae3d_shaders_lit_clip_value_noise(bind_pos * cut.noise_scale) * 2.0 - 1.0);
    }
    return side > 0.0;
}

static bool ae3d_shaders_lit_faded_out(float2 pixel, constant Cut& cut) {
    if (cut.fade <= 0.0) {
        return false;
    }
    float grain = fract(52.9829189 * fract(0.06711056 * pixel.x + 0.00583715 * pixel.y));
    return fract(grain + cut.fade_turn) < cut.fade;
}

static bool ae3d_shaders_lit_sectioned_away(float3 FragPos, constant Cut& cut) {
    if (cut.section_on == 0) {
        return false;
    }
    return dot(cut.section_plane.xyz, FragPos) > cut.section_plane.w;
}

static float2 ae3d_shaders_lit_velocity(float4 now, float4 prev, float2 nudge) {
    if (now.w <= 0.0 || prev.w <= 0.0) {
        return float2(0.0);
    }
    float2 uv_now = now.xy / now.w * 0.5 + float2(0.5) - nudge;
    float2 uv_prev = prev.xy / prev.w * 0.5 + float2(0.5);
    return uv_now - uv_prev;
}

static bool ae3d_shaders_lit_blended() {
    return true;
}

static HookSurface ae3d_shaders_lit_surface_hook(HookSurface s) {
    return s;
}

static float2 ae3d_shaders_lit_quad_cell(float4 ae_frag_coord) {
    float2 at = ae_frag_coord.xy;
    return float2(at.x / max(abs(dfdx(at.x)), 1.0), at.y / max(abs(dfdy(at.y)), 1.0));
}

static float ae3d_shaders_lit_quad_mean(float x, float4 ae_frag_coord) {
    float2 at = ae3d_shaders_lit_quad_cell(ae_frag_coord);
    float2 toward = float2(0.5) - (floor(at) - floor(at * 0.5) * 2.0);
    float across = x + dfdx(x) * toward.x;
    return across + dfdy(across) * toward.y;
}

static bool ae3d_shaders_depth_camera_behind(float d, float surface, float tolerance) {
    if ((0.0) == 0.0) {
        return d < surface - tolerance;
    }
    return d > surface + tolerance;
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

static float3 ae3d_shaders_lit_surface_step(float2 at, float2 way, float d, float3 behind, constant Eye& eye, texture2d<float> scene_depth, sampler ae_smp_scene_depth) {
    float side = 1.0;
    float ahead = scene_depth.sample(ae_smp_scene_depth, ((at + way) / eye.screen_size)).x - d;
    float slope = ahead;
    float back = scene_depth.sample(ae_smp_scene_depth, ((at - way) / eye.screen_size)).x - d;
    if (abs(back) < abs(slope)) {
        side = 0.0 - 1.0;
        slope = back;
    }
    float beyond = scene_depth.sample(ae_smp_scene_depth, ((at + way * (side * 2.0)) / eye.screen_size)).x - d;
    if (abs(beyond - slope * 2.0) > abs(slope) * 0.5) {
        side = 0.0 - side;
        slope = ahead + back - slope;
        beyond = scene_depth.sample(ae_smp_scene_depth, ((at + way * (side * 2.0)) / eye.screen_size)).x - d;
        if (abs(beyond - slope * 2.0) > abs(slope) * 0.5) {
            slope = 0.0;
        }
    }
    float4 next = ae3d_shaders_depth_camera_unproject((at + way * side) / eye.screen_size, d + slope, eye);
    return (next.xyz / next.w - behind) * side;
}

static float ae3d_shaders_lit_soft_fade(constant DrawMaterial& material, constant Eye& eye, texture2d<float> scene_depth, sampler ae_smp_scene_depth, float3 FragPos, float4 ae_frag_coord) {
    if (material.soft <= 0.0 || eye.depth_on != 1) {
        return 1.0;
    }
    float2 at = ae_frag_coord.xy;
    float2 middle = at;
    float d = scene_depth.sample(ae_smp_scene_depth, (at / eye.screen_size)).x;
    float2 half_block = (float2(clamp(abs(dfdx(at.x)), 1.0, 4.0), clamp(abs(dfdy(at.y)), 1.0, 4.0)) - float2(1.0)) * 0.5;
    if (half_block.x + half_block.y > 0.0) {
        for (int i = 0; i < 4; i += 1) {
            float2 corner = middle + half_block * float2(float((i & 1)) * 2.0 - 1.0, float((i >> 1)) * 2.0 - 1.0);
            float depth = scene_depth.sample(ae_smp_scene_depth, (corner / eye.screen_size)).x;
            if (i == 0 || ae3d_shaders_depth_camera_behind(depth, d, 0.0)) {
                d = depth;
                at = corner;
            }
        }
    }
    if (ae3d_shaders_depth_camera_sky(d)) {
        return 1.0;
    }
    float4 world = ae3d_shaders_depth_camera_unproject(at / eye.screen_size, d, eye);
    float3 behind = world.xyz / world.w;
    float gap = distance(eye.position, behind) - distance(eye.position, FragPos);
    if (gap < 0.0) {
        for (int i = 0; i < 4; i += 1) {
            float2 corner = middle + (half_block + float2(1.0)) * float2(float((i & 1)) * 2.0 - 1.0, float((i >> 1)) * 2.0 - 1.0);
            float depth = scene_depth.sample(ae_smp_scene_depth, (corner / eye.screen_size)).x;
            if (ae3d_shaders_depth_camera_behind(depth, d, 0.0)) {
                d = depth;
                at = corner;
            }
        }
        if (ae3d_shaders_depth_camera_sky(d)) {
            return 1.0;
        }
        world = ae3d_shaders_depth_camera_unproject(at / eye.screen_size, d, eye);
        behind = world.xyz / world.w;
        gap = distance(eye.position, behind) - distance(eye.position, FragPos);
    }
    if (gap >= material.soft * 8.0 && gap > 100.0) {
        return 1.0;
    }
    float3 across = cross(ae3d_shaders_lit_surface_step(at, float2(1.0, 0.0), d, behind, eye, scene_depth, ae_smp_scene_depth), ae3d_shaders_lit_surface_step(at, float2(0.0, 1.0), d, behind, eye, scene_depth, ae_smp_scene_depth));
    float size = dot(across, across);
    if (size <= 0.0) {
        return clamp(gap / material.soft, 0.0, 1.0);
    }
    float3 to_foot = across * (dot(behind - FragPos, across) / size);
    float out_ = sqrt(dot(to_foot, to_foot));
    if (out_ * 3.0 >= min(gap, material.soft)) {
        return clamp(gap / material.soft, 0.0, 1.0);
    }
    float4 right = ae3d_shaders_depth_camera_unproject((at + float2(1.0, 0.0)) / eye.screen_size, d, eye);
    float4 up = ae3d_shaders_depth_camera_unproject((at + float2(0.0, 1.0)) / eye.screen_size, d, eye);
    float3 pixel_x = right.xyz / right.w - behind;
    float3 pixel_y = up.xyz / up.w - behind;
    float3 facing = cross(pixel_x, pixel_y);
    float3 foot = FragPos + to_foot - eye.position;
    float share = dot(foot, facing) / dot(behind - eye.position, facing);
    if (share > 0.0) {
        float3 off = foot / share - (behind - eye.position);
        float2 there = at + float2(dot(off, pixel_x) / dot(pixel_x, pixel_x), dot(off, pixel_y) / dot(pixel_y, pixel_y));
        if (there.x > 0.0 && there.y > 0.0 && there.x < eye.screen_size.x && there.y < eye.screen_size.y) {
            there = floor(there) + float2(0.5);
            d = scene_depth.sample(ae_smp_scene_depth, (there / eye.screen_size)).x;
            if (ae3d_shaders_depth_camera_sky(d)) {
                return clamp(gap / material.soft, 0.0, 1.0);
            }
            float4 seen = ae3d_shaders_depth_camera_unproject(there / eye.screen_size, d, eye);
            float3 ray = seen.xyz / seen.w - eye.position;
            share = dot(behind - eye.position, across) / dot(ray, across);
            if (share < 1.0) {
                out_ = distance(foot + eye.position + ray * (1.0 - max(share, 0.0)), FragPos);
            }
        }
    }
    return clamp(min(gap, out_ * 3.0) / material.soft, 0.0, 1.0);
}

static float4 ae3d_shaders_lit_of_most(float2 v, float cover) {
    return float4(float3(v.x, v.y, 0.0), cover > 0.5 ? 1.0 : 0.0);
}

static float ae3d_shaders_lit_cascade_lit(int c, float3 surface, float3 to_light, float slope, float3 frag_pos, constant ShadowCascades& cascades, texture2d<float> shadow_map, sampler ae_smp_shadow_map, constant Surface& shading) {
    float texel_metres = cascades.texel_world[c];
    float radius = max(shading.shadow_softness, 1.0);
    float3 off = surface * texel_metres * (1.0 + slope) + to_light * texel_metres * radius;
    float4 light_space = (cascades.matrices[c] * float4(frag_pos + off, 1.0));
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

static float ae3d_shaders_lit_shadow_factor(float3 normal, float3 frag_pos, constant WorldState& world, constant Eye& eye, constant ShadowCascades& cascades, constant Surface& shading, texture2d<float> shadow_map, sampler ae_smp_shadow_map) {
    float3 surface = normalize(normal);
    float3 to_light = normalize(-world.shadow_direction);
    float facing = max(dot(surface, to_light), 0.0);
    float slope = min(sqrt(1.0 - facing * facing) / max(facing, 0.02), 32.0);
    float depth = dot(eye.depth_plane.xyz, frag_pos) + eye.depth_plane.w;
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
    float lit = ae3d_shaders_lit_cascade_lit(c, surface, to_light, slope, frag_pos, cascades, shadow_map, ae_smp_shadow_map, shading);
    if (c + 1 < cascades.count) {
        float start = c == 0 ? 0.0 : cascades.splits[(c - 1)];
        float band = (cascades.splits[c] - start) * 0.1;
        float into = (cascades.splits[c] - depth) / max(band, 0.0001);
        if (into < 1.0) {
            lit = mix(ae3d_shaders_lit_cascade_lit(c + 1, surface, to_light, slope, frag_pos, cascades, shadow_map, ae_smp_shadow_map, shading), lit, into);
        }
    }
    return mix(shading.shadow_intensity, 1.0, lit);
}

static float ae3d_shaders_lit_lamp_distance(float depth, float near, float far) {
    return near * far / (far - depth * (far - near));
}

static float ae3d_shaders_lit_lamp_shadow(int slot, float3 surface, float3 frag_pos, constant Grid& grid, const device float4* cluster_lights, texture2d<float> lamp_shadow_map, sampler ae_smp_lamp_shadow_map, constant Surface& shading) {
    int base = grid.lamp_base + slot * 26;
    float4 head = cluster_lights[base];
    float4 more = cluster_lights[(base + 1)];
    float3 v = frag_pos - head.xyz;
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
    float4 light_space = (face_matrix * float4(frag_pos + surface * texel_world * (1.0 + slope), 1.0));
    float3 projected = light_space.xyz / light_space.w;
    float2 pxy = clamp(projected.xy * 0.5 + float2(0.5), float2(0.0), float2(1.0));
    float mine = ae3d_shaders_lit_lamp_distance(projected.z, near, far);
    int tile = slot * 6 + face;
    float share = 1.0 / 8.0;
    float2 origin = float2(float((tile % 8)), float((tile / 8))) * share;
    float2 texel = float2(1.0) / float2(float(lamp_shadow_map.get_width()), float(lamp_shadow_map.get_height()));
    float radius = max(shading.shadow_softness, 1.0);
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
    return mix(1.0, mix(shading.shadow_intensity, 1.0, lit / 9.0), strength);
}

static bool ae3d_shaders_lit_quad_first(float4 ae_frag_coord) {
    float2 at = floor(ae3d_shaders_lit_quad_cell(ae_frag_coord));
    float2 half_at = floor(at * 0.5) * 2.0;
    return at.x == half_at.x && at.y == half_at.y;
}

static bool ae3d_shaders_lit_cut_through(int instance, int triangle, float2 bary, const device float4* cuts) {
    float4 entry = cuts[instance];
    if (entry.x < 0.0) {
        return false;
    }
    int at = int(entry.x) + triangle * 2;
    float4 a = cuts[at];
    float4 b = cuts[(at + 1)];
    if (b.w <= 0.0) {
        return false;
    }
    float w0 = 1.0 - bary.x - bary.y;
    float2 uv = float2(a.x, a.y) * w0 + float2(a.z, a.w) * bary.x + float2(b.x, b.y) * bary.y;
    int size = int(b.w);
    int width = size >> 12;
    int height = size & 4095;
    int x = clamp(int(floor(fract(uv.x) * float(width))), 0, width - 1);
    int y = clamp(int(floor(fract(uv.y) * float(height))), 0, height - 1);
    int texel = y * width + x;
    int word = texel >> 4;
    float4 v = cuts[(int(entry.y) + int(b.z) + (word >> 2))];
    int lane = int(v[(word & 3)]);
    return (lane >> (texel & 15) & 1) == 0;
}

static bool ae3d_shaders_lit_ray_hit(float3 origin, float near, float3 direction, float far, instance_acceleration_structure scene, const device float4* cuts) {
    intersection_query<triangle_data, instancing> q;
    q.reset(ray(origin, direction, near, far), scene, uint(1), ae_ray_params(4));
    while (q.next()) {
        if ((q.get_candidate_intersection_type() == intersection_type::triangle)) {
            if (!ae3d_shaders_lit_cut_through(int(q.get_candidate_user_instance_id()), int(q.get_candidate_primitive_id()), q.get_candidate_triangle_barycentric_coord(), cuts)) {
                q.commit_triangle_intersection();
            }
        }
    }
    return (q.get_committed_intersection_type() != intersection_type::none);
}

static bool ae3d_shaders_lit_ray_blocked_to(float3 origin, float3 direction, float far, instance_acceleration_structure scene, const device float4* cuts) {
    return ae3d_shaders_lit_ray_hit(origin, 0.01, direction, far, scene, cuts);
}

static bool ae3d_shaders_lit_ray_blocked(float3 origin, float3 direction, instance_acceleration_structure scene, const device float4* cuts) {
    return ae3d_shaders_lit_ray_blocked_to(origin, direction, 500.0, scene, cuts);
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

static float ae3d_shaders_lit_ground_cloud_shadow(float3 world_pos, float2 drift, constant WorldState& world) {
    if (world.cloud_shadow.x <= 0.0 || world.cloud_sun.y <= 0.05) {
        return 1.0;
    }
    float3 sun = normalize(world.cloud_sun);
    float2 at = world_pos.xz - sun.xz * (world_pos.y / sun.y);
    float2 uv = (at - drift) / world.cloud_shadow.x;
    float n = ae3d_shaders_lit_cloud_noise2(uv, 4096.0, 61.0) * 0.6 + ae3d_shaders_lit_cloud_noise2(uv * 2.0, 8192.0, 62.0) * 0.3 + ae3d_shaders_lit_cloud_noise2(uv * 4.0, 16384.0, 63.0) * 0.1;
    float edge = 1.0 - world.cloud_shadow.y;
    float soft = max(world.cloud_shadow.z, 0.01) * 0.5;
    return 1.0 - world.cloud_shadow.w * smoothstep(edge - soft, edge + soft, n);
}

static float ae3d_shaders_lit_cloud_coverage_from(float2 weather, float cover) {
    float threshold = 1.0 - cover * (0.45 + 1.1 * weather.y);
    return smoothstep(threshold, threshold + 0.5, weather.x) * 0.9;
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

static float ae3d_shaders_lit_cloud_coverage(float2 at, float cover, float2 drift) {
    return ae3d_shaders_lit_cloud_coverage_from(ae3d_shaders_lit_cloud_weather_at(ae3d_shaders_lit_cloud_weather_uv(at, drift)), cover);
}

static float ae3d_shaders_lit_cloud_shadow(float3 world_pos, float2 drift, constant WorldState& world) {
    if (world.cloud_cover <= 0.0 || world.cloud_sun.y <= 0.05) {
        return 1.0;
    }
    float3 sun = normalize(world.cloud_sun);
    float up = (1400.0 + (2600.0 - 1400.0) * 0.35 - world_pos.y) / max(sun.y, 0.05);
    float2 at = world_pos.xz + sun.xz * up;
    return 1.0 - 0.65 * ae3d_shaders_lit_cloud_coverage(at, world.cloud_cover, drift);
}

static SmokePuff ae3d_shaders_lit_smoke_puff(float4 ball, float cover, float3 FragPos, constant Eye& eye) {
    float3 view = normalize(FragPos - eye.position);
    float3 beside = FragPos - ball.xyz;
    float square = ball.w * ball.w;
    float chord = sqrt(max(square - dot(beside, beside), 0.0));
    float thick = -log(1.0 - min(cover, 0.98));
    return SmokePuff{beside + view * (chord * (2.0 / (2.0 + thick) - 1.0)), view, square, thick / max(2.0 * chord, max(0.6 * ball.w, 0.000001))};
}

static float ae3d_shaders_lit_smoke_rise(float4 ball, float cover, float3 FragPos, constant Eye& eye) {
    if (ball.w <= 0.0) {
        return 0.0;
    }
    float3 beside = (FragPos - ball.xyz) / ball.w;
    float3 out_ = beside - normalize(FragPos - eye.position) * sqrt(max(1.0 - dot(beside, beside), 0.0));
    return 0.5 * clamp(cover, 0.0, 1.0) * clamp(out_.y, -1.0, 1.0);
}

static float ae3d_shaders_lit_smoke_cell(int level_, float3 cell, const device float4* smoke_light) {
    float3 kept = clamp(cell, float3(0.0), float3(62.999));
    float3 low = floor(kept);
    float3 part = kept - low;
    int at = level_ * 262144 + (int(low.z) * 64 + int(low.y)) * 64 + int(low.x);
    float4 pair = mix(smoke_light[at], smoke_light[(at + 64)], part.y);
    return mix(mix(pair.x, pair.y, part.x), mix(pair.z, pair.w, part.x), part.z);
}

static float3 ae3d_shaders_lit_smoke_over(float3 p, float radius, float edge, constant SmokeLight& smoke, const device float4* smoke_light) {
    float3 place = float3(dot(p, smoke.across.xyz), dot(p, smoke.up.xyz), dot(p, smoke.toward.xyz));
    float3 depth = float3(0.0);
    float left = 1.0;
    for (int level_ = 0; level_ < 3; level_ += 1) {
        float side = smoke.low[level_].w;
        float3 cell = (place - smoke.low[level_].xyz) / side - float3(0.5);
        float within = min(min(min(cell.x, cell.y), cell.z), 63.0 - max(max(cell.x, cell.y), cell.z));
        if (within <= 0.0) {
            continue;
        }
        float share = left * min(within / 6.0, 1.0);
        float whole = radius > 0.0 ? ae3d_shaders_lit_smoke_cell(level_, float3(cell.x, cell.y, 0.0), smoke_light) : 0.0;
        float beyond = edge / side + max(1.5 - radius / side, 0.0);
        float front = radius > 0.0 ? ae3d_shaders_lit_smoke_cell(level_, float3(cell.x, cell.y, cell.z + beyond), smoke_light) : 0.0;
        depth = depth + share * float3(ae3d_shaders_lit_smoke_cell(level_, cell, smoke_light), whole, front);
        left = left - share;
        if (left <= 0.0) {
            break;
        }
    }
    return depth;
}

static float2 ae3d_shaders_lit_smoke_edges(SmokePuff puff, float3 toward) {
    float ahead = dot(puff.seen, toward);
    float half_ = sqrt(max(ahead * ahead - dot(puff.seen, puff.seen) + puff.square, 0.0));
    return float2(half_ - ahead, half_ + ahead);
}

static float ae3d_shaders_lit_phase_of(float g, float along) {
    float d = 1.0 + g * g - 2.0 * g * along;
    return (1.0 - g * g) / (d * sqrt(d));
}

static float ae3d_shaders_lit_smoke_sent(float depth, float whole, float along) {
    float once = 0.7 * ae3d_shaders_lit_phase_of(0.5, along) + 0.3 * ae3d_shaders_lit_phase_of(-0.3, along);
    float again = 0.7 * ae3d_shaders_lit_phase_of(0.25, along) + 0.3 * ae3d_shaders_lit_phase_of(-0.15, along);
    float often = 1.9 * whole * max(whole + 1.2 - depth, 0.0) / ((whole + 1.2) * (whole + 2.4));
    return 0.5 * (once * exp(-depth) + again * often);
}

static float ae3d_shaders_lit_smoke_lit(float4 ball, SmokePuff puff, float3 sun, float3 FragPos, constant SmokeLight& smoke, const device float4* smoke_light) {
    if (ball.w <= 0.0) {
        return exp(-ae3d_shaders_lit_smoke_over(FragPos, 0.0, 0.0, smoke, smoke_light).x);
    }
    float2 edges = ae3d_shaders_lit_smoke_edges(puff, sun);
    float2 own = edges * puff.dense;
    float3 column = ae3d_shaders_lit_smoke_over(ball.xyz + puff.seen, ball.w, edges.x, smoke, smoke_light);
    float front = own.x + column.z;
    float whole = max(column.y, front + own.y);
    float depth = max(front, min(column.x, whole - own.y));
    return ae3d_shaders_lit_smoke_sent(depth, whole, dot(puff.view, sun));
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

static float3 ae3d_shaders_lit_scattered_light(WorldLight l, float3 p) {
    float reaches = 1.0;
    if (l.kind != 1) {
        float3 away = p - l.position;
        float dist = length(away);
        reaches = 1.0 / (l.constant_ + l.linear * dist + l.quadratic * dist * dist);
        if (l.kind == 2) {
            reaches = reaches * smoothstep(l.cos_outer, l.cos_inner, dot(away / max(dist, 0.0001), normalize(l.direction)));
        }
    }
    return l.colour * ae3d_shaders_lit_kelvin_to_rgb(l.temperature) * (l.intensity * reaches * (0.5 / 3.14159265359));
}

static float ae3d_shaders_lit_smoke_by_lamp(SmokePuff puff, WorldLight l, float3 FragPos) {
    float3 toward = normalize(l.kind == 1 ? l.direction : l.position - FragPos);
    float2 edges = ae3d_shaders_lit_smoke_edges(puff, toward) * puff.dense;
    return ae3d_shaders_lit_smoke_sent(edges.x, edges.x + edges.y, dot(puff.view, toward));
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

static float3 ae3d_shaders_lit_sky_all_round(texture2d<float> sky_irradiance, sampler ae_smp_sky_irradiance) {
    return (sky_irradiance.sample(ae_smp_sky_irradiance, ae3d_shaders_lit_oct_uv(float3(0.57735027, 0.57735027, 0.57735027), 16.0), level(0.0)).rgb + sky_irradiance.sample(ae_smp_sky_irradiance, ae3d_shaders_lit_oct_uv(float3(0.57735027, -0.57735027, -0.57735027), 16.0), level(0.0)).rgb + sky_irradiance.sample(ae_smp_sky_irradiance, ae3d_shaders_lit_oct_uv(float3(-0.57735027, 0.57735027, -0.57735027), 16.0), level(0.0)).rgb + sky_irradiance.sample(ae_smp_sky_irradiance, ae3d_shaders_lit_oct_uv(float3(-0.57735027, -0.57735027, 0.57735027), 16.0), level(0.0)).rgb) * 0.25;
}

static float3 ae3d_shaders_lit_ddgi_grid(int c, float3 p, constant Probes& probes) {
    return p / probes.spacing[c] - probes.base[c].xyz - float3(0.5);
}

static float ae3d_shaders_lit_ddgi_inside(int c, float3 p, constant Probes& probes) {
    float3 grid_pos = ae3d_shaders_lit_ddgi_grid(c, p, probes);
    float3 edge = min(grid_pos, probes.dims.xyz - float3(1.0) - grid_pos);
    return min(edge.x, min(edge.y, edge.z));
}

static int ae3d_shaders_lit_ddgi_wrap(int v, int d) {
    return v - d * int(floor(float(v) / float(d)));
}

static float2 ae3d_shaders_lit_ddgi_facing(float3 n) {
    return ae3d_shaders_lit_oct_encode(n) * 0.5 + float2(0.5);
}

static bool ae3d_shaders_lit_ddgi_on(int c, int gx, int gy, int gz, int index, constant Probes& probes, const device float4* ddgi_state) {
    float4 stamp = ddgi_state[(index * 2 + 1)];
    float4 b = probes.base[c];
    return abs(ddgi_state[(index * 2)].w - 1.0) < 0.5 && abs(stamp.w - 1.0) < 0.5 && stamp.x == b.x + float(gx) && stamp.y == b.y + float(gy) && stamp.z == b.z + float(gz);
}

static float3 ae3d_shaders_lit_ddgi_home(int c, int gx, int gy, int gz, constant Probes& probes) {
    float4 b = probes.base[c];
    return (b.xyz + float3(float(gx), float(gy), float(gz)) + float3(0.5)) * probes.spacing[c];
}

static float3 ae3d_shaders_lit_ddgi_probe_position(int c, int gx, int gy, int gz, int index, constant Probes& probes, const device float4* ddgi_state) {
    return ae3d_shaders_lit_ddgi_home(c, gx, gy, gz, probes) + ddgi_state[(index * 2)].xyz;
}

static float2 ae3d_shaders_lit_ddgi_uv(float2 place, float2 facing, float side, float2 atlas) {
    return (place * (side + 2.0) + float2(1.0) + facing * side) / atlas;
}

static Probed ae3d_shaders_lit_ddgi_cascade(int c, float3 p, float3 n, float3 v, float3 r, int onto, int mirrors, constant Probes& probes, texture2d<float> ddgi_irradiance, sampler ae_smp_ddgi_irradiance, texture2d<float> ddgi_distance, sampler ae_smp_ddgi_distance, const device float4* ddgi_state) {
    float cell = probes.spacing[c];
    float bias_view = 0.8 * clamp(dot(n, v), 0.0, 1.0);
    float3 biased = p + (n * (1.0 - bias_view) + v * bias_view) * (0.3 * cell);
    float3 grid_pos = ae3d_shaders_lit_ddgi_grid(c, biased, probes);
    int g0x = int(floor(grid_pos.x));
    int g0y = int(floor(grid_pos.y));
    int g0z = int(floor(grid_pos.z));
    float3 alpha = clamp(grid_pos - float3(float(g0x), float(g0y), float(g0z)), float3(0.0), float3(1.0));
    float3 sum = float3(0.0);
    float3 sum_r = float3(0.0);
    float sum_up = 0.0;
    float total = 0.0;
    int dx = int(probes.dims.x);
    int dy = int(probes.dims.y);
    int dz = int(probes.dims.z);
    float4 b = probes.base[c];
    int ax = clamp(g0x, 0, dx - 1);
    int ay = clamp(g0y, 0, dy - 1);
    int az = clamp(g0z, 0, dz - 1);
    int bx = clamp(g0x + 1, 0, dx - 1);
    int by = clamp(g0y + 1, 0, dy - 1);
    int bz = clamp(g0z + 1, 0, dz - 1);
    int slot_ax = ae3d_shaders_lit_ddgi_wrap(int(b.x) + ax, dx);
    int slot_ay = ae3d_shaders_lit_ddgi_wrap(int(b.y) + ay, dy);
    int slot_az = ae3d_shaders_lit_ddgi_wrap(int(b.z) + az, dz);
    int slot_bx = ae3d_shaders_lit_ddgi_wrap(int(b.x) + bx, dx);
    int slot_by = ae3d_shaders_lit_ddgi_wrap(int(b.y) + by, dy);
    int slot_bz = ae3d_shaders_lit_ddgi_wrap(int(b.z) + bz, dz);
    float2 light_atlas = float2(probes.atlas.x, probes.atlas.y);
    float2 distance_atlas = float2(probes.atlas.z, probes.atlas.w);
    float2 at_n = onto == 2 ? ae3d_shaders_lit_ddgi_facing(float3(0.57735027, 0.57735027, 0.57735027)) : ae3d_shaders_lit_ddgi_facing(n);
    float2 at_b = ae3d_shaders_lit_ddgi_facing(float3(0.57735027, -0.57735027, -0.57735027));
    float2 at_c = ae3d_shaders_lit_ddgi_facing(float3(-0.57735027, 0.57735027, -0.57735027));
    float2 at_d = ae3d_shaders_lit_ddgi_facing(float3(-0.57735027, -0.57735027, 0.57735027));
    float2 at_r = ae3d_shaders_lit_ddgi_facing(r);
    for (int i = 0; i < 8; i += 1) {
        int ox = i & 1;
        int oy = i >> 1 & 1;
        int oz = i >> 2 & 1;
        int gx = ox == 0 ? ax : bx;
        int gy = oy == 0 ? ay : by;
        int gz = oz == 0 ? az : bz;
        int sx = ox == 0 ? slot_ax : slot_bx;
        int sy = oy == 0 ? slot_ay : slot_by;
        int sz = oz == 0 ? slot_az : slot_bz;
        int index = c * int(probes.dims.w) + (sz * dy + sy) * dx + sx;
        float2 place = float2(float((sx + sy * dx)), float((sz + c * dz)));
        if (!ae3d_shaders_lit_ddgi_on(c, gx, gy, gz, index, probes, ddgi_state)) {
            continue;
        }
        float3 probe = ae3d_shaders_lit_ddgi_probe_position(c, gx, gy, gz, index, probes, ddgi_state);
        float3 tri = float3(mix(1.0 - alpha.x, alpha.x, float(ox)), mix(1.0 - alpha.y, alpha.y, float(oy)), mix(1.0 - alpha.z, alpha.z, float(oz)));
        float3 to_probe = probe - p;
        float3 dir_to_probe = normalize(to_probe);
        float facing = onto == 2 ? 0.5 : (dot(dir_to_probe, n) + 1.0) * 0.5;
        float weight = facing * facing + 0.2;
        float3 from_probe = biased - probe;
        float far = length(from_probe);
        float2 moments = ddgi_distance.sample(ae_smp_ddgi_distance, ae3d_shaders_lit_ddgi_uv(place, ae3d_shaders_lit_ddgi_facing(from_probe / max(far, 0.0001)), 14.0, distance_atlas), level(0.0)).xy;
        float variance = max(moments.y - moments.x * moments.x, 0.0);
        float visible_ = 1.0;
        if (far > moments.x) {
            float gap = far - moments.x;
            visible_ = variance / max(variance + gap * gap, 0.00000001);
            visible_ = max(visible_ * visible_ * visible_, 0.0);
        }
        weight = max(weight * max(visible_, 0.05), 0.000001);
        if (weight < 0.2) {
            weight = weight * (weight * weight / 0.04);
        }
        weight = weight * tri.x * tri.y * tri.z;
        float above = 0.0;
        if (onto != 0) {
            float4 light = ddgi_irradiance.sample(ae_smp_ddgi_irradiance, ae3d_shaders_lit_ddgi_uv(place, at_n, 6.0, light_atlas), level(0.0));
            if (onto == 2) {
                light = (light + ddgi_irradiance.sample(ae_smp_ddgi_irradiance, ae3d_shaders_lit_ddgi_uv(place, at_b, 6.0, light_atlas), level(0.0)) + ddgi_irradiance.sample(ae_smp_ddgi_irradiance, ae3d_shaders_lit_ddgi_uv(place, at_c, 6.0, light_atlas), level(0.0)) + ddgi_irradiance.sample(ae_smp_ddgi_irradiance, ae3d_shaders_lit_ddgi_uv(place, at_d, 6.0, light_atlas), level(0.0))) * 0.25;
            }
            sum = sum + light.rgb * weight;
            above = light.w;
        }
        if (mirrors != 0) {
            float4 seen = ddgi_irradiance.sample(ae_smp_ddgi_irradiance, ae3d_shaders_lit_ddgi_uv(place, at_r, 6.0, light_atlas), level(0.0));
            sum_r = sum_r + seen.rgb * weight;
            above = seen.w;
        }
        sum_up = sum_up + above * weight;
        total = total + weight;
    }
    if (total <= 0.0) {
        return Probed{float3(0.0), float3(0.0), 0.0, total};
    }
    return Probed{sum / total * 3.14159265, sum_r / total * 3.14159265, sum_up / total * 3.14159265, total};
}

static Probed ae3d_shaders_lit_ddgi_irradiance(float3 p, float3 n, float3 v, float3 r, int onto, int mirrors, float3 beyond, float3 beyond_r, float beyond_up, constant Probes& probes, texture2d<float> ddgi_irradiance, sampler ae_smp_ddgi_irradiance, texture2d<float> ddgi_distance, sampler ae_smp_ddgi_distance, const device float4* ddgi_state) {
    float3 result = float3(0.0);
    float3 result_r = float3(0.0);
    float result_up = 0.0;
    float left = 1.0;
    for (int c = 0; c < 2; c += 1) {
        float inside = ae3d_shaders_lit_ddgi_inside(c, p, probes);
        if (inside <= 0.0) {
            continue;
        }
        Probed found = ae3d_shaders_lit_ddgi_cascade(c, p, n, v, r, onto, mirrors, probes, ddgi_irradiance, ae_smp_ddgi_irradiance, ddgi_distance, ae_smp_ddgi_distance, ddgi_state);
        if (found.total <= 0.0) {
            continue;
        }
        float share = clamp(inside, 0.0, 1.0) * left;
        result = result + found.irradiance * share;
        result_r = result_r + found.reflected * share;
        result_up = result_up + found.overhead * share;
        left = left - share;
        if (left <= 0.0) {
            return Probed{result, result_r, result_up, 1.0};
        }
    }
    return Probed{result + beyond * left, result_r + beyond_r * left, result_up + beyond_up * left, 1.0};
}

static float3 ae3d_shaders_lit_probed_in_air(bool above, float3 p, float3 v, float3 beyond, constant Probes& probes, texture2d<float> ddgi_irradiance, sampler ae_smp_ddgi_irradiance, texture2d<float> ddgi_distance, sampler ae_smp_ddgi_distance, const device float4* ddgi_state) {
    int onto = above ? 1 : 2;
    return ae3d_shaders_lit_ddgi_irradiance(p, float3(0.0, 1.0, 0.0), v, float3(0.0, 1.0, 0.0), onto, 0, beyond, beyond, 0.0, probes, ddgi_irradiance, ae_smp_ddgi_irradiance, ddgi_distance, ae_smp_ddgi_distance, ddgi_state).irradiance;
}

static float3 ae3d_shaders_lit_smoke_sky(float3 all_round, float rise, texture2d<float> sky_irradiance, sampler ae_smp_sky_irradiance) {
    if (rise == 0.0) {
        return all_round;
    }
    float way = rise > 0.0 ? 1.0 : -1.0;
    float3 there = sky_irradiance.sample(ae_smp_sky_irradiance, ae3d_shaders_lit_oct_uv(float3(0.0, way, 0.0), 16.0), level(0.0)).rgb;
    return all_round * mix(float3(1.0), there / max(ae3d_shaders_lit_sky_all_round(sky_irradiance, ae_smp_sky_irradiance), float3(0.00001)), abs(rise));
}

static float ae3d_shaders_lit_fog_height_share(float3 from, float3 to, constant Weather& weather) {
    float falloff = weather.fog_height.y;
    float h0 = max(from.y - weather.fog_height.x, 0.0);
    float h1 = max(to.y - weather.fog_height.x, 0.0);
    float d0 = exp(0.0 - falloff * h0);
    float rise = (h1 - h0) * falloff;
    float mean = d0;
    if (abs(rise) > 0.0001) {
        mean = (d0 - exp(0.0 - falloff * h1)) / rise;
    }
    return weather.fog_height.z + (1.0 - weather.fog_height.z) * mean;
}

static float3 ae3d_shaders_lit_sky_reflection(float3 r, float rough, texture2d<float> sky_light, sampler ae_smp_sky_light) {
    float level_ = clamp(rough, 0.0, 1.0) * (6.0 - 1.0);
    return sky_light.sample(ae_smp_sky_light, ae3d_shaders_lit_oct_uv(r, 256.0), level(level_)).rgb;
}

static float3 ae3d_shaders_lit_fog_light(float3 toward, constant Weather& weather, texture2d<float> sky_light, sampler ae_smp_sky_light) {
    if (weather.fog_height.w <= 0.0) {
        return weather.fog_radiance;
    }
    float3 ahead = normalize(toward);
    float height = max(ahead.y, 0.02);
    float wide = 0.2 * min((height - 0.02) / 0.14, 1.0);
    return mix(weather.fog_radiance, ae3d_shaders_lit_sky_reflection(normalize(float3(ahead.x, height, ahead.z)), wide, sky_light, ae_smp_sky_light), weather.fog_height.w);
}

static float3 ae3d_shaders_lit_wet_through(float3 a) {
    return float3(0.5145 * a.x / (1.0 - 0.475 * a.x), 0.5145 * a.y / (1.0 - 0.475 * a.y), 0.5145 * a.z / (1.0 - 0.475 * a.z));
}

static float3 ae3d_shaders_lit_rained_on(float3 a, float soak, float film) {
    return a * (1.0 - soak - 0.35 * film) + ae3d_shaders_lit_wet_through(a) * soak;
}

static float4 ae3d_shaders_lit_blade_reached(WorldLight l, float3 FragPos) {
    float3 to_light = float3(0.0);
    float attenuation = 1.0;
    if (l.kind == 1) {
        to_light = normalize(l.direction);
    } else {
        float3 gap = l.position - FragPos;
        float dist = length(gap);
        to_light = gap / max(dist, 0.0001);
        attenuation = 1.0 / (l.constant_ + l.linear * dist + l.quadratic * dist * dist);
        if (l.kind == 2) {
            attenuation = attenuation * smoothstep(l.cos_outer, l.cos_inner, dot(-to_light, normalize(l.direction)));
        }
    }
    return float4(to_light, attenuation);
}

static float3 ae3d_shaders_lit_blade_light(WorldLight l, float3 n, float3 view_dir, float3 FragPos, constant DrawMaterial& material) {
    float4 reached = ae3d_shaders_lit_blade_reached(l, FragPos);
    float3 to_light = reached.xyz;
    float facing = dot(n, to_light);
    float wrap = clamp((facing + 0.4) / 1.4, 0.0, 1.0);
    float far_wrap = clamp((0.4 - facing) / 1.4, 0.0, 1.0);
    float through = pow(clamp(dot(view_dir, -to_light), 0.0, 1.0), 4.0) * 0.35 + far_wrap * material.diffuse_transmission.w;
    return l.colour * ae3d_shaders_lit_kelvin_to_rgb(l.temperature) * (l.intensity * reached.w * (wrap + through));
}

static float ae3d_shaders_lit_distribution_ggx(float3 n, float3 h, float rough) {
    float a = rough * rough;
    float a2 = a * a;
    float ndoth = max(dot(n, h), 0.0);
    float denom0 = ndoth * ndoth * (a2 - 1.0) + 1.0;
    return a2 / (3.14159265359 * denom0 * denom0);
}

static float ae3d_shaders_lit_visibility_smith(float ndotv, float ndotl, float rough) {
    float a = rough * rough;
    float a2 = a * a;
    float seen = ndotl * sqrt(ndotv * ndotv * (1.0 - a2) + a2);
    float reached = ndotv * sqrt(ndotl * ndotl * (1.0 - a2) + a2);
    return 0.5 / max(seen + reached, 0.0000001);
}

static float3 ae3d_shaders_lit_fresnel_schlick(float cos_theta, float3 f0, float f90) {
    float inv = clamp(1.0 - cos_theta, 0.0, 1.0);
    float inv2 = inv * inv;
    float inv5 = inv2 * inv2 * inv;
    return f0 + (float3(f90) - f0) * inv5;
}

static float3 ae3d_shaders_lit_blade_glint(WorldLight l, float3 n, float3 view_dir, float3 FragPos, constant DrawMaterial& material) {
    float4 reached = ae3d_shaders_lit_blade_reached(l, FragPos);
    float3 to_light = reached.xyz;
    float3 half_ = normalize(to_light + view_dir + float3(0.0, 0.00001, 0.0));
    float ndotl = max(dot(n, to_light), 0.0);
    float lobe = ae3d_shaders_lit_distribution_ggx(n, half_, material.wet_roughness) * ae3d_shaders_lit_visibility_smith(max(dot(n, view_dir), 0.001), ndotl, material.wet_roughness) * ae3d_shaders_lit_fresnel_schlick(max(dot(view_dir, half_), 0.0), float3(0.02), 1.0).x;
    return l.colour * ae3d_shaders_lit_kelvin_to_rgb(l.temperature) * (l.intensity * reached.w * lobe * ndotl);
}

static float ae3d_shaders_lit_height_at(int layered, float4 w, float2 uv, float2 dx, float2 dy, texture2d<float> surface_map, sampler ae_smp_surface_map, texture2d_array<float> layer_maps, sampler ae_smp_layer_maps, constant DrawMaterial& material) {
    if (layered == 0) {
        return surface_map.sample(ae_smp_surface_map, uv, gradient2d(dx, dy)).w;
    }
    float h = 0.0;
    if (w.x > 0.002) {
        h = h + w.x * layer_maps.sample(ae_smp_layer_maps, (uv * material.layer_scale.x), uint(rint(0.0)), gradient2d((dx * material.layer_scale.x), (dy * material.layer_scale.x))).w;
    }
    if (w.y > 0.002) {
        h = h + w.y * layer_maps.sample(ae_smp_layer_maps, (uv * material.layer_scale.y), uint(rint(1.0)), gradient2d((dx * material.layer_scale.y), (dy * material.layer_scale.y))).w;
    }
    if (w.z > 0.002) {
        h = h + w.z * layer_maps.sample(ae_smp_layer_maps, (uv * material.layer_scale.z), uint(rint(2.0)), gradient2d((dx * material.layer_scale.z), (dy * material.layer_scale.z))).w;
    }
    if (w.w > 0.002) {
        h = h + w.w * layer_maps.sample(ae_smp_layer_maps, (uv * material.layer_scale.w), uint(rint(3.0)), gradient2d((dx * material.layer_scale.w), (dy * material.layer_scale.w))).w;
    }
    return h;
}

static Parallax ae3d_shaders_lit_parallax_uv(int layered, float4 w, float2 dx, float2 dy, float3 normal, float3 dpx, float3 dpy, texture2d<float> surface_map, sampler ae_smp_surface_map, texture2d_array<float> layer_maps, sampler ae_smp_layer_maps, constant DrawMaterial& material, float2 fragTexCoord, float3 FragPos, constant Eye& eye) {
    float3 gap = FragPos - eye.position;
    float far = length(gap);
    float fade = 1.0 - smoothstep(material.parallax.z, material.parallax.w, far);
    Parallax out_ = Parallax{fragTexCoord, material.parallax.y, float2(0.0)};
    if (fade <= 0.0 || material.parallax.x <= 0.0) {
        return out_;
    }
    float3 ray = gap / max(far, 0.0001);
    float descent = 0.0 - dot(ray, normal);
    if (descent <= 0.02) {
        return out_;
    }
    float3 perp_y = cross(dpy, normal);
    float3 perp_x = cross(normal, dpx);
    float det = dot(dpx, perp_y);
    if (abs(det) < 0.0000000001) {
        return out_;
    }
    float3 grad_u = (perp_y * dx.x + perp_x * dy.x) / det;
    float3 grad_v = (perp_y * dx.y + perp_x * dy.y) / det;
    float2 slope = float2(dot(grad_u, ray), dot(grad_v, ray)) / descent;
    float2 span = slope * material.parallax.x;
    float2 top = fragTexCoord - span * (1.0 - material.parallax.y);
    float count = mix(material.parallax_steps.y, material.parallax_steps.x, clamp(descent, 0.0, 1.0));
    int n = int((count + 0.5));
    float step_depth = 1.0 / max(float(n), 1.0);
    float depth = 0.0;
    float was_depth = 0.0;
    float was_gap = 0.0 - 1.0;
    float2 hit_uv = top + span;
    float hit_height = 0.0;
    for (int k = 0; k < 64; k += 1) {
        if (k > n) {
            break;
        }
        float2 here = top + span * depth;
        float h = ae3d_shaders_lit_height_at(layered, w, here, dx, dy, surface_map, ae_smp_surface_map, layer_maps, ae_smp_layer_maps, material);
        float above = 1.0 - depth - h;
        if (above <= 0.0) {
            float share = k == 0 ? 0.0 : was_gap / max(was_gap - above, 0.000001);
            float d = mix(was_depth, depth, clamp(share, 0.0, 1.0));
            hit_uv = top + span * d;
            hit_height = 1.0 - d;
            break;
        }
        was_gap = above;
        was_depth = depth;
        depth = depth + step_depth;
    }
    return Parallax{fragTexCoord + (hit_uv - fragTexCoord) * fade, mix(material.parallax.y, hit_height, fade), slope};
}

static Tri ae3d_shaders_lit_tri_setup(float3 n, float3 position, float metres) {
    float3 w = pow(abs(n), float3(4.0));
    float3 q = position / metres;
    return Tri{w / max(w.x + w.y + w.z, 1e-6), q.zy, q.xz, q.xy};
}

static float2x2 ae3d_shaders_lit_hex_rotation(int cx, int cy, float strength) {
    float angle0 = abs(float((cx * cy))) + abs(float((cx + cy))) + 3.14159265;
    float angle1 = ae_mod(angle0, 6.28318531);
    float angle2 = angle1;
    if (angle1 > 3.14159265) {
        angle2 = angle1 - 6.28318531;
    }
    float angle = angle2 * strength;
    float c = cos(angle);
    float s = sin(angle);
    return float2x2(c, -s, s, c);
}

static float3 ae3d_shaders_lit_cell_random(float3 cell) {
    uint a = uint(int(cell.x)) * 1664525 + 1013904223;
    uint b = uint(int(cell.y)) * 1664525 + 1013904223;
    uint c = uint(int(cell.z)) * 1664525 + 1013904223;
    a = a + b * c;
    b = b + c * a;
    c = c + a * b;
    a = a ^ a >> 16u;
    b = b ^ b >> 16u;
    c = c ^ c >> 16u;
    a = a + b * c;
    b = b + c * a;
    c = c + a * b;
    return float3(float((a >> 8u)), float((b >> 8u)), float((c >> 8u))) * (1.0 / 16777216.0);
}

static float2 ae3d_shaders_lit_hex_offset(int cx, int cy) {
    float3 h = ae3d_shaders_lit_cell_random(float3(float(cx), float(cy), 0.0));
    return float2(h.x, h.y);
}

static Hex ae3d_shaders_lit_hex_setup_at(float2 uv, float2 dx, float2 dy, float rotation) {
    float2 skewed = (float2x2(1.0, -0.57735027, 0.0, 1.15470054) * (uv * 3.46410162));
    int bx = int(floor(skewed.x));
    int by = int(floor(skewed.y));
    float2 t = fract(skewed);
    float tz = 1.0 - t.x - t.y;
    float s = step(0.0, -tz);
    float s2 = 2.0 * s - 1.0;
    float3 weights = float3(-tz * s2, s - t.y * s2, s - t.x * s2);
    int si = int(s);
    int c0x = bx + si;
    int c0y = by + si;
    int c1x = bx + si;
    int c1y = by + (1 - si);
    int c2x = bx + (1 - si);
    int c2y = by + si;
    float2x2 turn0 = ae3d_shaders_lit_hex_rotation(c0x, c0y, rotation);
    float2 middle0 = (float2x2(1.0, 0.0, 0.5, 0.86602540) * float2(float(c0x), float(c0y))) / 3.46410162;
    float2 uv0 = (turn0 * (uv - middle0)) + middle0 + ae3d_shaders_lit_hex_offset(c0x, c0y);
    float2x2 turn1 = ae3d_shaders_lit_hex_rotation(c1x, c1y, rotation);
    float2 middle1 = (float2x2(1.0, 0.0, 0.5, 0.86602540) * float2(float(c1x), float(c1y))) / 3.46410162;
    float2 uv1 = (turn1 * (uv - middle1)) + middle1 + ae3d_shaders_lit_hex_offset(c1x, c1y);
    float2x2 turn2 = ae3d_shaders_lit_hex_rotation(c2x, c2y, rotation);
    float2 middle2 = (float2x2(1.0, 0.0, 0.5, 0.86602540) * float2(float(c2x), float(c2y))) / 3.46410162;
    float2 uv2 = (turn2 * (uv - middle2)) + middle2 + ae3d_shaders_lit_hex_offset(c2x, c2y);
    return Hex{uv0, uv1, uv2, turn0, turn1, turn2, dx, dy, weights};
}

static float4 ae3d_shaders_lit_layer_colour(float layer, int mode, float2 uv, float2 dx, float2 dy, Tri tri, TriGrad tg, float s, texture2d_array<float> layer_maps, sampler ae_smp_layer_maps, constant DrawMaterial& material) {
    if (mode == 2) {
        return layer_maps.sample(ae_smp_layer_maps, (tri.x * s), uint(rint(layer)), gradient2d((tg.xdx * s), (tg.xdy * s))) * tri.weights.x + layer_maps.sample(ae_smp_layer_maps, (tri.y * s), uint(rint(layer)), gradient2d((tg.ydx * s), (tg.ydy * s))) * tri.weights.y + layer_maps.sample(ae_smp_layer_maps, (tri.z * s), uint(rint(layer)), gradient2d((tg.zdx * s), (tg.zdy * s))) * tri.weights.z;
    }
    if (mode == 1) {
        Hex hx = ae3d_shaders_lit_hex_setup_at(uv * s, dx * s, dy * s, material.tile_rotation);
        float4 c0 = layer_maps.sample(ae_smp_layer_maps, hx.uv0, uint(rint(layer)), gradient2d((hx.turn0 * hx.dx), (hx.turn0 * hx.dy)));
        float4 c1 = layer_maps.sample(ae_smp_layer_maps, hx.uv1, uint(rint(layer)), gradient2d((hx.turn1 * hx.dx), (hx.turn1 * hx.dy)));
        float4 c2 = layer_maps.sample(ae_smp_layer_maps, hx.uv2, uint(rint(layer)), gradient2d((hx.turn2 * hx.dx), (hx.turn2 * hx.dy)));
        float3 luma = float3(0.299, 0.587, 0.114);
        float3 bright = mix(float3(1.0), float3(dot(c0.rgb, luma), dot(c1.rgb, luma), dot(c2.rgb, luma)), 0.6);
        float3 w0 = bright * pow(hx.weights, float3(7.0));
        float3 w = w0 / max(w0.x + w0.y + w0.z, 1e-6);
        return c0 * w.x + c1 * w.y + c2 * w.z;
    }
    return layer_maps.sample(ae_smp_layer_maps, (uv * s), uint(rint(layer)), gradient2d((dx * s), (dy * s)));
}

static float4 ae3d_shaders_lit_layer_share(float4 splat, float4 heights, constant DrawMaterial& material) {
    float total = splat.x + splat.y + splat.z + splat.w;
    float4 w = total > 0.0001 ? splat / total : float4(float3(1.0, 0.0, 0.0), 0.0);
    if (material.layer_blend <= 0.0) {
        return w;
    }
    float4 reach = heights + w;
    float top = max(max(reach.x, reach.y), max(reach.z, reach.w)) - material.layer_blend;
    float4 kept = float4(float3(w.x * max(reach.x - top, 0.0), w.y * max(reach.y - top, 0.0), w.z * max(reach.z - top, 0.0)), w.w * max(reach.w - top, 0.0));
    float sum = kept.x + kept.y + kept.z + kept.w;
    return sum > 0.00001 ? kept / sum : w;
}

static float ae3d_shaders_lit_pixel_side(float2 dx, float2 dy) {
    float long2 = max(dot(dx, dx), dot(dy, dy));
    return sqrt(max(abs(dx.x * dy.y - dx.y * dy.x), long2 / 16.0));
}

static float4 ae3d_shaders_lit_layer_normal(float layer, int mode, float3 n, float strength, float2 uv, float2 dx, float2 dy, Tri tri, TriGrad tg, float s, texture2d_array<float> layer_maps, sampler ae_smp_layer_maps, constant DrawMaterial& material) {
    if (mode == 2) {
        float3 tx0 = layer_maps.sample(ae_smp_layer_maps, (tri.x * s), uint(rint(layer)), gradient2d((tg.xdx * s), (tg.xdy * s))).xyz * 2.0 - float3(1.0);
        float3 ty0 = layer_maps.sample(ae_smp_layer_maps, (tri.y * s), uint(rint(layer)), gradient2d((tg.ydx * s), (tg.ydy * s))).xyz * 2.0 - float3(1.0);
        float3 tz0 = layer_maps.sample(ae_smp_layer_maps, (tri.z * s), uint(rint(layer)), gradient2d((tg.zdx * s), (tg.zdy * s))).xyz * 2.0 - float3(1.0);
        float3 tx = float3(tx0.xy * strength + n.zy, abs(tx0.z) * n.x);
        float3 ty = float3(ty0.xy * strength + n.xz, abs(ty0.z) * n.y);
        float3 tz = float3(tz0.xy * strength + n.xy, abs(tz0.z) * n.z);
        float2 at = tri.y;
        float wide = ae3d_shaders_lit_pixel_side(tg.ydx, tg.ydy) * s;
        if (tri.weights.x > max(tri.weights.y, tri.weights.z)) {
            at = tri.x;
            wide = ae3d_shaders_lit_pixel_side(tg.xdx, tg.xdy) * s;
        } else if (tri.weights.z > tri.weights.y) {
            at = tri.z;
            wide = ae3d_shaders_lit_pixel_side(tg.zdx, tg.zdy) * s;
        }
        float hidden = 1.0 - layer_maps.sample(ae_smp_layer_maps, (at * s), uint(rint(layer)), gradient2d(float2(wide, 0.0), float2(0.0, wide))).w;
        return float4(normalize(tx.zyx * tri.weights.x + ty.xzy * tri.weights.y + tz * tri.weights.z), hidden);
    }
    float wide = ae3d_shaders_lit_pixel_side(dx, dy) * s;
    float hidden = 1.0 - layer_maps.sample(ae_smp_layer_maps, (uv * s), uint(rint(layer)), gradient2d(float2(wide, 0.0), float2(0.0, wide))).w;
    if (mode == 1) {
        Hex hx = ae3d_shaders_lit_hex_setup_at(uv * s, dx * s, dy * s, material.tile_rotation);
        float3 hw0 = pow(hx.weights, float3(7.0));
        float3 hw = hw0 / max(hw0.x + hw0.y + hw0.z, 1e-6);
        float3 s0 = layer_maps.sample(ae_smp_layer_maps, hx.uv0, uint(rint(layer)), gradient2d((hx.turn0 * hx.dx), (hx.turn0 * hx.dy))).xyz * 2.0 - float3(1.0);
        float3 s1 = layer_maps.sample(ae_smp_layer_maps, hx.uv1, uint(rint(layer)), gradient2d((hx.turn1 * hx.dx), (hx.turn1 * hx.dy))).xyz * 2.0 - float3(1.0);
        float3 s2 = layer_maps.sample(ae_smp_layer_maps, hx.uv2, uint(rint(layer)), gradient2d((hx.turn2 * hx.dx), (hx.turn2 * hx.dy))).xyz * 2.0 - float3(1.0);
        float3 h = float3((transpose(hx.turn0) * s0.xy), s0.z) * hw.x + float3((transpose(hx.turn1) * s1.xy), s1.z) * hw.y + float3((transpose(hx.turn2) * s2.xy), s2.z) * hw.z;
        return float4(float3(h.xy * strength, h.z), hidden);
    }
    float3 t = layer_maps.sample(ae_smp_layer_maps, (uv * s), uint(rint(layer)), gradient2d((dx * s), (dy * s))).xyz * 2.0 - float3(1.0);
    return float4(float3(t.xy * strength, t.z), hidden);
}

static float ae3d_shaders_lit_bumps_hidden(float root, float strength) {
    float s = root * strength;
    return min(s * s, 1.0);
}

static Ground ae3d_shaders_lit_ground_at(float4 splat, int mode, float3 n, float strength, float2 uv, float2 dx, float2 dy, Tri tri, TriGrad tg, float4 rough, constant DrawMaterial& material, texture2d_array<float> layer_maps, sampler ae_smp_layer_maps) {
    float4 s = mode == 2 ? float4(float3(1.0 / material.layer_scale.x, 1.0 / material.layer_scale.y, 1.0 / material.layer_scale.z), 1.0 / material.layer_scale.w) : material.layer_scale;
    float total = splat.x + splat.y + splat.z + splat.w;
    float4 w0 = total > 0.0001 ? splat / total : float4(float3(1.0, 0.0, 0.0), 0.0);
    float4 a0 = float4(0.0);
    float4 a1 = float4(0.0);
    float4 a2 = float4(0.0);
    float4 a3 = float4(0.0);
    if (w0.x > 0.002) {
        a0 = ae3d_shaders_lit_layer_colour(0.0, mode, uv, dx, dy, tri, tg, s.x, layer_maps, ae_smp_layer_maps, material);
    }
    if (w0.y > 0.002) {
        a1 = ae3d_shaders_lit_layer_colour(1.0, mode, uv, dx, dy, tri, tg, s.y, layer_maps, ae_smp_layer_maps, material);
    }
    if (w0.z > 0.002) {
        a2 = ae3d_shaders_lit_layer_colour(2.0, mode, uv, dx, dy, tri, tg, s.z, layer_maps, ae_smp_layer_maps, material);
    }
    if (w0.w > 0.002) {
        a3 = ae3d_shaders_lit_layer_colour(3.0, mode, uv, dx, dy, tri, tg, s.w, layer_maps, ae_smp_layer_maps, material);
    }
    float4 w = ae3d_shaders_lit_layer_share(w0, float4(float3(a0.w, a1.w, a2.w), a3.w), material);
    float4 nt = float4(0.0);
    if (w.x > 0.002) {
        nt = nt + ae3d_shaders_lit_layer_normal(4.0, mode, n, strength, uv, dx, dy, tri, tg, s.x, layer_maps, ae_smp_layer_maps, material) * w.x;
    }
    if (w.y > 0.002) {
        nt = nt + ae3d_shaders_lit_layer_normal(5.0, mode, n, strength, uv, dx, dy, tri, tg, s.y, layer_maps, ae_smp_layer_maps, material) * w.y;
    }
    if (w.z > 0.002) {
        nt = nt + ae3d_shaders_lit_layer_normal(6.0, mode, n, strength, uv, dx, dy, tri, tg, s.z, layer_maps, ae_smp_layer_maps, material) * w.z;
    }
    if (w.w > 0.002) {
        nt = nt + ae3d_shaders_lit_layer_normal(7.0, mode, n, strength, uv, dx, dy, tri, tg, s.w, layer_maps, ae_smp_layer_maps, material) * w.w;
    }
    float4 colour = a0 * w.x + a1 * w.y + a2 * w.z + a3 * w.w;
    return Ground{float4(colour.rgb, 1.0), nt.xyz, rough.x * w.x + rough.y * w.y + rough.z * w.z + rough.w * w.w, ae3d_shaders_lit_bumps_hidden(nt.w, strength), colour.w, w};
}

static Ground ae3d_shaders_lit_ground(int mode, float3 n, float strength, float2 uv, float4 Splat, float2 fragTexCoord, constant DrawMaterial& material, float3 FragPos, texture2d_array<float> layer_maps, sampler ae_smp_layer_maps) {
    float2 dx = dfdx(fragTexCoord);
    float2 dy = dfdy(fragTexCoord);
    Tri tri = ae3d_shaders_lit_tri_setup(n, FragPos, 1.0);
    TriGrad tg = TriGrad{dfdx(tri.x), dfdy(tri.x), dfdx(tri.y), dfdy(tri.y), dfdx(tri.z), dfdy(tri.z)};
    return ae3d_shaders_lit_ground_at(Splat, mode, n, strength, uv, dx, dy, tri, tg, material.layer_roughness, material, layer_maps, ae_smp_layer_maps);
}

static float4 ae3d_shaders_lit_tri_texture(texture2d<float> tex, sampler ae_smp_tex, Tri tri) {
    return tex.sample(ae_smp_tex, tri.x) * tri.weights.x + tex.sample(ae_smp_tex, tri.y) * tri.weights.y + tex.sample(ae_smp_tex, tri.z) * tri.weights.z;
}

static Hex ae3d_shaders_lit_hex_setup(float2 uv, float rotation) {
    return ae3d_shaders_lit_hex_setup_at(uv, dfdx(uv), dfdy(uv), rotation);
}

static HexColour ae3d_shaders_lit_hex_texture(texture2d<float> tex, sampler ae_smp_tex, Hex hx) {
    float4 c0 = tex.sample(ae_smp_tex, hx.uv0, gradient2d((hx.turn0 * hx.dx), (hx.turn0 * hx.dy)));
    float4 c1 = tex.sample(ae_smp_tex, hx.uv1, gradient2d((hx.turn1 * hx.dx), (hx.turn1 * hx.dy)));
    float4 c2 = tex.sample(ae_smp_tex, hx.uv2, gradient2d((hx.turn2 * hx.dx), (hx.turn2 * hx.dy)));
    float3 luma = float3(0.299, 0.587, 0.114);
    float3 bright = mix(float3(1.0), float3(dot(c0.rgb, luma), dot(c1.rgb, luma), dot(c2.rgb, luma)), 0.6);
    float3 w0 = bright * pow(hx.weights, float3(7.0));
    float3 w = w0 / max(w0.x + w0.y + w0.z, 1e-6);
    return HexColour{c0 * w.x + c1 * w.y + c2 * w.z, w};
}

static bool ae3d_shaders_lit_cut_away(float alpha, int blend, float2 uv, float2 texels, float2 pixel, constant DrawMaterial& material, float3 BindPos, constant Cut& cut) {
    float2 across = dfdx(uv * texels);
    float2 down = dfdy(uv * texels);
    float small = clamp(0.5 * log2(max(max(dot(across, across), dot(down, down)), 1.0)), 0.0, 1.0);
    float3 out_of = cross(dfdx(BindPos), dfdy(BindPos));
    if (small <= 0.0 || blend != 0 || alpha >= 1.0 || alpha <= 0.0) {
        return alpha < material.cutout;
    }
    float3 way = out_of * rsqrt(max(dot(out_of, out_of), 1e-30));
    float step_on = dot(way, BindPos * 16.0 + float3(0.8191725, 0.6710436, 0.5497005));
    float grain = fract(52.9829189 * fract(0.06711056 * pixel.x + 0.00583715 * pixel.y));
    float level_ = fract(grain + cut.fade_turn + step_on);
    return alpha < mix(material.cutout, level_, small);
}

static float3 ae3d_shaders_lit_black_body(float kelvin) {
    float t = max(kelvin, 500.0) / 100.0;
    float g = t <= 6.6 ? 0.0 : clamp((99.4708025861 * log(t) - 161.1195681661) / 255.0, 0.0, 1.0);
    float b = t <= 19.0 ? 0.0 : clamp((138.5177312231 * log(t - 10.0) - 305.0447927307) / 255.0, 0.0, 1.0);
    return pow(float3(1.0, g, b), float3(2.2));
}

static Frame ae3d_shaders_lit_cotangent_frame(float3 normal, float3 position, float2 uv) {
    float3 dpx = dfdx(position);
    float3 dpy = dfdy(position);
    float2 duvx = dfdx(uv);
    float2 duvy = dfdy(uv);
    float3 perp_y = cross(dpy, normal);
    float3 perp_x = cross(normal, dpx);
    float3 tangent = perp_y * duvx.x + perp_x * duvy.x;
    float3 bitangent = perp_y * duvx.y + perp_x * duvy.y;
    float handed = dot(dpx, perp_y) < 0.0 ? -1.0 : 1.0;
    float scale = handed * rsqrt(max(max(dot(tangent, tangent), dot(bitangent, bitangent)), 0.00000000000000000001));
    return Frame{tangent * scale, bitangent * scale, normal};
}

static MappedNormal ae3d_shaders_lit_tri_normal(float3 n, float strength, Tri tri, texture2d<float> normal_map, sampler ae_smp_normal_map) {
    float3 tx0 = normal_map.sample(ae_smp_normal_map, tri.x).xyz * 2.0 - float3(1.0);
    float3 ty0 = normal_map.sample(ae_smp_normal_map, tri.y).xyz * 2.0 - float3(1.0);
    float3 tz0 = normal_map.sample(ae_smp_normal_map, tri.z).xyz * 2.0 - float3(1.0);
    float wx = ae3d_shaders_lit_pixel_side(dfdx(tri.x), dfdy(tri.x));
    float wy = ae3d_shaders_lit_pixel_side(dfdx(tri.y), dfdy(tri.y));
    float wz = ae3d_shaders_lit_pixel_side(dfdx(tri.z), dfdy(tri.z));
    float2 at = tri.y;
    float wide = wy;
    if (tri.weights.x > max(tri.weights.y, tri.weights.z)) {
        at = tri.x;
        wide = wx;
    } else if (tri.weights.z > tri.weights.y) {
        at = tri.z;
        wide = wz;
    }
    float variance = ae3d_shaders_lit_bumps_hidden(1.0 - normal_map.sample(ae_smp_normal_map, at, gradient2d(float2(wide, 0.0), float2(0.0, wide))).w, strength);
    float2 txy = tx0.xy * strength;
    float2 tyy = ty0.xy * strength;
    float2 tzy = tz0.xy * strength;
    float3 tx = float3(txy + n.zy, abs(tx0.z) * n.x);
    float3 ty = float3(tyy + n.xz, abs(ty0.z) * n.y);
    float3 tz = float3(tzy + n.xy, abs(tz0.z) * n.z);
    return MappedNormal{normalize(tx.zyx * tri.weights.x + ty.xzy * tri.weights.y + tz * tri.weights.z), variance};
}

static float3 ae3d_shaders_lit_hex_normal(Hex hx, float3 weights, texture2d<float> normal_map, sampler ae_smp_normal_map) {
    float3 s0 = normal_map.sample(ae_smp_normal_map, hx.uv0, gradient2d((hx.turn0 * hx.dx), (hx.turn0 * hx.dy))).xyz * 2.0 - float3(1.0);
    float2 t0 = (transpose(hx.turn0) * s0.xy);
    float3 n0 = float3(0.0) + float3(t0, s0.z) * weights.x;
    float3 s1 = normal_map.sample(ae_smp_normal_map, hx.uv1, gradient2d((hx.turn1 * hx.dx), (hx.turn1 * hx.dy))).xyz * 2.0 - float3(1.0);
    float2 t1 = (transpose(hx.turn1) * s1.xy);
    float3 n1 = n0 + float3(t1, s1.z) * weights.y;
    float3 s2 = normal_map.sample(ae_smp_normal_map, hx.uv2, gradient2d((hx.turn2 * hx.dx), (hx.turn2 * hx.dy))).xyz * 2.0 - float3(1.0);
    float2 t2 = (transpose(hx.turn2) * s2.xy);
    return n1 + float3(t2, s2.z) * weights.z;
}

static MappedNormal ae3d_shaders_lit_mapped_normal(float3 normal, float3 position, float2 uv, int tri_on, Tri tri, int hex_on, Hex hx, float3 weights, float detail_weight, float2 fragTexCoord, constant WorldState& world, constant DrawMaterial& material, texture2d<float> normal_map, sampler ae_smp_normal_map) {
    float strength = world.normal_strength * material.normal_strength;
    if (tri_on != 0) {
        return ae3d_shaders_lit_tri_normal(normal, strength, tri, normal_map, ae_smp_normal_map);
    }
    float3 sampled0 = hex_on != 0 ? ae3d_shaders_lit_hex_normal(hx, weights, normal_map, ae_smp_normal_map) : normal_map.sample(ae_smp_normal_map, uv).xyz * 2.0 - float3(1.0);
    float wide = ae3d_shaders_lit_pixel_side(dfdx(uv), dfdy(uv));
    float variance = ae3d_shaders_lit_bumps_hidden(1.0 - normal_map.sample(ae_smp_normal_map, uv, gradient2d(float2(wide, 0.0), float2(0.0, wide))).w, strength);
    float3 sampled1 = sampled0;
    if (detail_weight > 0.0) {
        float3 fine = normal_map.sample(ae_smp_normal_map, (uv * material.detail_scale)).xyz * 2.0 - float3(1.0);
        sampled1 = float3(sampled0.xy + fine.xy * detail_weight, sampled0.z);
    }
    float2 sxy = sampled1.xy * strength;
    float3 sampled = float3(sxy, sampled1.z);
    Frame fr = ae3d_shaders_lit_cotangent_frame(normal, position, fragTexCoord);
    return MappedNormal{normalize((float3x3(fr.tangent, fr.bitangent, fr.normal) * sampled)), variance};
}

static Laid ae3d_shaders_lit_topcoat(float3 some, int mode, float3 n, float strength, float2 uv, float2 dx, float2 dy, float2 fragTexCoord, constant DrawMaterial& material, float3 FragPos, constant Damage& damage, texture2d_array<float> layer_maps, sampler ae_smp_layer_maps) {
    Frame fr = ae3d_shaders_lit_cotangent_frame(n, FragPos, fragTexCoord);
    Tri tri = ae3d_shaders_lit_tri_setup(n, FragPos, 1.0);
    TriGrad tg = TriGrad{dfdx(tri.x), dfdy(tri.x), dfdx(tri.y), dfdy(tri.y), dfdx(tri.z), dfdy(tri.z)};
    float total = min(some.x + some.y + some.z, 1.0);
    if (total <= 0.0) {
        return Laid{0.0, float3(0.0), n, 1.0, 0.0, 0.0};
    }
    Ground g = ae3d_shaders_lit_ground_at(float4(float3(0.0, some.x, some.y), some.z), mode, n, strength, uv, dx, dy, tri, tg, damage.colours[2], material, layer_maps, ae_smp_layer_maps);
    float3 facing = mode == 2 ? normalize(g.normal) : normalize((float3x3(fr.tangent, fr.bitangent, fr.normal) * g.normal));
    float under = 0.0;
    if (total < 1.0) {
        under = layer_maps.sample(ae_smp_layer_maps, (uv * material.layer_scale.x), uint(rint(0.0)), gradient2d((dx * material.layer_scale.x), (dy * material.layer_scale.x))).w;
    }
    float4 taken = ae3d_shaders_lit_layer_share(float4(float3(1.0 - total, total, 0.0), 0.0), float4(float3(under, g.height, 0.0), 0.0), material);
    return Laid{taken.y, g.colour.rgb, facing, g.rough, damage.colours[1].y * g.shares.y + damage.colours[1].z * g.shares.z + damage.colours[1].w * g.shares.w, g.variance};
}

static float ae3d_shaders_lit_splat_cover(float3 p, constant Wounds& wounds) {
    float most = 0.0;
    for (int i = 0; i < 32; i += 1) {
        if (i >= wounds.count) {
            break;
        }
        if (wounds.data[i * 3].w < 0.5) {
            continue;
        }
        float3 r = max(wounds.data[i * 3 + 1].xyz, float3(0.0001));
        float3 local = ae3d_shaders_lit_wound_unturn(wounds.data[i * 3 + 2], p - wounds.data[i * 3].xyz) / r;
        float edge = 1.0 + 0.35 * (ae3d_shaders_lit_clip_value_noise(local * 3.0 + wounds.data[i * 3].xyz * 7.0) * 2.0 - 1.0);
        float cover = wounds.data[i * 3 + 1].w * (1.0 - smoothstep(0.8 * edge, edge, length(local)));
        most = max(most, cover);
    }
    return most;
}

static float ae3d_shaders_lit_fade(float t) {
    return t * t * t * (t * (t * 6.0 - 15.0) + 10.0);
}

static int ae3d_shaders_lit_lattice_hash(int x, int y, int z) {
    int n0 = x + y * 57 + z * 113;
    int n = n0 << 13 ^ n0;
    return abs(n * (n * n * 15731 + 789221) + 1376312589) & 255;
}

static float3 ae3d_shaders_lit_get_gradient(int hashed) {
    int h = hashed & 15;
    float u = h < 8 ? 1.0 : -1.0;
    float v = (h & 1) == 0 ? 1.0 : -1.0;
    float w = (h & 2) == 0 ? 1.0 : -1.0;
    if (h < 4) {
        return float3(u, v, 0.0);
    } else if (h < 8) {
        return float3(u, 0.0, w);
    } else if (h < 12) {
        return float3(0.0, v, w);
    } else {
        return float3(u, v, w);
    }
}

static float ae3d_shaders_lit_lerp(float t, float a, float b) {
    return a + t * (b - a);
}

static float ae3d_shaders_lit_perlin_noise3d(float3 p) {
    int ix = int(floor(p.x));
    int iy = int(floor(p.y));
    int iz = int(floor(p.z));
    float3 f = p - float3(float(ix), float(iy), float(iz));
    float3 u = float3(ae3d_shaders_lit_fade(f.x), ae3d_shaders_lit_fade(f.y), ae3d_shaders_lit_fade(f.z));
    int n000 = ae3d_shaders_lit_lattice_hash(ix, iy, iz);
    int n001 = ae3d_shaders_lit_lattice_hash(ix, iy, iz + 1);
    int n010 = ae3d_shaders_lit_lattice_hash(ix, iy + 1, iz);
    int n011 = ae3d_shaders_lit_lattice_hash(ix, iy + 1, iz + 1);
    int n100 = ae3d_shaders_lit_lattice_hash(ix + 1, iy, iz);
    int n101 = ae3d_shaders_lit_lattice_hash(ix + 1, iy, iz + 1);
    int n110 = ae3d_shaders_lit_lattice_hash(ix + 1, iy + 1, iz);
    int n111 = ae3d_shaders_lit_lattice_hash(ix + 1, iy + 1, iz + 1);
    float d000 = dot(ae3d_shaders_lit_get_gradient(n000), f);
    float d001 = dot(ae3d_shaders_lit_get_gradient(n001), f - float3(0.0, 0.0, 1.0));
    float d010 = dot(ae3d_shaders_lit_get_gradient(n010), f - float3(0.0, 1.0, 0.0));
    float d011 = dot(ae3d_shaders_lit_get_gradient(n011), f - float3(0.0, 1.0, 1.0));
    float d100 = dot(ae3d_shaders_lit_get_gradient(n100), f - float3(1.0, 0.0, 0.0));
    float d101 = dot(ae3d_shaders_lit_get_gradient(n101), f - float3(1.0, 0.0, 1.0));
    float d110 = dot(ae3d_shaders_lit_get_gradient(n110), f - float3(1.0, 1.0, 0.0));
    float d111 = dot(ae3d_shaders_lit_get_gradient(n111), f - float3(1.0, 1.0, 1.0));
    return ae3d_shaders_lit_lerp(u.z, ae3d_shaders_lit_lerp(u.y, ae3d_shaders_lit_lerp(u.x, d000, d100), ae3d_shaders_lit_lerp(u.x, d010, d110)), ae3d_shaders_lit_lerp(u.y, ae3d_shaders_lit_lerp(u.x, d001, d101), ae3d_shaders_lit_lerp(u.x, d011, d111)));
}

static float ae3d_shaders_lit_turbulence(float3 p, int octaves) {
    float value = 0.0;
    float amplitude = 1.0;
    float frequency = 1.0;
    float most = 0.0;
    for (int i = 0; i < octaves && i < 8; i += 1) {
        value = value + ae3d_shaders_lit_perlin_noise3d(p * frequency) * amplitude;
        most = most + amplitude;
        amplitude = amplitude * 0.5;
        frequency = frequency * 2.0;
    }
    return value / most;
}

static DecalSurface ae3d_shaders_lit_lay_decals(float3 dpdx, float3 dpdy, float3 facing, float3 albedo, float3 norm, float rough, int first, int count, float3 FragPos, constant Grid& grid, const device float4* cluster_lights, const device float* cluster_words, texture2d_array<float> decal_maps, sampler ae_smp_decal_maps) {
    float3 laid_albedo = albedo;
    float3 laid_normal = norm;
    float laid_rough = rough;
    for (int dk = 0; dk < count; dk += 1) {
        int di = grid.decal_base + int((cluster_words[(first + dk)] + 0.5)) * 5;
        float4 da = cluster_lights[di];
        float4 dx = cluster_lights[(di + 1)];
        float4 dy = cluster_lights[(di + 2)];
        float4 dz = cluster_lights[(di + 3)];
        float4 de = cluster_lights[(di + 4)];
        float3 rel = FragPos - da.xyz;
        float3 local = float3(dot(dx.xyz, rel), dot(dy.xyz, rel), dot(dz.xyz, rel));
        float3 reach = abs(local);
        if (reach.x > 1.0 || reach.y > 1.0 || reach.z > 1.0) {
            continue;
        }
        float3 up = normalize(dy.xyz);
        float turned = smoothstep(de.y, de.x, dot(facing, up));
        float deep = 1.0 - smoothstep(0.9, 1.0, reach.y);
        float2 uv = float2(local.x, local.z) * 0.5 + float2(0.5);
        float2 uv_dx = float2(dot(dx.xyz, dpdx), dot(dz.xyz, dpdx)) * 0.5;
        float2 uv_dy = float2(dot(dx.xyz, dpdy), dot(dz.xyz, dpdy)) * 0.5;
        float4 picture = decal_maps.sample(ae_smp_decal_maps, uv, uint(rint(dx.w)), gradient2d(uv_dx, uv_dy));
        float cover = clamp(picture.w * dz.w * turned * deep, 0.0, 1.0);
        if (cover <= 0.0) {
            continue;
        }
        if (de.w > 0.5) {
            laid_albedo = laid_albedo * mix(float3(1.0), picture.rgb, cover);
        } else {
            laid_albedo = mix(laid_albedo, picture.rgb, cover);
        }
        if (dy.w >= 0.0) {
            float3 bump = decal_maps.sample(ae_smp_decal_maps, uv, uint(rint(dy.w)), gradient2d(uv_dx, uv_dy)).xyz * 2.0 - float3(1.0);
            laid_normal = normalize(laid_normal + (normalize(dx.xyz) * bump.x + normalize(dz.xyz) * bump.y) * cover);
        }
        if (de.z >= 0.0) {
            laid_rough = mix(laid_rough, de.z, cover);
        }
    }
    return DecalSurface{laid_albedo, laid_normal, laid_rough};
}

static HookShadow ae3d_shaders_lit_shadow_hook(HookShadow k) {
    return k;
}

static float ae3d_shaders_lit_head_on_of(constant DrawMaterial& material) {
    return max(0.04, 0.16 * material.reflectivity * material.reflectivity);
}

static float3 ae3d_shaders_lit_f0_under_coat(float3 f0) {
    return clamp(f0 * (f0 * (float3(0.941892) - f0 * 0.263008) + float3(0.346479)) - float3(0.0285998), float3(0.0), float3(1.0));
}

static OnGlass ae3d_shaders_lit_dry_glass(float3 n) {
    return OnGlass{n, float2(0.0, 0.0), 0.0, 0.0, float3(0.0), float3(0.0), 0.0, n, 0.0, 0.0, float3(0.0)};
}

static float3 ae3d_shaders_lit_pane_normal(float3 n, float3 FragPos, constant DrawMaterial& material, constant WorldState& world) {
    float3 side = cross(float3(0.0, 1.0, 0.0), n);
    if (material.rain <= 0.0 || dot(side, side) < 0.01) {
        return n;
    }
    side = normalize(side);
    float u = dot(side, FragPos) * 15.0;
    float3 seed = ae3d_shaders_lit_cell_random(float3(floor(u), 0.0, 1.0));
    float v = FragPos.y * 2.5 + seed.x + world.time * (0.2 + seed.y * seed.y * 1.6);
    float3 drop = ae3d_shaders_lit_cell_random(float3(floor(u), floor(v), 2.0));
    float x = (fract(u) - 0.24 - drop.x * 0.52) * 5.0;
    float y = (fract(v) - 0.25 - drop.y * 0.45) * 13.0;
    float bead = 1.0 - smoothstep(0.2, 1.0, x * x + y * y);
    float trail = (1.0 - smoothstep(0.0, 0.3, x * x)) * smoothstep(0.0, 0.5, y) * (1.0 - smoothstep(0.5, 3.0, y));
    float3 slope = side * (x * (bead + trail)) + cross(n, side) * (y * bead);
    return normalize(n + slope * (material.rain * (0.4 + drop.z)));
}

static float ae3d_shaders_composite_haze_hash(float2 p) {
    float3 a = fract(float3(p.x, p.y, p.x) * 0.1031);
    float3 b = a + float3(dot(a, a.yzx + float3(33.33)));
    return fract((b.x + b.y) * b.z);
}

static float2 ae3d_shaders_pane_grit(float2 p) {
    float2 id = floor(p + float2((p.x + p.y) * 0.3660254));
    float2 a = p - id + float2((id.x + id.y) * 0.2113249);
    float step_x = a.x > a.y ? 1.0 : 0.0;
    float2 next = float2(step_x, 1.0 - step_x);
    float2 b = a - next + float2(0.2113249);
    float2 c = a - float2(0.5773503);
    float na = ae3d_shaders_composite_haze_hash(id) * 6.2831853;
    float nb = ae3d_shaders_composite_haze_hash(id + next) * 6.2831853;
    float nc = ae3d_shaders_composite_haze_hash(id + float2(1.0)) * 6.2831853;
    float wa = max(0.5 - dot(a, a), 0.0);
    float wb = max(0.5 - dot(b, b), 0.0);
    float wc = max(0.5 - dot(c, c), 0.0);
    float2 sum = float2(cos(na) * a.x + sin(na) * a.y, cos(na) * a.y - sin(na) * a.x) * (wa * wa * wa * wa) + float2(cos(nb) * b.x + sin(nb) * b.y, cos(nb) * b.y - sin(nb) * b.x) * (wb * wb * wb * wb) + float2(cos(nc) * c.x + sin(nc) * c.y, cos(nc) * c.y - sin(nc) * c.x) * (wc * wc * wc * wc);
    return clamp(float2(0.5) + sum * 49.5, float2(0.0), float2(1.0));
}

static float ae3d_shaders_pane_ramp(float x, float apart) {
    if (x >= apart) {
        return x;
    }
    if (x <= -apart) {
        return 0.0;
    }
    return (x + apart) * (x + apart) / (4.0 * apart);
}

static OnSheet ae3d_shaders_pane_marks_over(float2 uv, float wide, texture2d<float> surface_map, sampler ae_smp_surface_map, constant DrawMaterial& material) {
    if (float2(float(surface_map.get_width()), float(surface_map.get_height())).y < 270.0) {
        return OnSheet{0.0, 0.0, float3(0.0)};
    }
    float x = clamp(uv.x * 256.0 - 0.5, 0.0, 255.0);
    float y = clamp(uv.y * 144.0 - 0.5, 0.0, 143.0);
    float x0 = floor(x);
    float y0 = floor(y);
    float x1 = min(x0 + 1.0, 255.0);
    float y1 = min(y0 + 1.0, 143.0);
    float4 first = surface_map.read(uint2(int2(float2(x0 + 0.5, y0 + 129.5))), 0);
    float4 mark = mix(mix(first, surface_map.read(uint2(int2(float2(x1 + 0.5, y0 + 129.5))), 0), x - x0), mix(surface_map.read(uint2(int2(float2(x0 + 0.5, y1 + 129.5))), 0), surface_map.read(uint2(int2(float2(x1 + 0.5, y1 + 129.5))), 0), x - x0), y - y0);
    if (mark.y <= 0.0) {
        return OnSheet{mark.x * 0.3, 0.0, float3(0.0)};
    }
    float2 p = float2(uv.x * material.sheet.x, uv.y * material.sheet.y);
    float own = floor(first.z * 255.0 + 0.5);
    float2 coarse = ae3d_shaders_pane_grit(float2(p.x * 0.8776 - p.y * 0.4794, p.x * 0.4794 + p.y * 0.8776) * 700.0 + float2(3.7 + own * 5.31, 11.1 + own * 3.17));
    float2 fine = ae3d_shaders_pane_grit(float2(-0.3233 * p.x - 0.9463 * p.y, 0.9463 * p.x - 0.3233 * p.y) * 1900.0 + float2(27.3 + own * 2.73, 8.9 + own * 7.19));
    float2 blotch = ae3d_shaders_pane_grit(float2(p.x * 0.4536 - p.y * 0.8912, p.x * 0.8912 + p.y * 0.4536) * 70.0 + float2(5.3 + own * 4.57, 2.1 + own * 6.83));
    float seen_coarse = exp(-(wide * wide * 490000.0));
    float seen_fine = exp(-(wide * wide * 3610000.0));
    float seen_patch = exp(-(wide * wide * 4900.0));
    float grains = 2.0 * mark.y - 0.5 + (coarse.x - 0.5) * (0.35 * seen_coarse) + (fine.x - 0.5) * (0.25 * seen_fine) + (blotch.x - 0.5) * (0.4 * seen_patch);
    float lost = 0.175 * (1.0 - seen_coarse) + 0.125 * (1.0 - seen_fine) + 0.2 * (1.0 - seen_patch);
    float thick = clamp(mark.y * 0.35 + 0.65 * (ae3d_shaders_pane_ramp(grains, lost) - ae3d_shaders_pane_ramp(grains - 1.0, lost)), 0.0, 1.0);
    return OnSheet{mark.x * 0.3, thick, surface_map.read(uint2(int2(float2(0.5, 273.5))), 0).rgb};
}

static float4 ae3d_shaders_pane_drop_word(float at, texture2d<float> surface_map, sampler ae_smp_surface_map) {
    return surface_map.read(uint2(int2(float2(ae_mod(at, 256.0) + 0.5, floor(at / 256.0) + 0.5))), 0);
}

static float ae3d_shaders_pane_word(float low, float high) {
    return floor(low * 255.0 + 0.5) + 256.0 * floor(high * 255.0 + 0.5);
}

static DropHere ae3d_shaders_pane_drop_over(float2 uv, float across, texture2d<float> surface_map, sampler ae_smp_surface_map) {
    float2 p = float2(uv.x * across, uv.y);
    float2 off = float2(0.0, 0.0);
    float radius = 0.0;
    float steep = 0.87;
    float share = 1.0;
    float top = 0.0;
    float cell = 12288.0 + 4.0 * (min(floor(uv.y * 54.0), 53.0) * 96.0 + min(floor(uv.x * 96.0), 95.0));
    float4 two = float4(0.0);
    float k = 0.0;
    while (k < 8.0) {
        float one = 0.0;
        if (ae_mod(k, 2.0) < 0.5) {
            two = ae3d_shaders_pane_drop_word(cell + k * 0.5, surface_map, ae_smp_surface_map);
            one = ae3d_shaders_pane_word(two.x, two.y);
        } else {
            one = ae3d_shaders_pane_word(two.z, two.w);
        }
        if (one < 0.5) {
            break;
        }
        k = k + 1.0;
        float from = (one - 1.0) * 3.0;
        float4 place = ae3d_shaders_pane_drop_word(from, surface_map, ae_smp_surface_map);
        float4 size = ae3d_shaders_pane_drop_word(from + 1.0, surface_map, ae_smp_surface_map);
        float broad = ae3d_shaders_pane_word(size.x, size.y) * (0.5 / 65535.0);
        float reach = ae3d_shaders_pane_word(size.z, size.w) * (0.5 / 65535.0);
        float2 rel = p - float2((ae3d_shaders_pane_word(place.x, place.y) * (1.25 / 65535.0) - 0.125) * across, ae3d_shaders_pane_word(place.z, place.w) * (1.25 / 65535.0) - 0.125);
        if (broad <= 0.0 || dot(rel, rel) > reach * reach * 2.09) {
            continue;
        }
        float4 way = ae3d_shaders_pane_drop_word(from + 2.0, surface_map, ae_smp_surface_map);
        float heading = ae3d_shaders_pane_word(way.x, way.y) * (6.2831853 / 65536.0);
        float wx = cos(heading);
        float wy = sin(heading);
        float along = (rel.x * wx + rel.y * wy) / reach;
        float beside = (rel.y * wx - rel.x * wy) / (broad * (1.0 + 0.35 * along * (1.0 - broad / reach)));
        float round2 = max(along * along + beside * beside, 0.000001);
        float lobes = (fract(way.w * 37.0) * 2.0 - 1.0) * along * beside * 2.0 / round2 + (fract(way.w * 91.0) * 2.0 - 1.0) * along * (along * along - 3.0 * beside * beside) / (round2 * sqrt(round2));
        float told = floor(way.z * 255.0 + 0.5);
        bool running = told > 127.5;
        float stays = running ? (told - 128.0) / 127.0 : 1.0;
        float uneven = 1.0 + 0.26 * lobes * stays;
        float r2 = round2 * uneven;
        if (r2 < 1.0 && (1.0 - r2) * broad * stays > top) {
            top = (1.0 - r2) * broad * stays;
            off = float2(along * wx - beside * wy, along * wy + beside * wx) * sqrt(uneven);
            radius = broad;
            share = stays;
            float leans = running ? 1.0 : told / 127.0;
            steep = 0.87 + 0.1 * leans * along;
        }
    }
    return DropHere{off, radius, steep, share};
}

static OnGlass ae3d_shaders_lit_drop_on_glass(float2 uv, float2 uv_dx, float2 uv_dy, float3 p_dx, float3 p_dy, float3 n, float3 view_dir, texture2d<float> surface_map, sampler ae_smp_surface_map, constant DrawMaterial& material, float3 Normal) {
    OnGlass dry = ae3d_shaders_lit_dry_glass(n);
    float wide = sqrt(length(cross(p_dx, p_dy)));
    float laid = uv_dx.x * uv_dy.y - uv_dx.y * uv_dy.x;
    float turned = laid < 0.0 ? -1.0 : 1.0;
    float2 at = uv;
    if (material.sheet_faces != 0.0) {
        float3 flat_ = cross(p_dx, p_dy);
        if (abs(laid) * material.sheet.x * material.sheet.y < 0.2 * wide * wide) {
            return dry;
        }
        if (dot(flat_, view_dir) * dot(flat_, Normal) <= 0.0) {
            return dry;
        }
        float3 along = normalize((p_dx * uv_dy.y - p_dy * uv_dx.y) * turned);
        float3 down = normalize((p_dy * uv_dx.x - p_dx * uv_dy.x) * turned);
        if (dot(cross(along, down), Normal) * material.sheet_faces < 0.0) {
            float3 aside = (n * dot(n, view_dir) - view_dir) / max(material.glass_ior, 1.0);
            float3 on = aside * (abs(material.sheet_faces) / sqrt(max(1.0 - dot(aside, aside), 0.1)));
            at = uv + float2(dot(on, along) / material.sheet.x, dot(on, down) / material.sheet.y);
        }
    }
    if (at.x < 0.0 || at.x > 1.0 || at.y < 0.0 || at.y > 1.0) {
        return dry;
    }
    OnSheet mark = ae3d_shaders_pane_marks_over(at, wide, surface_map, ae_smp_surface_map, material);
    OnGlass marked = OnGlass{n, float2(0.0, 0.0), 0.0, 0.0, float3(0.0), float3(0.0), 0.0, n, mark.veil, mark.thick, mark.dust};
    if (wide >= 0.0015) {
        return marked;
    }
    DropHere here = ae3d_shaders_pane_drop_over(at, material.sheet.x / material.sheet.y, surface_map, ae_smp_surface_map);
    if (here.radius <= 0.0) {
        return marked;
    }
    float r = min(length(here.off), 1.0);
    float lean = min(r * here.steep, 0.98);
    float3 u_way = normalize((p_dx * uv_dy.y - p_dy * uv_dx.y) * turned);
    float3 v_way = normalize((p_dy * uv_dx.x - p_dx * uv_dy.x) * turned);
    float3 off = (u_way * here.off.x + v_way * here.off.y) / max(length(here.off), 0.0001);
    float facing = sqrt(1.0 - lean * lean);
    float edge = 1.0 - smoothstep(max(1.0 - 1.5 * wide / (here.radius * material.sheet.y), 0.0), 1.0, r);
    return OnGlass{normalize(n * facing + off * lean), here.off, here.steep, wide / (here.radius * material.sheet.y), u_way, v_way, here.share * edge * (1.0 - smoothstep(0.0008, 0.0015, wide)), n, mark.veil, mark.thick, mark.dust};
}

static bool ae3d_shaders_lit_ways_told(float held) {
    float kind = held > 7.5 ? held - 8.0 : held;
    return abs(kind - 1.0) < 0.5 || kind > 2.5;
}

static float ae3d_shaders_lit_sign_or_one(float x) {
    if (x < 0.0) {
        return 0.0 - 1.0;
    }
    return 1.0;
}

static Grain ae3d_shaders_lit_grain_of(float3 normal, float2 uv, float brush, float4 aniso, float3 told, float3 FragPos) {
    if (brush == 0.0 && aniso.x <= 0.0) {
        return Grain{float3(0.0), 0.0};
    }
    Frame basis = ae3d_shaders_lit_cotangent_frame(normal, FragPos, uv);
    float3 axis = basis.tangent;
    if (brush < 0.0) {
        axis = basis.bitangent;
    }
    float strength = abs(brush);
    if (aniso.x > 0.0) {
        strength = aniso.x;
        float2 twice = float2(aniso.y, aniso.z);
        if (ae3d_shaders_lit_ways_told(aniso.w)) {
            float2 at = told.xy * 2.0 - float2(1.0, 1.0);
            float size = sqrt(at.x * at.x + at.y * at.y);
            strength = strength * min(size, 1.0);
            if (size > 0.001) {
                float2 q = at / size;
                twice = float2(q.x * twice.x - q.y * twice.y, q.x * twice.y + q.y * twice.x);
            }
        }
        float3 side = basis.bitangent * rsqrt(max(dot(basis.bitangent, basis.bitangent), 0.00000001));
        float3 ahead = basis.tangent * rsqrt(max(dot(basis.tangent, basis.tangent), 0.00000001));
        axis = ahead * sqrt(max(0.5 + 0.5 * twice.x, 0.0)) + side * (ae3d_shaders_lit_sign_or_one(twice.y) * sqrt(max(0.5 - 0.5 * twice.x, 0.0)));
    }
    if (dot(axis, axis) <= 0.000001) {
        return Grain{float3(0.0), 0.0};
    }
    return Grain{normalize(axis), strength};
}

static float ae3d_shaders_lit_film_rough(float variance, constant DrawMaterial& material) {
    return sqrt(sqrt(material.wet_roughness * material.wet_roughness * material.wet_roughness * material.wet_roughness + 2.0 * variance));
}

static float2 ae3d_shaders_lit_dry_kept(float3 b, float3 FragPos, constant WorldState& world) {
    float2 kept = float2(0.0, 1.0);
    int i = 0;
    while (i < 4) {
        if (i >= world.dry_count) {
            break;
        }
        float4 r0 = world.dry[i * 3];
        float4 r1 = world.dry[i * 3 + 1];
        float4 r2 = world.dry[i * 3 + 2];
        float3 ax = r1.xyz;
        float3 ay = r2.xyz;
        float3 az = cross(ax, ay);
        float3 from = FragPos - r0.xyz;
        float3 way = b - FragPos;
        float3 o = float3(dot(from, ax), dot(from, ay), dot(from, az));
        float3 d0 = float3(dot(way, ax), dot(way, ay), dot(way, az));
        float3 d = float3(abs(d0.x) < 0.000001 ? 0.000001 : d0.x, abs(d0.y) < 0.000001 ? 0.000001 : d0.y, abs(d0.z) < 0.000001 ? 0.000001 : d0.z);
        float3 h = float3(r0.w, r1.w, r2.w);
        float3 t0 = (float3(0.0) - h - o) / d;
        float3 t1 = (h - o) / d;
        float3 lo = min(t0, t1);
        float3 hi = max(t0, t1);
        float enters = max(max(lo.x, lo.y), lo.z);
        float leaves = min(min(hi.x, hi.y), hi.z);
        if (enters < leaves && enters < kept.y && leaves > kept.x) {
            if (enters - kept.x >= kept.y - leaves) {
                kept = float2(kept.x, enters);
            } else {
                kept = float2(leaves, kept.y);
            }
        }
        i = i + 1;
    }
    return kept;
}

static bool ae3d_shaders_lit_in_the_open(float3 FragPos, constant WorldState& world) {
    float2 kept = ae3d_shaders_lit_dry_kept(FragPos + float3(0.0, 0.02, 0.0), FragPos, world);
    return kept.y > kept.x;
}

static float3 ae3d_shaders_lit_rain_rings(float2 p, float2 dx, float2 dy, constant WorldState& world) {
    float much = 10927.0;
    float a = much * dot(dx, dx);
    float b = much * dot(dy, dy);
    float2 slope = float2(0.0);
    if (min(a, b) < 4.0) {
        int i = 0;
        while (i < 4) {
            float2 at = p * 4.0 + float2(0.37, 0.61) * float(i);
            float2 cell = floor(at);
            float t = world.rain_clock * 2.0 + ae3d_shaders_lit_cloud_hash(float3(cell.x, cell.y, float(i)));
            float turn = floor(t);
            float age = (t - turn) * 0.5;
            float drop = ae3d_shaders_lit_cloud_hash(float3(cell.x + 131.0 * turn, cell.y, float((i + 4))));
            if (drop * 25.0 < world.rain_rate && age < 0.34) {
                float2 off = (at - cell - float2(0.3) - float2(fract(drop * 97.0), fract(drop * 7919.0)) * 0.4) * 0.25;
                float far = max(length(off), 0.0005);
                float2 away = off / far;
                float x = (far - 0.22 * age) / 0.017;
                if (abs(x) < 1.6) {
                    float seen_x = dot(dx, away);
                    float seen_y = dot(dy, away);
                    float left = 1.0 - age / 0.34;
                    slope = slope + away * (0.35 * left * left * exp(-1.5 * x * x - much * (seen_x * seen_x + seen_y * seen_y)) * sin(6.2831853 * x));
                }
            }
            i = i + 1;
        }
    }
    float shown = exp(-2.0 * min(a, b)) / sqrt(1.0 + 6.2831853 * abs(a - b));
    return float3(slope.x, slope.y, 0.000376 * world.rain_rate / 25.0 * (1.0 - shown));
}

static float ae3d_shaders_lit_water_depth_hook(HookWater w) {
    return w.depth;
}

static float ae3d_shaders_lit_pool_share(float k, float omega, float depth) {
    float e = exp(2.0 * min(k * depth, 10.0));
    float slowed = omega * sqrt((e - 1.0) / (e + 1.0));
    return 1.0 / (1.0 + 2.0 * e * sqrt(125000.0 * slowed) / (k * (e * e - 1.0)));
}

static float3 ae3d_shaders_lit_pool_waves(float2 p, float2 dx, float2 dy, float depth, constant WorldState& world) {
    float2 slope = float2(0.0);
    float left = 0.0;
    float part = 0.00235 * pow(max(world.rain_rate, 0.0), 0.53);
    float along_x = dot(dx, dx);
    float along_y = dot(dy, dy);
    for (int b = 0; b < 3; b += 1) {
        float k = 132.6;
        float omega = 38.35;
        float c = 0.8253;
        float s = 0.5646;
        if (b == 1) {
            k = 197.1;
            omega = 49.91;
            c = 0.0707;
            s = 0.9975;
        }
        if (b == 2) {
            k = 265.3;
            omega = 62.97;
            c = -0.7374;
            s = 0.6755;
        }
        float here = part * ae3d_shaders_lit_pool_share(k, omega, depth);
        float much = 0.08 * k * k;
        float wide = much * along_x;
        float deep = much * along_y;
        float shown = exp(-2.0 * min(wide, deep)) / sqrt(1.0 + 6.2831853 * abs(wide - deep));
        left = left + 0.5 * here * (1.0 - shown);
        if (min(wide, deep) < 4.0) {
            float cells = k / 13.823;
            float2 at = float2(p.x * c - p.y * s, p.x * s + p.y * c) * cells + float2(17.3, 5.1) * float(b);
            float2 low = floor(at);
            float2 in_cell = (at - low) * 1.5707963;
            float high = 2.0 * sqrt(here);
            float e = exp(2.0 * min(k * depth, 10.0));
            float slowed = omega * sqrt((e - 1.0) / (e + 1.0));
            for (int q = 0; q < 4; q += 1) {
                float right = float((q & 1));
                float up = float((q >> 1));
                float weight = (right > 0.5 ? sin(in_cell.x) : cos(in_cell.x)) * (up > 0.5 ? sin(in_cell.y) : cos(in_cell.y));
                float2 corner = low + float2(right, up);
                float t = world.rain_clock * 1.25 + ae3d_shaders_lit_cloud_hash(float3(corner.x, corner.y, float((b + 11))));
                float turn = floor(t);
                float age = t - turn;
                float drop = ae3d_shaders_lit_cloud_hash(float3(corner.x + 131.0 * turn, corner.y, float((b + 17))));
                float2 off = (at - corner - (float2(fract(drop * 97.0), fract(drop * 7919.0)) - float2(0.5)) * 2.4) / cells;
                float far = max(length(off), 0.0005);
                float2 away = off / far;
                float2 way = float2(away.x * c + away.y * s, away.y * c - away.x * s);
                float seen_x = dot(dx, way);
                float seen_y = dot(dy, way);
                float own = 0.82 + 0.36 * fract(drop * 613.0);
                float turned = k * own * far - slowed * age * 0.8 + 6.2831853 * fract(drop * 97.0);
                slope = slope + way * (high * weight * sin(3.1415927 * age) * min(0.4 * k * far, 1.0) * exp(0.0 - much * (seen_x * seen_x + seen_y * seen_y)) * sin(turned));
            }
        }
    }
    return float3(slope.x, slope.y, left);
}

static float3 ae3d_shaders_lit_sent_on(float3 f0, float ndotv, float rough, constant Surface& shading, texture2d<float> brdf_lut, sampler ae_smp_brdf_lut) {
    if (shading.multiple_scattering == 0) {
        return float3(1.0);
    }
    float2 ab = brdf_lut.sample(ae_smp_brdf_lut, float2(ndotv, rough), level(0.0)).xy;
    return float3(1.0) + f0 * (1.0 / clamp(ab.x + ab.y, 0.1, 1.0) - 1.0);
}

static float2 ae3d_shaders_lit_grain_lobe(float roughness, float brush, float aniso, float strength) {
    float alpha = roughness * roughness;
    if (aniso > 0.0) {
        return float2(mix(alpha, 1.0, strength * strength), alpha);
    }
    float aspect = sqrt(1.0 - 0.9 * abs(brush));
    return float2(alpha / aspect, alpha * aspect);
}

static float3 ae3d_shaders_lit_grain_normal(float3 n, float3 v, Grain grain, float rough) {
    if (grain.strength <= 0.0) {
        return n;
    }
    float3 across = cross(n, grain.along);
    float3 facing = cross(cross(across, v), across);
    float left = 1.0 - grain.strength * (1.0 - rough);
    float kept = left * left * left * left;
    return normalize(facing * (1.0 - kept) + n * kept);
}

static float ae3d_shaders_lit_ray_shadow_factor(float3 normal, float3 frag_pos, float mapped, instance_acceleration_structure scene, const device float4* cuts, constant WorldState& world, constant Surface& shading, constant Eye& eye, float4 ae_frag_coord) {
    float3 surface = normalize(normal);
    float3 to_light = normalize(-world.shadow_direction);
    if (dot(surface, to_light) <= 0.0 || mapped <= min(1.0, shading.shadow_intensity)) {
        return shading.shadow_intensity;
    }
    float3 origin = frag_pos + surface * clamp(length(frag_pos) * 0.000002, 0.004, 0.02);
    if (world.sun_angle <= 0.0) {
        if (ae3d_shaders_lit_ray_blocked(origin, to_light, scene, cuts)) {
            return shading.shadow_intensity;
        }
        return 1.0;
    }
    float3 side = normalize(cross(to_light, abs(to_light.y) < 0.9 ? float3(0.0, 1.0, 0.0) : float3(1.0, 0.0, 0.0)));
    float3 up = cross(side, to_light);
    float spread = tan(world.sun_angle);
    float2 pixel = ae_frag_coord.xy;
    float grain = fract(52.9829189 * fract(0.06711056 * pixel.x + 0.00583715 * pixel.y));
    float turn = 6.2831853 * fract(grain + float(eye.ray_frame) * 0.6180339887);
    float ring = fract(52.9829189 * fract(0.00583715 * pixel.x + 0.06711056 * pixel.y) + float(eye.ray_frame) * 0.7548776662);
    int taps = clamp(world.sun_rays, 1, 4);
    float share = 1.0 / float(taps);
    float blocked = 0.0;
    for (int i = 0; i < taps; i += 1) {
        float radius = spread * sqrt((float(i) + ring) * share);
        float angle = float(i) * 2.3999632 + turn;
        float3 direction = normalize(to_light + side * (radius * cos(angle)) + up * (radius * sin(angle)));
        if (ae3d_shaders_lit_ray_blocked(origin, direction, scene, cuts)) {
            blocked = blocked + 1.0;
        }
    }
    return mix(1.0, shading.shadow_intensity, blocked * share);
}

static float ae3d_shaders_lit_parallax_shadow(int layered, float4 w, Parallax at, float2 dx, float2 dy, float3 normal, float3 to_light, float3 dpx, float3 dpy, texture2d<float> surface_map, sampler ae_smp_surface_map, texture2d_array<float> layer_maps, sampler ae_smp_layer_maps, constant DrawMaterial& material) {
    float rise = dot(to_light, normal);
    if (rise <= 0.02 || material.parallax.x <= 0.0) {
        return 1.0;
    }
    float3 perp_y = cross(dpy, normal);
    float3 perp_x = cross(normal, dpx);
    float det = dot(dpx, perp_y);
    if (abs(det) < 0.0000000001) {
        return 1.0;
    }
    float3 grad_u = (perp_y * dx.x + perp_x * dy.x) / det;
    float3 grad_v = (perp_y * dx.y + perp_x * dy.y) / det;
    float2 span = float2(dot(grad_u, to_light), dot(grad_v, to_light)) / rise * material.parallax.x;
    int n = int((material.parallax_steps.z + 0.5));
    float climb = (1.0 - at.height) / max(float(n), 1.0);
    float lit = 1.0;
    for (int k = 1; k < 33; k += 1) {
        if (k > n) {
            break;
        }
        float up = climb * float(k);
        float h = ae3d_shaders_lit_height_at(layered, w, at.uv + span * up, dx, dy, surface_map, ae_smp_surface_map, layer_maps, ae_smp_layer_maps, material);
        float over = h - (at.height + up);
        lit = min(lit, 1.0 - clamp(over * 8.0, 0.0, 1.0));
    }
    return lit;
}

static float3 ae3d_shaders_lit_calculate_clearcoat(float3 n, float3 v, float3 l, float3 h, float rough) {
    float wide = max(rough, 0.08);
    float3 f = ae3d_shaders_lit_fresnel_schlick(max(dot(h, v), 0.0), float3(0.04), 1.0);
    return f * (ae3d_shaders_lit_distribution_ggx(n, h, wide) * ae3d_shaders_lit_visibility_smith(max(dot(n, v), 0.0), max(dot(n, l), 0.0), wide));
}

static float ae3d_shaders_lit_coat_fresnel(float c) {
    return 0.04 + 0.96 * pow(1.0 - clamp(c, 0.0, 1.0), 5.0);
}

static float3 ae3d_shaders_lit_calculate_sheen(float3 n, float3 v, float3 l, float3 h, constant Surface& shading) {
    if (shading.sheen == 0) {
        return float3(0.0);
    }
    float ndoth = max(dot(n, h), 0.0);
    float d = (2.0 + shading.sheen_roughness) * pow(ndoth, shading.sheen_roughness) / (2.0 * 3.14159265359);
    return shading.sheen_colour * d * 0.25;
}

static float3 ae3d_shaders_lit_calculate_transmission(float3 n, float3 v, float3 l, float3 base_colour, constant Surface& shading) {
    if (shading.transmission == 0) {
        return float3(0.0);
    }
    float ndotv = max(dot(n, v), 0.0);
    float ndotl = max(dot(n, l), 0.0);
    float f0 = 0.04;
    float fresnel = f0 + (1.0 - f0) * pow(1.0 - ndotv, 5.0);
    float transmission = (1.0 - fresnel) * shading.transmission_factor;
    float3 transmitted = base_colour * transmission * ndotl;
    float3 scattering = base_colour * transmission * 0.1;
    return transmitted + scattering;
}

static float3 ae3d_shaders_lit_apply_energy_conservation(float3 diffuse, float3 specular, float3 clearcoat, float3 sheen, constant Surface& shading) {
    if (shading.energy_conservation == 0) {
        return diffuse + specular + clearcoat + sheen;
    }
    float3 total = diffuse + specular + clearcoat + sheen;
    float most = max(max(total.x, total.y), total.z);
    if (most > 1.0) {
        return total / most;
    }
    return total;
}

static DirectLight ae3d_shaders_lit_direct_light(WorldLight l, float3 norm, float3 view_dir, float3 albedo, float3 f0, float f90, float ndotv, float adjusted_roughness, float metallic, float3 again, float coat, float coat_rough, float3 coat_n, float2 lobe, float3 grain, float3 FragPos, constant Surface& shading, constant DrawMaterial& material) {
    float3 adjusted_colour = l.colour * ae3d_shaders_lit_kelvin_to_rgb(l.temperature);
    float3 light_dir = float3(0.0);
    float attenuation = 1.0;
    if (l.kind == 1) {
        light_dir = normalize(l.direction);
    } else {
        float3 light_vec = l.position - FragPos;
        float dist = length(light_vec);
        light_dir = light_vec / dist;
        attenuation = 1.0 / (l.constant_ + l.linear * dist + l.quadratic * dist * dist);
        if (l.kind == 2) {
            float on_axis = dot(-light_dir, normalize(l.direction));
            attenuation = attenuation * smoothstep(l.cos_outer, l.cos_inner, on_axis);
        }
    }
    float3 halfway = normalize(light_dir + view_dir);
    float3 radiance = adjusted_colour * l.intensity * attenuation;
    float ndotl_raw = dot(norm, light_dir);
    float hdotv = clamp(dot(halfway, view_dir), 0.001, 1.0);
    float ndotl = max(ndotl_raw, 0.0);
    float ndf = ae3d_shaders_lit_distribution_ggx(norm, halfway, adjusted_roughness);
    float clear = ae3d_shaders_lit_visibility_smith(ndotv, ndotl, adjusted_roughness);
    if (dot(grain, grain) > 0.5) {
        float3 across = cross(norm, grain);
        float ax = lobe.x;
        float ay = lobe.y;
        float ht = dot(halfway, grain) / ax;
        float hb = dot(halfway, across) / ay;
        float hn = max(dot(halfway, norm), 0.0);
        float d = ht * ht + hb * hb + hn * hn;
        ndf = 1.0 / max(3.14159265 * ax * ay * d * d, 0.00000001);
        float lv = length(float3(ax * dot(grain, view_dir), ay * dot(across, view_dir), ndotv));
        float ll = length(float3(ax * dot(grain, light_dir), ay * dot(across, light_dir), ndotl));
        clear = 0.5 / max(ndotl * lv + ndotv * ll, 0.0000001);
    }
    float3 f = ae3d_shaders_lit_fresnel_schlick(hdotv, f0, f90);
    float3 ks = f;
    float3 kd0 = float3(1.0) - ks;
    float3 kd = kd0 * (1.0 - metallic);
    float3 specular0 = f * (ndf * clear);
    float3 clearcoat = float3(0.0);
    float under = 1.0;
    if (coat > 0.0) {
        float coat_l = max(dot(coat_n, light_dir), 0.0);
        clearcoat = ae3d_shaders_lit_calculate_clearcoat(coat_n, view_dir, light_dir, halfway, coat_rough) * (coat * coat_l);
        under = 1.0 - coat * ae3d_shaders_lit_coat_fresnel(hdotv);
    }
    float3 sheen = ae3d_shaders_lit_calculate_sheen(norm, view_dir, light_dir, halfway, shading);
    float3 transmission = ae3d_shaders_lit_calculate_transmission(norm, view_dir, light_dir, albedo, shading);
    float3 specular = specular0 * again;
    float hemisphere = max(ndotl_raw, 0.0);
    float kept = 1.0 - material.diffuse_transmission.w;
    float behind = max(-ndotl_raw, 0.0);
    float3 through = kd * albedo * material.diffuse_transmission.xyz * (material.diffuse_transmission.w * behind / 3.14159265359) * radiance * under;
    float3 lit = ae3d_shaders_lit_apply_energy_conservation(kd * albedo / 3.14159265359 * radiance * (hemisphere * under * kept), specular * radiance * (hemisphere * under), clearcoat * radiance, sheen * radiance * (hemisphere * under), shading) + transmission * under;
    return DirectLight{lit, through};
}

static float ae3d_shaders_lit_facet_flash(float3 n, float3 halfway, float3 grid, float scale, constant DrawMaterial& material) {
    float3 h = ae3d_shaders_lit_cell_random(floor(grid / scale));
    float area = scale * scale;
    if (h.x > material.glitter * area) {
        return 0.0;
    }
    float3 k = fract(h * 13.731 + h.yzx * 7.17);
    float3 facet = normalize(n * 0.6 + (k * 2.0 - float3(1.0)));
    return pow(max(dot(facet, halfway), 0.0), 900.0) / area;
}

static float3 ae3d_shaders_lit_glitter(float3 n, float3 v, WorldLight l_in, float3 FragPos, constant DrawMaterial& material) {
    float3 grid = FragPos * material.glitter_grains;
    float footprint = length(fwidth(grid));
    float3 l = normalize(l_in.direction);
    float lit = dot(n, l);
    if (lit <= 0.0 || footprint >= 256.0) {
        return float3(0.0);
    }
    float3 halfway = normalize(l + v);
    float level_ = floor(log2(max(footprint, 1.0)));
    float scale = exp2(level_);
    float flash = ae3d_shaders_lit_facet_flash(n, halfway, grid, scale, material);
    if (footprint > scale) {
        float next_flash = 0.0;
        if (level_ < 7.0) {
            next_flash = ae3d_shaders_lit_facet_flash(n, halfway, grid, scale * 2.0, material);
        }
        flash = mix(flash, next_flash, smoothstep(scale, scale * 2.0, footprint));
    }
    return l_in.colour * ae3d_shaders_lit_kelvin_to_rgb(l_in.temperature) * l_in.intensity * flash * lit * material.glitter_strength;
}

static float ae3d_shaders_lit_quad_place(float4 ae_frag_coord) {
    float2 at = ae3d_shaders_lit_quad_cell(ae_frag_coord);
    float2 own = floor(at) - floor(at * 0.5) * 2.0;
    return own.x + own.y * 2.0;
}

static float ae3d_shaders_lit_ray_lamp_factor(float3 lamp, instance_acceleration_structure scene, const device float4* cuts, float3 Normal, float3 FragPos, constant WorldState& world, constant Eye& eye, constant Surface& shading, float4 ae_frag_coord) {
    float3 surface = normalize(Normal);
    float3 to_lamp0 = lamp - FragPos;
    float span = length(to_lamp0);
    if (span < 0.05) {
        return 1.0;
    }
    float3 to_lamp = to_lamp0 / span;
    if (dot(surface, to_lamp) <= 0.0) {
        return 1.0;
    }
    float3 side = normalize(cross(to_lamp, abs(to_lamp.y) < 0.9 ? float3(0.0, 1.0, 0.0) : float3(1.0, 0.0, 0.0)));
    float3 up = cross(side, to_lamp);
    float2 pixel = ae_frag_coord.xy;
    float grain = fract(52.9829189 * fract(0.06711056 * pixel.x + 0.00583715 * pixel.y) + 0.71);
    float seed = fract(grain + float(eye.ray_frame) * 0.6180339887);
    float turn = 6.2831853 * seed;
    float reach = world.ray_lamp_radius * sqrt(fract(seed * 7.0));
    float3 spot = lamp + side * (reach * cos(turn)) + up * (reach * sin(turn));
    float3 toward = spot - FragPos;
    float far = length(toward);
    float3 direction = toward / far;
    float3 origin = FragPos + surface * clamp(length(FragPos) * 0.000002, 0.004, 0.02);
    if (ae3d_shaders_lit_ray_blocked_to(origin, direction, max(far - 0.6, 0.05), scene, cuts)) {
        return shading.shadow_intensity;
    }
    return 1.0;
}

static float ae3d_shaders_lit_lamp_hidden(ClusterLamp cl, instance_acceleration_structure scene, const device float4* cuts, float3 Normal, float3 FragPos, constant WorldState& world, constant Eye& eye, constant Surface& shading, float4 ae_frag_coord) {
    if (cl.skip_ray >= 1.0) {
        return 0.0;
    }
    WorldLight lamp = cl.light;
    float3 gap = lamp.position - FragPos;
    float far = length(gap);
    if (far >= cl.reach) {
        return 0.0;
    }
    if (lamp.kind == 2 && dot(normalize(-gap), normalize(lamp.direction)) < lamp.cos_outer) {
        return 0.0;
    }
    float falls = lamp.intensity / max(lamp.constant_ + lamp.linear * far + lamp.quadratic * far * far, 0.0001);
    if (falls * (1.0 - smoothstep(0.75 * cl.reach, cl.reach, far)) <= eye.least_light) {
        return 0.0;
    }
    return 1.0 - ae3d_shaders_lit_ray_lamp_factor(lamp.position, scene, cuts, Normal, FragPos, world, eye, shading, ae_frag_coord);
}

static float4 ae3d_shaders_lit_quad_lanes(int at, float x, float4 ae_frag_coord) {
    float a = at == 0 ? x : 0.0;
    float b = at == 1 ? x : 0.0;
    float c = at == 2 ? x : 0.0;
    float d = at == 3 ? x : 0.0;
    return float4(float3(ae3d_shaders_lit_quad_mean(a, ae_frag_coord), ae3d_shaders_lit_quad_mean(b, ae_frag_coord), ae3d_shaders_lit_quad_mean(c, ae_frag_coord)), ae3d_shaders_lit_quad_mean(d, ae_frag_coord)) * 4.0;
}

static float ae3d_shaders_lit_ray_occluded(instance_acceleration_structure scene, const device float4* cuts, float3 Normal, float3 FragPos, constant Eye& eye, constant WorldState& world, float4 ae_frag_coord) {
    float3 surface = normalize(Normal);
    float3 origin = FragPos + surface * clamp(length(FragPos) * 0.000002, 0.004, 0.02);
    float3 side = normalize(cross(surface, abs(surface.y) < 0.9 ? float3(0.0, 1.0, 0.0) : float3(1.0, 0.0, 0.0)));
    float3 up = cross(side, surface);
    float2 corner = floor(ae_frag_coord.xy * 0.5);
    float2 own = floor(ae_frag_coord.xy) - corner * 2.0;
    float tap = own.x + own.y * 2.0;
    float grain = fract(52.9829189 * fract(0.06711056 * corner.x + 0.00583715 * corner.y) + 0.37);
    float turn = 6.2831853 * fract(grain + float(eye.ray_frame) * 0.6180339887);
    float u = (tap + 0.5) / 4.0;
    float sin_theta = sqrt(u);
    float cos_theta = sqrt(1.0 - u);
    float angle = tap * 2.3999632 + turn;
    float3 direction = side * (cos(angle) * sin_theta) + up * (sin(angle) * sin_theta) + surface * cos_theta;
    float radial = fract(grain * 13.0 + float(eye.ray_frame) * 0.7548776662 + tap * 0.25);
    float limit = world.ray_occlusion - max(world.ray_occlusion - 0.12, 0.0) * (0.25 * radial);
    if (limit > 0.12 && ae3d_shaders_lit_ray_hit(origin, 0.12, direction, limit, scene, cuts)) {
        return 1.0;
    }
    return 0.0;
}

static float4 ae3d_shaders_lit_occlusion_read(float2 uv, float w, texture2d<float> occlusion_map, sampler ae_smp_occlusion_map) {
    float4 found = occlusion_map.sample(ae_smp_occlusion_map, uv);
    return abs(found.y - w) > 0.05 * w ? float4(0.0) : float4(float3(found.x, found.z, found.w), 1.0);
}

static float2 ae3d_shaders_lit_screen_occlusion(bool apart, constant Eye& eye, float4 ClipNow, float4 ClipPrev, texture2d<float> occlusion_map, sampler ae_smp_occlusion_map) {
    float4 clip_prev = eye.history >= 2 ? ClipNow : ClipPrev;
    if (eye.history == 0 || eye.history >= 2 && apart || clip_prev.w <= 0.0) {
        return float2(1.0);
    }
    float2 uv = clip_prev.xy / clip_prev.w * 0.5 + float2(0.5);
    if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
        return float2(1.0);
    }
    float2 half_ = float2(0.5) / float2(float(occlusion_map.get_width()), float(occlusion_map.get_height()));
    float4 sum = ae3d_shaders_lit_occlusion_read(uv + float2(half_.x, half_.y), clip_prev.w, occlusion_map, ae_smp_occlusion_map) + ae3d_shaders_lit_occlusion_read(uv + float2(-half_.x, half_.y), clip_prev.w, occlusion_map, ae_smp_occlusion_map) + ae3d_shaders_lit_occlusion_read(uv + float2(half_.x, -half_.y), clip_prev.w, occlusion_map, ae_smp_occlusion_map) + ae3d_shaders_lit_occlusion_read(uv - float2(half_.x, half_.y), clip_prev.w, occlusion_map, ae_smp_occlusion_map);
    return sum.y > 0.0 ? float2(sum.x / sum.y, sum.z / sum.w) : float2(1.0);
}

static float ae3d_shaders_lit_luminance(float3 c) {
    return dot(c, float3(0.2126, 0.7152, 0.0722));
}

static Lobe ae3d_shaders_lit_no_lobe() {
    return Lobe{float3(0.0), float3(0.0), 1.0, 0.0, 0.0, 1.0, 0, 0};
}

static int ae3d_shaders_glows_glows_step(int count) {
    return max((count + 8 - 1) / 8, 1);
}

static int ae3d_shaders_glows_glow_box(int first, int i) {
    return first + 1 + i * 5;
}

static float ae3d_shaders_glows_glow_share(float dense, float cover) {
    float x = dense * cover;
    return x / (1.0 + x);
}

static float ae3d_shaders_glows_glow_shown(float3 away, float3 n, float deep) {
    float a = abs(dot(away, n));
    if (a <= abs(deep)) {
        return 0.0;
    }
    return a;
}

static float3 ae3d_shaders_lit_mirror_specular(float3 n, float3 v, float3 l, float3 f0, float f90, float rough) {
    float3 h = normalize(v + l);
    float3 f = ae3d_shaders_lit_fresnel_schlick(clamp(dot(v, h), 0.0, 1.0), f0, f90);
    return f * (ae3d_shaders_lit_distribution_ggx(n, h, rough) * ae3d_shaders_lit_visibility_smith(max(dot(n, v), 0.0), max(dot(n, l), 0.0), rough));
}

static float ae3d_shaders_lit_lobe_dense(Lobe lobe, float3 way) {
    float low = dot(lobe.n, way);
    if (low <= 0.0) {
        return 0.0;
    }
    return ae3d_shaders_lit_mirror_specular(lobe.n, lobe.v, way, float3(lobe.f0), lobe.f90, lobe.rough).x * low / lobe.share;
}

static float ae3d_shaders_glows_glow_safe(float x) {
    if (abs(x) < 0.0000000001) {
        return 0.0000000001;
    }
    return x;
}

static BoxSeen ae3d_shaders_glows_glow_cover(int row, float3 from, float3 dir, const device float4* cuts) {
    float3 away = from - cuts[row].xyz;
    float3 x = cuts[(row + 2)].xyz;
    float3 y = cuts[(row + 3)].xyz;
    float3 z = cuts[(row + 4)].xyz;
    float3 nx = cross(y, z);
    float3 ny = cross(z, x);
    float3 nz = cross(x, y);
    float deep = dot(x, nx);
    float3 here = float3(dot(away, nx), dot(away, ny), dot(away, nz)) / deep;
    float3 goes = float3(ae3d_shaders_glows_glow_safe(dot(dir, nx) / deep), ae3d_shaders_glows_glow_safe(dot(dir, ny) / deep), ae3d_shaders_glows_glow_safe(dot(dir, nz) / deep));
    float3 middle = float3(0.0 - here.x / goes.x, 0.0 - here.y / goes.y, 0.0 - here.z / goes.z);
    float3 half_way = float3(1.0 / abs(goes.x), 1.0 / abs(goes.y), 1.0 / abs(goes.z));
    float3 near = middle - half_way;
    float3 far = middle + half_way;
    float into = max(near.x, max(near.y, near.z));
    float outof = min(far.x, min(far.y, far.z));
    if (into <= 0.0 || outof < into) {
        return BoxSeen{0.0, 0.0, 0.0};
    }
    float sx = ae3d_shaders_glows_glow_shown(away, nx, deep);
    float sy = ae3d_shaders_glows_glow_shown(away, ny, deep);
    float sz = ae3d_shaders_glows_glow_shown(away, nz, deep);
    float shows = sz;
    float leans = abs(goes.z);
    if (near.x >= near.y && near.x >= near.z) {
        shows = sx;
        leans = abs(goes.x);
    } else if (near.y >= near.z) {
        shows = sy;
        leans = abs(goes.y);
    }
    if (shows <= 0.0) {
        return BoxSeen{0.0, into, outof};
    }
    return BoxSeen{4.0 * leans * abs(deep) * (sx + sy + sz) / (shows * into * into), into, outof};
}

static float2 ae3d_shaders_lit_corner_place(float4 places, float2 bary) {
    int a = int(places.x);
    int b = int(places.y);
    int c = int(places.z);
    int d = int(places.w);
    float2 first = float2(float((a & 65535)), float(((a >> 16) + ((b & 255) << 8))));
    float2 second = float2(float((b >> 8)), float((c & 65535)));
    float2 third = float2(float(((c >> 16) + ((d & 255) << 8))), float((d >> 8)));
    return (first * (1.0 - bary.x - bary.y) + second * bary.x + third * bary.y) / 65535.0;
}

static float3 ae3d_shaders_skyprobe_oct_decode(float2 p) {
    float3 d = float3(p.x, 1.0 - abs(p.x) - abs(p.y), p.y);
    if (d.y < 0.0) {
        d = float3((1.0 - abs(d.z)) * (d.x >= 0.0 ? 1.0 : -1.0), d.y, (1.0 - abs(d.x)) * (d.z >= 0.0 ? 1.0 : -1.0));
    }
    return normalize(d);
}

static float3 ae3d_shaders_lit_packed_normal(int word, int levels) {
    int steps = levels + 1;
    return ae3d_shaders_skyprobe_oct_decode(float2(float((word % steps)), float((word / steps))) * (2.0 / float(levels)) - float2(1.0));
}

static float3 ae3d_shaders_lit_picture_texel(int first, int texel, const device float4* cuts) {
    int word = int(cuts[(first + (texel >> 2))][(texel & 3)]);
    float3 root = float3(float((word & 255)), float((word >> 8 & 255)), float((word >> 16))) / 255.0;
    return root * root;
}

static float3 ae3d_shaders_lit_small_picture(int start, int size, float2 uv, float wide, const device float4* cuts) {
    int w = size & 255;
    int h = size >> 8 & 255;
    int first = start;
    int level_ = clamp(int((log2(max(wide * max(float(w), float(h)), 1.0)) + 0.5)), 0, size >> 16);
    for (int i = 0; i < level_; i += 1) {
        first = first + (w * h + 3 >> 2);
        w = w > 1 ? w >> 1 : 1;
        h = h > 1 ? h >> 1 : 1;
    }
    float x = fract(uv.x) * float(w) - 0.5;
    float y = fract(uv.y) * float(h) - 0.5;
    int x0 = int(floor(x));
    int y0 = int(floor(y));
    int left = x0 < 0 ? w - 1 : x0;
    int right = x0 + 1 >= w ? 0 : x0 + 1;
    int over = (y0 < 0 ? h - 1 : y0) * w;
    int under = (y0 + 1 >= h ? 0 : y0 + 1) * w;
    float fx = fract(x);
    return mix(mix(ae3d_shaders_lit_picture_texel(first, over + left, cuts), ae3d_shaders_lit_picture_texel(first, over + right, cuts), fx), mix(ae3d_shaders_lit_picture_texel(first, under + left, cuts), ae3d_shaders_lit_picture_texel(first, under + right, cuts), fx), fract(y));
}

static float ae3d_shaders_lit_fog_beyond(float3 dir, float far, float3 FragPos, constant Eye& eye, constant Weather& weather) {
    if (weather.fog == 0) {
        return 0.0;
    }
    float eyes = distance(FragPos, eye.position);
    float rays = far;
    if (weather.fog_height.y > 0.0) {
        eyes = eyes * ae3d_shaders_lit_fog_height_share(eye.position, FragPos, weather);
        rays = rays * ae3d_shaders_lit_fog_height_share(FragPos, FragPos + dir * far, weather);
    }
    float h1 = smoothstep(weather.fog_start, weather.fog_end, eyes) * weather.fog_intensity;
    float h12 = smoothstep(weather.fog_start, weather.fog_end, eyes + rays) * weather.fog_intensity;
    return clamp((h12 - h1) / max(1.0 - h1, 0.0001), 0.0, 1.0);
}

static float4 ae3d_shaders_lit_air_column(int row, float fx, float fz, const device float4* cluster_lights) {
    return mix(mix(cluster_lights[row], cluster_lights[(row + 1)], fx), mix(cluster_lights[(row + 48)], cluster_lights[(row + 49)], fx), fz);
}

static float ae3d_shaders_lit_air_layer(float4 air, float from, float to) {
    if (air.x <= 0.0) {
        return 0.0;
    }
    float middle = air.y / air.x;
    float half_deep = sqrt(max((air.z / air.x - middle * middle) * 5.0, 0.0625));
    float under = clamp((from - middle) / half_deep * 0.5 + 0.5, 0.0, 1.0);
    float over = clamp((to - middle) / half_deep * 0.5 + 0.5, 0.0, 1.0);
    return air.x * (over * over * (3.0 - 2.0 * over) - under * under * (3.0 - 2.0 * under)) / (to - from);
}

static AirSeen ae3d_shaders_lit_air_between(float3 dir, float far, const device float4* cluster_lights, float3 FragPos, constant Reflections& reflections) {
    float rise = abs(dir.y) < 0.000001 ? 0.000001 : dir.y;
    float t0 = (reflections.air_low.y + reflections.air_cell.z - FragPos.y) / rise;
    float t1 = (reflections.air_low.y + reflections.air_cell.y - FragPos.y) / rise;
    float goes_in = max(min(t0, t1), 0.0);
    float comes_out = min(max(t0, t1), far);
    if (comes_out <= goes_in) {
        return AirSeen{1.0, 0.0};
    }
    float2 level_ = float2(abs(dir.x) < 0.000001 ? 0.000001 : dir.x, abs(dir.z) < 0.000001 ? 0.000001 : dir.z);
    float2 aside = float2(FragPos.x - reflections.air_low.x, FragPos.z - reflections.air_low.z) - float2(reflections.air_cell.x * 96.0);
    float level_run = length(level_);
    float2 here = abs(aside + level_ * goes_in);
    float2 there = abs(aside + level_ * comes_out);
    float furthest = max(max(here.x, here.y), max(there.x, there.y));
    float run = level_run * (comes_out - goes_in);
    float side = reflections.air_cell.x;
    int first = int(reflections.air_low.w);
    if (furthest > side * 23.5 || run > side * 16.0) {
        side = reflections.air_cell.x * 2.0;
        first = int(reflections.air_low.w) + 2304;
    }
    if (furthest > side * 23.5 || run > side * 16.0) {
        side = reflections.air_cell.x * 4.0;
        first = int(reflections.air_low.w) + 4608;
    }
    float2 s0 = (float2(0.0 - side * 23.5) - aside) / level_;
    float2 s1 = (float2(side * 23.5) - aside) / level_;
    goes_in = max(goes_in, max(min(s0.x, s1.x), min(s0.y, s1.y)));
    comes_out = min(comes_out, min(max(s0.x, s1.x), max(s0.y, s1.y)));
    if (comes_out <= goes_in) {
        return AirSeen{1.0, 0.0};
    }
    comes_out = min(comes_out, goes_in + side * 16.0 / level_run);
    int steps = clamp(int(ceil(level_run * (comes_out - goes_in) / side - 0.0001)), 1, 16);
    float pace = (comes_out - goes_in) / float(steps);
    float half_tall = max(abs(dir.y) * pace, 0.1) * 0.5;
    float left = 1.0;
    float stands = 0.0;
    for (int i = 0; i < 16; i += 1) {
        if (i >= steps) {
            break;
        }
        float along = goes_in + pace * (float(i) + 0.5);
        float2 ground = (aside + level_ * along) / side + float2(23.5);
        float gx = clamp(ground.x, 0.0, 46.999);
        float gz = clamp(ground.y, 0.0, 46.999);
        int row = first + int(floor(gz)) * 48 + int(floor(gx));
        float high = FragPos.y + dir.y * along - reflections.air_low.y;
        float4 air = ae3d_shaders_lit_air_column(row, fract(gx), fract(gz), cluster_lights);
        float depth = ae3d_shaders_lit_air_layer(air, high - half_tall, high + half_tall);
        if (reflections.air_cell.w > 1.5 && air.w > 0.0) {
            depth = depth + ae3d_shaders_lit_air_layer(ae3d_shaders_lit_air_column(row + 6912, fract(gx), fract(gz), cluster_lights), high - half_tall, high + half_tall);
        }
        float was = left;
        left = left * exp(0.0 - depth * pace);
        stands = stands + (was - left) * along;
    }
    return AirSeen{left, stands / max(1.0 - left, 0.000001)};
}

static float ae3d_shaders_lit_glow_left(Lobe lobe, int own, float3 from, float3 dir, float t, const device float4* cuts) {
    for (int i = 0; i < lobe.count; i += 1) {
        int row = ae3d_shaders_glows_glow_box(lobe.first, i);
        if (int(cuts[(row + 1)].z) != own) {
            continue;
        }
        BoxSeen box = ae3d_shaders_glows_glow_cover(row, from, dir, cuts);
        float slack = cuts[row].w * 0.01;
        if (box.cover > 0.0 && t > box.into - slack && t < box.outof + slack) {
            return ae3d_shaders_glows_glow_share(ae3d_shaders_lit_lobe_dense(lobe, dir), box.cover * float(ae3d_shaders_glows_glows_step(lobe.count)));
        }
    }
    return 1.0;
}

static float4 ae3d_shaders_lit_probes_reflection(float3 p, float3 r, float rough, constant Reflections& reflections, texture2d_array<float> reflection_maps, sampler ae_smp_reflection_maps) {
    float level_ = clamp(rough, 0.0, 1.0) * (6.0 - 1.0);
    float3 found = float3(0.0);
    float left = 1.0;
    for (int k = 0; k < 8; k += 1) {
        if (k < reflections.count && left > 0.001) {
            float3 lo = reflections.low[k].xyz;
            float3 hi = reflections.high[k].xyz;
            float inside = min(min(min(p.x - lo.x, hi.x - p.x), min(p.y - lo.y, hi.y - p.y)), min(p.z - lo.z, hi.z - p.z));
            if (inside > 0.0) {
                float w = clamp(inside / max(reflections.at[k].w, 0.0001), 0.0, 1.0);
                float3 safe = float3(ae3d_shaders_lit_sign_or_one(r.x) * max(abs(r.x), 0.00001), ae3d_shaders_lit_sign_or_one(r.y) * max(abs(r.y), 0.00001), ae3d_shaders_lit_sign_or_one(r.z) * max(abs(r.z), 0.00001));
                float3 far = max((hi - p) / safe, (lo - p) / safe);
                float reach = min(min(far.x, far.y), far.z);
                float3 d = normalize(p + r * reach - reflections.at[k].xyz);
                float3 c = reflection_maps.sample(ae_smp_reflection_maps, ae3d_shaders_lit_oct_uv(d, 256.0), uint(rint(reflections.low[k].w)), level(level_)).rgb;
                found = found + c * (w * left);
                left = left * (1.0 - w);
            }
        }
    }
    return float4(found, left);
}

static float3 ae3d_shaders_lit_scene_reflection(float3 p, float3 r, float rough, texture2d<float> sky_light, sampler ae_smp_sky_light, constant Reflections& reflections, texture2d_array<float> reflection_maps, sampler ae_smp_reflection_maps) {
    float3 sky = ae3d_shaders_lit_sky_reflection(r, rough, sky_light, ae_smp_sky_light);
    if (reflections.count <= 0) {
        return sky;
    }
    float4 probed = ae3d_shaders_lit_probes_reflection(p, r, rough, reflections, reflection_maps, ae_smp_reflection_maps);
    return probed.xyz + sky * probed.w;
}

static float4 ae3d_shaders_lit_mirror_hit(float3 n, float3 dir, Lobe lobe, float spread, float2 across, instance_acceleration_structure scene, const device float4* cuts, float3 FragPos, constant Reflections& reflections, const device float4* cluster_lights, constant WorldState& world, texture2d<float> sky_irradiance, sampler ae_smp_sky_irradiance, texture2d<float> sky_light, sampler ae_smp_sky_light, texture2d_array<float> reflection_maps, sampler ae_smp_reflection_maps) {
    float3 origin = FragPos + n * 0.004;
    intersection_query<triangle_data, instancing> q;
    q.reset(ray(origin, dir, 0.004, reflections.reach), scene, uint(4), ae_ray_params(0));
    while (q.next()) {
        if ((q.get_candidate_intersection_type() == intersection_type::triangle)) {
            if (!ae3d_shaders_lit_cut_through(int(q.get_candidate_user_instance_id()), int(q.get_candidate_primitive_id()), q.get_candidate_triangle_barycentric_coord(), cuts)) {
                q.commit_triangle_intersection();
            }
        }
    }
    if (!(q.get_committed_intersection_type() != intersection_type::none)) {
        return float4(float3(0.0, 0.0, 0.0), -1.0);
    }
    float4 entry = cuts[int(q.get_committed_user_instance_id())];
    if (entry.z <= 0.0) {
        return float4(float3(0.0, 0.0, 0.0), -1.0);
    }
    int each = entry.w < 0.0 ? 2 : 1;
    int row = int(abs(entry.w)) + int(q.get_committed_primitive_id()) * each;
    float4 corners = cuts[row];
    int tail = int(corners.w);
    int own = int(entry.z) + (tail & 63) * 2 * each;
    float4 surface = cuts[own];
    float4 glow = cuts[(own + 1)];
    float3 facet = normalize((ae3d_shaders_lit_packed_normal(tail >> 6, 511) * q.get_committed_world_to_object_transform()).xyz);
    float2 bary = q.get_committed_triangle_barycentric_coord();
    float3 local_n = ae3d_shaders_lit_packed_normal(int(corners.x), 4095) * (1.0 - bary.x - bary.y) + ae3d_shaders_lit_packed_normal(int(corners.y), 4095) * bary.x + ae3d_shaders_lit_packed_normal(int(corners.z), 4095) * bary.y;
    float3 normal = normalize((local_n * q.get_committed_world_to_object_transform()).xyz);
    if (dot(facet, dir) > 0.0) {
        facet = -facet;
        normal = -normal;
    }
    if (dot(normal, dir) >= 0.0) {
        normal = facet;
    }
    float t = q.get_committed_distance();
    if (each == 2) {
        float4 worn = cuts[(own + 2)];
        if (worn.y + worn.w > 0.0) {
            float4 over = cuts[(own + 3)];
            float2 at = ae3d_shaders_lit_corner_place(cuts[(row + 1)], bary) * over.xy;
            float wide = (across.x + across.y * t) * over.z / sqrt(max(abs(dot(facet, dir)), 0.05));
            if (worn.y > 0.0) {
                surface = float4(surface.xyz * ae3d_shaders_lit_small_picture(int((entry.y + worn.x)), int(worn.y), at, wide, cuts), surface.w);
            }
            if (worn.w > 0.0) {
                glow = float4(glow.xyz * ae3d_shaders_lit_small_picture(int((entry.y + worn.z)), int(worn.w), at, wide, cuts), glow.w);
            }
        }
    }
    float3 hit = origin + dir * t + facet * 0.004;
    float3 light = sky_irradiance.sample(ae_smp_sky_irradiance, ae3d_shaders_lit_oct_uv(normal, 16.0), level(0.0)).rgb;
    int gloss = int(glow.w);
    float rough = float((gloss & 255)) / 255.0;
    float head_on = float((gloss >> 8 & 255)) / 255.0;
    float3 f0 = mix(float3(head_on * head_on), surface.xyz, surface.w);
    float f90 = 1.0 - float((gloss >> 16)) / 255.0 * (1.0 - surface.w);
    float width = clamp(sqrt(rough * rough + spread * spread), 0.08, 1.0);
    float3 spec = float3(0.0);
    if (world.light_count > 0 && world.lights[0].kind == 1 && world.lights[0].intensity > 0.0) {
        float3 toward = normalize(world.lights[0].direction);
        float facing = dot(normal, toward);
        if (facing > 0.0 && (dot(facet, toward) <= 0.0 || !ae3d_shaders_lit_ray_hit(hit, 0.004, toward, 10000.0, scene, cuts))) {
            float3 sun = world.lights[0].colour * ae3d_shaders_lit_kelvin_to_rgb(world.lights[0].temperature) * (world.lights[0].intensity * facing);
            light = light + sun;
            spec = spec + sun * ae3d_shaders_lit_mirror_specular(normal, -dir, toward, f0, f90, width);
        }
    }
    for (int i = 0; i < reflections.lamp_limit; i += 1) {
        ClusterLamp cl = ae3d_shaders_lit_clustered_light(i, cluster_lights);
        WorldLight lamp = cl.light;
        float3 gap = lamp.position - hit;
        float dist = length(gap);
        if (dist <= 0.008 || dist >= cl.reach) {
            continue;
        }
        float3 toward_lamp = gap / dist;
        float cosine = dot(normal, toward_lamp);
        if (cosine <= 0.0) {
            continue;
        }
        float power = lamp.intensity * cosine / max(lamp.constant_ + lamp.linear * dist + lamp.quadratic * dist * dist, 0.0001);
        if (lamp.kind == 2) {
            power = power * smoothstep(lamp.cos_outer, lamp.cos_inner, dot(-toward_lamp, normalize(lamp.direction)));
        }
        if (power > 0.0 && (dot(facet, toward_lamp) <= 0.0 || !ae3d_shaders_lit_ray_hit(hit, 0.004, toward_lamp, dist - 0.004, scene, cuts))) {
            float3 incoming = lamp.colour * ae3d_shaders_lit_kelvin_to_rgb(lamp.temperature) * power;
            light = light + incoming;
            spec = spec + incoming * ae3d_shaders_lit_mirror_specular(normal, -dir, toward_lamp, f0, f90, width);
        }
    }
    float3 shines = glow.xyz;
    if (lobe.count > 0 && glow.x + glow.y + glow.z > 0.0) {
        shines = shines * ae3d_shaders_lit_glow_left(lobe, own, origin, dir, t, cuts);
    }
    float3 radiance = spec + shines + surface.xyz * light * ((1.0 - surface.w) / 3.14159265);
    if (surface.w > 0.0) {
        float3 env = ae3d_shaders_lit_scene_reflection(hit, reflect(dir, normal), width, sky_light, ae_smp_sky_light, reflections, reflection_maps, ae_smp_reflection_maps);
        radiance = radiance + env * surface.xyz * surface.w;
    }
    return float4(radiance, t);
}

static float3 ae3d_shaders_lit_air_lit(float3 q, float3 dir, float left, instance_acceleration_structure scene, const device float4* cuts, const device float4* cluster_lights, constant Reflections& reflections, constant WorldState& world, texture2d<float> sky_irradiance, sampler ae_smp_sky_irradiance, constant Probes& probes, texture2d<float> ddgi_irradiance, sampler ae_smp_ddgi_irradiance, texture2d<float> ddgi_distance, sampler ae_smp_ddgi_distance, const device float4* ddgi_state, constant Eye& eye) {
    float whole = -log(max(left, 0.02));
    float3 light = ae3d_shaders_lit_sky_all_round(sky_irradiance, ae_smp_sky_irradiance);
    if (probes.on != 0) {
        light = ae3d_shaders_lit_probed_in_air(false, q, -dir, light, probes, ddgi_irradiance, ae_smp_ddgi_irradiance, ddgi_distance, ae_smp_ddgi_distance, ddgi_state);
    }
    light = light / 3.14159265;
    if (world.light_count > 0 && world.lights[0].intensity > 0.0) {
        float3 toward = world.lights[0].direction;
        float far = 10000.0;
        if (world.lights[0].kind != 1) {
            toward = world.lights[0].position - q;
            far = max(length(toward) - 0.6, 0.05);
        }
        if (!ae3d_shaders_lit_ray_hit(q, 0.01, normalize(toward), far, scene, cuts)) {
            light = light + ae3d_shaders_lit_scattered_light(world.lights[0], q) * ae3d_shaders_lit_smoke_sent(0.5 * whole, whole, dot(dir, normalize(toward)));
        }
    }
    float most = 0.0;
    float3 brightest = float3(0.0);
    float3 place = q;
    for (int i = 0; i < reflections.lamp_limit; i += 1) {
        ClusterLamp cl = ae3d_shaders_lit_clustered_light(i, cluster_lights);
        float dist = distance(cl.light.position, q);
        if (dist >= cl.reach) {
            continue;
        }
        float3 lamp = ae3d_shaders_lit_scattered_light(cl.light, q) * (1.0 - smoothstep(0.75 * cl.reach, cl.reach, dist));
        lamp = lamp * ae3d_shaders_lit_smoke_sent(0.5 * whole, whole, dot(dir, (cl.light.position - q) / max(dist, 0.0001)));
        light = light + lamp;
        float gives = dot(lamp, float3(0.333));
        if (gives > most) {
            most = gives;
            brightest = lamp;
            place = cl.light.position;
        }
    }
    if (most > eye.least_light) {
        float3 gap = place - q;
        float dist = length(gap);
        if (dist > 0.05 && ae3d_shaders_lit_ray_hit(q, 0.01, gap / dist, max(dist - 0.6, 0.05), scene, cuts)) {
            light = light - brightest;
        }
    }
    return max(light, float3(0.0));
}

static Mirrored ae3d_shaders_lit_mirror_light(float3 n, float3 dir, Lobe lobe, float spread, float cone, instance_acceleration_structure scene, const device float4* cuts, float3 FragPos, constant Reflections& reflections, const device float4* cluster_lights, constant WorldState& world, texture2d<float> sky_irradiance, sampler ae_smp_sky_irradiance, texture2d<float> sky_light, sampler ae_smp_sky_light, texture2d_array<float> reflection_maps, sampler ae_smp_reflection_maps, constant Eye& eye, constant Weather& weather, constant Probes& probes, texture2d<float> ddgi_irradiance, sampler ae_smp_ddgi_irradiance, texture2d<float> ddgi_distance, sampler ae_smp_ddgi_distance, const device float4* ddgi_state) {
    float4 met = ae3d_shaders_lit_mirror_hit(n, dir, lobe, spread, float2(distance(FragPos, eye.position) * cone, cone + spread * spread), scene, cuts, FragPos, reflections, cluster_lights, world, sky_irradiance, ae_smp_sky_irradiance, sky_light, ae_smp_sky_light, reflection_maps, ae_smp_reflection_maps);
    float far = met.w;
    float there = 1.0 - smoothstep(reflections.reach * 0.85, reflections.reach, far);
    if (far < 0.0) {
        far = reflections.reach;
        there = 0.0;
    }
    float3 light = met.xyz;
    float stands = 65504.0;
    if (there > 0.0) {
        stands = far;
    }
    if (weather.fog != 0 && there > 0.0) {
        light = mix(light, ae3d_shaders_lit_fog_light(dir, weather, sky_light, ae_smp_sky_light), ae3d_shaders_lit_fog_beyond(dir, far, FragPos, eye, weather));
    }
    if (reflections.air_cell.w > 0.0) {
        AirSeen seen = ae3d_shaders_lit_air_between(dir, far, cluster_lights, FragPos, reflections);
        float through = seen.left;
        if (through < 0.998) {
            float3 cloud = ae3d_shaders_lit_air_lit(FragPos + dir * seen.at, dir, through, scene, cuts, cluster_lights, reflections, world, sky_irradiance, ae_smp_sky_irradiance, probes, ddgi_irradiance, ae_smp_ddgi_irradiance, ddgi_distance, ae_smp_ddgi_distance, ddgi_state, eye);
            float hidden = 1.0 - through;
            if (hidden > 0.5) {
                stands = seen.at;
            }
            float left = through * there;
            there = hidden + left;
            light = (cloud * reflections.air_colour.xyz * hidden + light * left) / there;
        }
    }
    return Mirrored{float4(light, there), stands};
}

static float4 ae3d_shaders_lit_drop_way(OnGlass drop, float3 view_dir, float2 shift) {
    float2 at = drop.off + shift * drop.pixel;
    float r = max(length(at), 0.0001);
    float lean = min(min(r, 1.0) * drop.steep, 0.98);
    float cosi = clamp(dot(drop.face, view_dir), 0.0, 1.0);
    float3 water = drop.face * (cosi / 1.333 - sqrt(1.0 - (1.0 - cosi * cosi) / 1.776889)) - view_dir / 1.333;
    float3 cap = normalize((drop.u_way * at.x + drop.v_way * at.y) * (lean / r) - drop.face * sqrt(1.0 - lean * lean));
    float c = dot(water, cap);
    float leaves = 1.0 - 1.776889 * (1.0 - c * c);
    if (c <= 0.0 || leaves <= 0.0) {
        return float4(normalize(water - cap * c), 0.0);
    }
    float cosine = sqrt(leaves);
    return float4(normalize(water * 1.333 + cap * (cosine - 1.333 * c)), 0.98 * (1.0 - pow(1.0 - cosine, 5.0)));
}

static float3 ae3d_shaders_lit_sky_irradiance(float3 n, texture2d<float> sky_irradiance, sampler ae_smp_sky_irradiance) {
    return sky_irradiance.sample(ae_smp_sky_irradiance, ae3d_shaders_lit_oct_uv(n, 16.0)).rgb;
}

static float3 ae3d_shaders_lit_sky_seen_reflection(float3 r, float rough, float ndotv, float3 around, float3 open_r, float over, float open_up, float3 FragPos, texture2d<float> sky_light, sampler ae_smp_sky_light, constant Reflections& reflections, texture2d_array<float> reflection_maps, sampler ae_smp_reflection_maps) {
    float seen_r = ae3d_shaders_lit_luminance(around) / max(ae3d_shaders_lit_luminance(open_r), 0.0001);
    float seen_up = over / max(open_up, 0.0001);
    float seen = clamp(max(seen_r, seen_up), 0.0, 1.0);
    float kept = clamp(pow(ndotv + seen, exp2(-16.0 * rough - 1.0)) - 1.0 + seen, 0.0, 1.0);
    float3 sky = ae3d_shaders_lit_sky_reflection(r, rough, sky_light, ae_smp_sky_light);
    if (reflections.count <= 0) {
        return mix(around / 3.14159265, sky, kept);
    }
    float4 probed = ae3d_shaders_lit_probes_reflection(FragPos, r, rough, reflections, reflection_maps, ae_smp_reflection_maps);
    return probed.xyz + mix(around / 3.14159265, sky, kept) * probed.w;
}

static SkyProbed ae3d_shaders_lit_sky_lit_probed(int coated, float4 bounce, float3 n, float3 v, float3 about, float3 albedo, float3 f0, float f90, float rough, float metal_, float ndotv, float3 again, constant WorldState& world, constant Surface& shading, texture2d<float> sky_irradiance, sampler ae_smp_sky_irradiance, texture2d<float> sky_light, sampler ae_smp_sky_light, texture2d<float> brdf_lut, sampler ae_smp_brdf_lut, float3 FragPos, constant Probes& probes, texture2d<float> ddgi_irradiance, sampler ae_smp_ddgi_irradiance, texture2d<float> ddgi_distance, sampler ae_smp_ddgi_distance, const device float4* ddgi_state, constant DrawMaterial& material, constant Reflections& reflections, texture2d_array<float> reflection_maps, sampler ae_smp_reflection_maps) {
    if (world.gi_off != 0) {
        return SkyProbed{float3(0.0), float3(0.0), 0.0, 0.0, float3(0.0)};
    }
    float3 f = f0 + (max(float3((1.0 - rough) * f90), f0) - f0) * pow(1.0 - ndotv, 5.0);
    float3 kd = (float3(1.0) - f) * (1.0 - metal_);
    float3 r = reflect(-v, about);
    float3 irradiance = ae3d_shaders_lit_sky_irradiance(n, sky_irradiance, ae_smp_sky_irradiance);
    float3 open_r = ae3d_shaders_lit_sky_irradiance(r, sky_irradiance, ae_smp_sky_irradiance);
    float open_up = ae3d_shaders_lit_luminance(ae3d_shaders_lit_sky_irradiance(float3(0.0, 1.0, 0.0), sky_irradiance, ae_smp_sky_irradiance));
    float3 around = open_r;
    float over = open_up;
    if (probes.on != 0) {
        int mirrors = coated != 0 || shading.ibl != 0 && bounce.w < 1.0 ? 1 : 0;
        Probed found = ae3d_shaders_lit_ddgi_irradiance(FragPos, n, v, r, 1, mirrors, irradiance, open_r, open_up, probes, ddgi_irradiance, ae_smp_ddgi_irradiance, ddgi_distance, ae_smp_ddgi_distance, ddgi_state);
        irradiance = found.irradiance;
        around = found.reflected;
        over = found.overhead;
    }
    if (material.diffuse_transmission.w > 0.0) {
        float3 behind = ae3d_shaders_lit_sky_irradiance(-n, sky_irradiance, ae_smp_sky_irradiance);
        if (probes.on != 0) {
            Probed back = ae3d_shaders_lit_ddgi_irradiance(FragPos, -n, v, r, 1, 0, behind, open_r, open_up, probes, ddgi_irradiance, ae_smp_ddgi_irradiance, ddgi_distance, ae_smp_ddgi_distance, ddgi_state);
            behind = back.irradiance;
        }
        irradiance = irradiance * (1.0 - material.diffuse_transmission.w) + behind * material.diffuse_transmission.xyz * material.diffuse_transmission.w;
    }
    float3 diffuse = kd * albedo * irradiance / 3.14159265;
    if (shading.ibl == 0) {
        return SkyProbed{diffuse, around, over, ae3d_shaders_lit_luminance(diffuse), float3(0.0)};
    }
    float2 ab = brdf_lut.sample(ae_smp_brdf_lut, float2(ndotv, rough)).xy;
    float3 reflected = bounce.xyz;
    if (bounce.w < 1.0) {
        float3 sky = ae3d_shaders_lit_sky_seen_reflection(r, rough, ndotv, around, open_r, over, open_up, FragPos, sky_light, ae_smp_sky_light, reflections, reflection_maps, ae_smp_reflection_maps);
        reflected = mix(sky, bounce.xyz, bounce.w);
    }
    float3 specular = reflected * (f0 * ab.x + float3(f90 * ab.y));
    return SkyProbed{diffuse + specular * again * shading.ibl_intensity, around, over, ae3d_shaders_lit_luminance(diffuse), reflected};
}

static float3 ae3d_shaders_lit_coat_sky(float4 bounce, float3 base, float3 v, float3 coat_n, float coat, float coat_rough, constant WorldState& world, constant Surface& shading, texture2d<float> sky_light, sampler ae_smp_sky_light, texture2d<float> brdf_lut, sampler ae_smp_brdf_lut, float3 FragPos, constant Reflections& reflections, texture2d_array<float> reflection_maps, sampler ae_smp_reflection_maps) {
    if (coat <= 0.0 || world.gi_off != 0) {
        return base;
    }
    float nv = clamp(dot(coat_n, v), 0.001, 1.0);
    float3 covered = base * (1.0 - coat * ae3d_shaders_lit_coat_fresnel(nv));
    if (shading.ibl == 0) {
        return covered;
    }
    float2 ab = brdf_lut.sample(ae_smp_brdf_lut, float2(nv, coat_rough)).xy;
    float3 seen = mix(ae3d_shaders_lit_scene_reflection(FragPos, reflect(-v, coat_n), coat_rough, sky_light, ae_smp_sky_light, reflections, reflection_maps, ae_smp_reflection_maps), bounce.xyz, bounce.w);
    return covered + seen * ((0.04 * ab.x + ab.y) * coat * shading.ibl_intensity);
}

static float3 ae3d_shaders_lit_coat_sky_probed(float4 bounce, SkyProbed under, int same_face, float3 v, float3 coat_n, float coat, float coat_rough, constant WorldState& world, constant Surface& shading, texture2d<float> sky_irradiance, sampler ae_smp_sky_irradiance, texture2d<float> sky_light, sampler ae_smp_sky_light, texture2d<float> brdf_lut, sampler ae_smp_brdf_lut, float3 FragPos, constant Probes& probes, texture2d<float> ddgi_irradiance, sampler ae_smp_ddgi_irradiance, texture2d<float> ddgi_distance, sampler ae_smp_ddgi_distance, const device float4* ddgi_state, constant Reflections& reflections, texture2d_array<float> reflection_maps, sampler ae_smp_reflection_maps) {
    if (probes.on == 0 || coat <= 0.0 || world.gi_off != 0 || shading.ibl == 0) {
        return ae3d_shaders_lit_coat_sky(bounce, under.light, v, coat_n, coat, coat_rough, world, shading, sky_light, ae_smp_sky_light, brdf_lut, ae_smp_brdf_lut, FragPos, reflections, reflection_maps, ae_smp_reflection_maps);
    }
    float nv = clamp(dot(coat_n, v), 0.001, 1.0);
    float3 covered = under.light * (1.0 - coat * ae3d_shaders_lit_coat_fresnel(nv));
    float2 ab = brdf_lut.sample(ae_smp_brdf_lut, float2(nv, coat_rough)).xy;
    float3 reflected = bounce.xyz;
    if (bounce.w < 1.0) {
        float3 r = reflect(-v, coat_n);
        float3 open_r = ae3d_shaders_lit_sky_irradiance(r, sky_irradiance, ae_smp_sky_irradiance);
        float open_up = ae3d_shaders_lit_luminance(ae3d_shaders_lit_sky_irradiance(float3(0.0, 1.0, 0.0), sky_irradiance, ae_smp_sky_irradiance));
        float3 around = under.around;
        float over = under.over;
        if (same_face == 0) {
            Probed found = ae3d_shaders_lit_ddgi_irradiance(FragPos, coat_n, v, r, 0, 1, open_r, open_r, open_up, probes, ddgi_irradiance, ae_smp_ddgi_irradiance, ddgi_distance, ae_smp_ddgi_distance, ddgi_state);
            around = found.reflected;
            over = found.overhead;
        }
        float3 sky = ae3d_shaders_lit_sky_seen_reflection(r, coat_rough, nv, around, open_r, over, open_up, FragPos, sky_light, ae_smp_sky_light, reflections, reflection_maps, ae_smp_reflection_maps);
        reflected = mix(sky, bounce.xyz, bounce.w);
    }
    return covered + reflected * ((0.04 * ab.x + ab.y) * coat * shading.ibl_intensity);
}

static float ae3d_shaders_lit_caustic_web(float2 uv, float t, constant Surface& shading) {
    float2 drift = float2(0.7, 0.3) * shading.caustics_speed * t;
    float a = ae3d_shaders_lit_perlin_noise3d(float3(uv + drift, t * shading.caustics_speed * 0.5));
    float b = ae3d_shaders_lit_perlin_noise3d(float3(uv * 1.7 - drift * 0.8, t * shading.caustics_speed * 0.4 + 5.3));
    return pow(clamp(1.0 - abs(a - b) * 3.0, 0.0, 1.0), 8.0);
}

static float3 ae3d_shaders_lit_caustic_light(float3 world_pos, float3 norm, constant Surface& shading, constant WorldState& world) {
    if (shading.caustics == 0) {
        return float3(0.0);
    }
    float depth = shading.caustics_water_level - world_pos.y;
    if (depth <= 0.0) {
        return float3(0.0);
    }
    float2 uv = world_pos.xz * shading.caustics_scale;
    float t = world.time;
    float2 fringe = float2(0.006, 0.004);
    float red = ae3d_shaders_lit_caustic_web(uv + fringe, t, shading) + 0.5 * ae3d_shaders_lit_caustic_web(uv * 2.3 + fringe * 2.0 + float2(11.0), t, shading);
    float green = ae3d_shaders_lit_caustic_web(uv, t, shading) + 0.5 * ae3d_shaders_lit_caustic_web(uv * 2.3 + float2(11.0), t, shading);
    float blue = ae3d_shaders_lit_caustic_web(uv - fringe, t, shading) + 0.5 * ae3d_shaders_lit_caustic_web(uv * 2.3 - fringe * 2.0 + float2(11.0), t, shading);
    float3 web = float3(red, green, blue);
    float facing = clamp(norm.y, 0.0, 1.0);
    float attenuation = exp(-depth / max(shading.caustics_depth, 0.001));
    float3 key = world.lights[0].colour * ae3d_shaders_lit_kelvin_to_rgb(world.lights[0].temperature);
    return key * world.lights[0].intensity * web * facing * attenuation * shading.caustics_intensity;
}

static float ae3d_shaders_lit_ember_hash(float3 c) {
    return ae3d_shaders_lit_cloud_hash(c);
}

static float ae3d_shaders_lit_ember_noise(float3 p) {
    float3 i = floor(p);
    float3 f0 = p - i;
    float3 f = f0 * f0 * (float3(3.0) - f0 * 2.0);
    float a = mix(mix(ae3d_shaders_lit_ember_hash(i), ae3d_shaders_lit_ember_hash(i + float3(1.0, 0.0, 0.0)), f.x), mix(ae3d_shaders_lit_ember_hash(i + float3(0.0, 1.0, 0.0)), ae3d_shaders_lit_ember_hash(i + float3(1.0, 1.0, 0.0)), f.x), f.y);
    float b = mix(mix(ae3d_shaders_lit_ember_hash(i + float3(0.0, 0.0, 1.0)), ae3d_shaders_lit_ember_hash(i + float3(1.0, 0.0, 1.0)), f.x), mix(ae3d_shaders_lit_ember_hash(i + float3(0.0, 1.0, 1.0)), ae3d_shaders_lit_ember_hash(i + float3(1.0, 1.0, 1.0)), f.x), f.y);
    return mix(a, b, f.z);
}

static float3 ae3d_shaders_lit_ember_light(float3 FragPos, constant WorldState& world, constant DrawMaterial& material) {
    float3 p = FragPos * 20.0;
    float3 i = floor(p);
    float3 f = p - i;
    float f1 = 8.0;
    float f2 = 8.0;
    float3 nearest = i;
    for (int z = -1; z <= 1; z += 1) {
        for (int y = -1; y <= 1; y += 1) {
            for (int x = -1; x <= 1; x += 1) {
                float3 o = float3(float(x), float(y), float(z));
                float3 c = i + o;
                float3 delta = o + ae3d_shaders_lit_cell_random(c) - f;
                float d = dot(delta, delta);
                if (d < f1) {
                    f2 = f1;
                    f1 = d;
                    nearest = c;
                } else if (d < f2) {
                    f2 = d;
                }
            }
        }
    }
    float crack = 1.0 - smoothstep(0.0, 0.07, sqrt(f2) - sqrt(f1));
    float hn = ae3d_shaders_lit_ember_hash(nearest);
    float hot = ae3d_shaders_lit_ember_noise(nearest * 0.2) * 0.75 + hn * 0.25;
    float breath = 0.75 + 0.25 * sin(world.time * (0.9 + hn * 1.6) + hn * 37.0);
    float heat = crack * 0.3;
    if (hot < material.ember_cover) {
        heat = mix(0.55, 1.0, crack) * breath * (0.8 + 0.2 * ae3d_shaders_lit_ember_noise(p * 0.7));
    }
    float h2 = heat * heat;
    return ae3d_shaders_lit_black_body(heat * material.embers) * (h2 * h2) * material.ember_glow;
}

static float4 ae3d_shaders_lit_glass_wears(OnGlass drop, float3 through, float3 around, float3 sun, float cosine) {
    float phase = 0.0286479 / pow(max(1.64 - 1.6 * cosine, 0.0001), 1.5);
    float3 water = around * (drop.veil * (1.0 - drop.cover)) + through;
    float3 dirt = (around * 0.3 + sun * phase) * drop.dust;
    return float4(water * (1.0 - drop.dirt) + dirt * drop.dirt, (1.0 - drop.veil) * (1.0 - drop.cover) * (1.0 - drop.dirt));
}

static float ae3d_shaders_film_film_pack(float holds, float share) {
    float level_ = floor(clamp(holds, 0.0, 1.0) * 15.0 + 0.5);
    if (level_ < 1.0) {
        return 0.0;
    }
    return exp2(level_) * (1.002 + 0.996 * clamp(share, 0.0, 1.0));
}

fragment ae_lit_rq_frag_out ae_lit_rq_fragment(
    ae_lit_rq_in ae_in [[stage_in]],
    constant DrawBlock& ae_set0 [[buffer(0)]],
    constant CameraBlock& ae_set1 [[buffer(1)]],
    constant WorldBlock& ae_set2 [[buffer(6)]],
    texture2d<float> colour_map [[texture(0)]], sampler ae_smp_colour_map [[sampler(0)]],
    texture2d<float> scene_depth [[texture(2)]], sampler ae_smp_scene_depth [[sampler(2)]],
    texture2d<float> shadow_map [[texture(7)]], sampler ae_smp_shadow_map [[sampler(7)]],
    texture2d<float> lamp_shadow_map [[texture(8)]], sampler ae_smp_lamp_shadow_map [[sampler(8)]],
    texture2d<float> sky_irradiance [[texture(15)]], sampler ae_smp_sky_irradiance [[sampler(15)]],
    texture2d<float> ddgi_irradiance [[texture(10)]], sampler ae_smp_ddgi_irradiance [[sampler(10)]],
    texture2d<float> ddgi_distance [[texture(11)]], sampler ae_smp_ddgi_distance [[sampler(11)]],
    texture2d<float> emissive_map [[texture(4)]], sampler ae_smp_emissive_map [[sampler(4)]],
    texture2d<float> sky_light [[texture(13)]], sampler ae_smp_sky_light [[sampler(13)]],
    texture2d<float> brdf_lut [[texture(14)]], sampler ae_smp_brdf_lut [[sampler(14)]],
    texture2d<float> surface_map [[texture(5)]], sampler ae_smp_surface_map [[sampler(5)]],
    texture2d_array<float> layer_maps [[texture(6)]], sampler ae_smp_layer_maps [[sampler(6)]],
    texture2d<float> normal_map [[texture(1)]], sampler ae_smp_normal_map [[sampler(1)]],
    texture2d<float> damage_mask [[texture(3)]], sampler ae_smp_damage_mask [[sampler(3)]],
    texture2d_array<float> decal_maps [[texture(12)]], sampler ae_smp_decal_maps [[sampler(12)]],
    texture2d<float> occlusion_map [[texture(9)]], sampler ae_smp_occlusion_map [[sampler(9)]],
    texture2d_array<float> reflection_maps [[texture(16)]],
    const device float4* cluster_lights [[buffer(2)]],
    instance_acceleration_structure scene [[buffer(7)]],
    const device float4* cuts [[buffer(8)]],
    const device float4* smoke_light [[buffer(5)]],
    const device float* cluster_words [[buffer(3)]],
    const device float4* ddgi_state [[buffer(4)]]) {
    ae_lit_rq_frag_out ae_out;
    float4 ae_frag_coord = ae_in.ae_frag_coord;
    float2 fragTexCoord = ae_in.fragTexCoord;
    float3 Normal = ae_in.Normal;
    float3 FragPos = ae_in.FragPos;
    float3 InstanceColor = ae_in.InstanceColor;
    float Occlusion = ae_in.Occlusion;
    float4 ClipNow = ae_in.ClipNow;
    float4 ClipPrev = ae_in.ClipPrev;
    float3 BindPos = ae_in.BindPos;
    float ClipLimb = ae_in.ClipLimb;
    float2 MaskUV = ae_in.MaskUV;
    float ParticleAlpha = ae_in.ParticleAlpha;
    float3 FlipNext = ae_in.FlipNext;
    float4 Splat = ae_in.Splat;
    float4 HookData = ae_in.HookData;
    constant Draw& draw = ae_set0.draw;
    constant DrawMaterial& material = ae_set0.material;
    constant Surface& shading = ae_set0.shading;
    constant Cut& cut = ae_set0.cut;
    constant Wounds& wounds = ae_set0.wounds;
    constant Damage& damage = ae_set0.damage;
    constant Eye& eye = ae_set1.eye;
    constant ShadowCascades& cascades = ae_set1.cascades;
    constant Grid& grid = ae_set1.grid;
    constant Probes& probes = ae_set1.probes;
    constant Reflections& reflections = ae_set1.reflections;
    constant SmokeLight& smoke = ae_set1.smoke;
    constant WorldState& world = ae_set2.world;
    constant Weather& weather = ae_set2.weather;
    constexpr sampler ae_smp_reflection_maps(coord::normalized, filter::linear, mip_filter::linear, address::clamp_to_edge);
    float wound_at = wounds.count > 0 ? ae3d_shaders_lit_wound_depth(BindPos, wounds) : 2.0;
    bool gone = ae3d_shaders_lit_left_out(ae3d_shaders_lit_clipped_away(BindPos, cut, ClipLimb) || ae3d_shaders_lit_faded_out(ae_frag_coord.xy, cut) || ae3d_shaders_lit_sectioned_away(FragPos, cut) || wound_at < wounds.core);
    float2 moved = ae3d_shaders_lit_velocity(ClipNow, ClipPrev, eye.jitter);
    int blend_kind = ae3d_shaders_lit_blended() ? material.blend : 0;
    if (blend_kind != 0 && material.soft != 0.0 && material.fire <= 0.0 && material.exposure <= 10.0) {
        float4 mist_tex = colour_map.sample(ae_smp_colour_map, fragTexCoord);
        if (FlipNext.z >= 0.0) {
            mist_tex = mix(mist_tex, colour_map.sample(ae_smp_colour_map, FlipNext.xy), FlipNext.z);
        }
        float3 mist_up = float3(0.0, 1.0, 0.0);
        HookSurface mist = ae3d_shaders_lit_surface_hook(HookSurface{material.diffuse * mist_tex.rgb * InstanceColor, mist_up, 1.0, 0.0, 1.0, float3(0.0), mist_tex.w, FragPos, fragTexCoord, InstanceColor, eye.position, world.wind_clock.x, HookData});
        float mist_cover = mist.alpha * material.alpha * ParticleAlpha;
        if (ae3d_shaders_lit_quad_mean(mist_cover, ae_frag_coord) < 0.00049) {
            discard_fragment();
        }
        float mist_dense = mist_cover;
        mist_cover = mist_cover * ae3d_shaders_lit_soft_fade(material, eye, scene_depth, ae_smp_scene_depth, FragPos, ae_frag_coord);
        if (eye.capture == 1) {
            ae_out.out_colour = float4(mist.albedo, mist_cover);
            ae_out.out_velocity = ae3d_shaders_lit_of_most(moved, mist_cover);
            return ae_out;
        }
        if (eye.capture == 2) {
            ae_out.out_colour = float4(mist_up * 0.5 + float3(0.5), 1.0);
            ae_out.out_velocity = ae3d_shaders_lit_of_most(moved, 1.0);
            return ae_out;
        }
        if (eye.capture == 3) {
            float2 mist_shown = moved * eye.screen_size / 200.0 + float2(0.5);
            ae_out.out_colour = float4(float3(mist_shown.x, mist_shown.y, 0.0), 1.0);
            ae_out.out_velocity = ae3d_shaders_lit_of_most(moved, 1.0);
            return ae_out;
        }
        float mist_open = 1.0;
        if (cascades.on != 0 && shading.shadows != 0) {
            mist_open = ae3d_shaders_lit_shadow_factor(-world.shadow_direction, FragPos, world, eye, cascades, shading, shadow_map, ae_smp_shadow_map);
        }
        if (grid.key_lamp >= 0 && grid.lamp_base >= 0 && shading.shadows != 0) {
            mist_open = ae3d_shaders_lit_lamp_shadow(grid.key_lamp, mist_up, FragPos, grid, cluster_lights, lamp_shadow_map, ae_smp_lamp_shadow_map, shading);
        }
        bool mist_rays = world.rays == 1 && shading.shadows != 0;
        bool mist_near = eye.ray_reach <= 0.0 || distance(FragPos, eye.position) < eye.ray_reach;
        bool mist_traces = mist_rays && mist_near && ae3d_shaders_lit_quad_first(ae_frag_coord);
        if (mist_rays && world.light_count > 0 && world.lights[0].kind == 1 && world.lights[0].intensity > 0.0) {
            float mist_hit = 0.0;
            if (mist_traces && ae3d_shaders_lit_ray_blocked(FragPos, normalize(-world.shadow_direction), scene, cuts)) {
                mist_hit = 1.0;
            }
            mist_open = min(mist_open, mix(1.0, shading.shadow_intensity, clamp(ae3d_shaders_lit_quad_mean(mist_hit, ae_frag_coord) * 4.0, 0.0, 1.0)));
        }
        float mist_sunlit = world.cloud_shadow.x > 0.0 ? ae3d_shaders_lit_ground_cloud_shadow(FragPos, float2(world.cloud_drift.x, world.cloud_drift.y), world) : ae3d_shaders_lit_cloud_shadow(FragPos, float2(world.cloud_drift.z, world.cloud_drift.w), world);
        float mist_lit = 1.0;
        float mist_rise = 0.0;
        float4 mist_ball = smoke.across.w > 0.1 && draw.points != 0 && (draw.billboard == 1 || draw.billboard == 2) ? Splat : float4(0.0);
        SmokePuff mist_puff = ae3d_shaders_lit_smoke_puff(mist_ball, mist_dense, FragPos, eye);
        if (smoke.across.w > 0.5 && world.light_count > 0 && world.lights[0].kind == 1) {
            mist_rise = ae3d_shaders_lit_smoke_rise(mist_ball, mist_dense, FragPos, eye);
            mist_lit = ae3d_shaders_lit_smoke_lit(mist_ball, mist_puff, normalize(world.lights[0].direction), FragPos, smoke, smoke_light);
            if (mist_ball.w > 0.0 && material.soft < 0.0) {
                mist_lit = mist_lit * 2.0;
            }
        }
        bool mist_by_lamps = mist_ball.w > 0.0 && material.soft > 0.0;
        float3 mist_lo = float3(0.0);
        for (int mist_gi = 0; mist_gi < 16; mist_gi += 1) {
            if (mist_gi >= world.light_count) {
                break;
            }
            float3 mist_one = ae3d_shaders_lit_scattered_light(world.lights[mist_gi], FragPos);
            if (mist_by_lamps && (mist_gi > 0 || world.lights[0].kind != 1)) {
                mist_one = mist_one * ae3d_shaders_lit_smoke_by_lamp(mist_puff, world.lights[mist_gi], FragPos);
            }
            mist_lo = mist_lo + (mist_gi == 0 ? mist_one * (mist_open * mist_sunlit * mist_lit) : mist_one);
        }
        if (grid.dims.w > 0.5) {
            float3 mist_lamps = float3(0.0);
            float3 mist_lost = float3(0.0);
            int mist_cell = ae3d_shaders_lit_cluster_of(FragPos, grid, eye);
            int mist_from = int((cluster_words[(mist_cell * 2)] + 0.5));
            int mist_count = int((cluster_words[(mist_cell * 2 + 1)] + 0.5));
            for (int mist_gk = 0; mist_gk < mist_count; mist_gk += 1) {
                ClusterLamp mist_cl = ae3d_shaders_lit_clustered_light(int((cluster_words[(mist_from + mist_gk)] + 0.5)), cluster_lights);
                float3 mist_gap = mist_cl.light.position - FragPos;
                float mist_far = length(mist_gap);
                if (mist_far >= mist_cl.reach) {
                    continue;
                }
                float3 mist_lamp = ae3d_shaders_lit_scattered_light(mist_cl.light, FragPos) * (1.0 - smoothstep(0.75 * mist_cl.reach, mist_cl.reach, mist_far));
                if (mist_by_lamps) {
                    mist_lamp = mist_lamp * ae3d_shaders_lit_smoke_by_lamp(mist_puff, mist_cl.light, FragPos);
                }
                if (shading.shadows != 0 && dot(mist_lamp, float3(0.333)) > eye.least_light) {
                    float mist_by_ray = mist_rays && mist_near ? 1.0 - mist_cl.skip_ray : 0.0;
                    if (mist_by_ray < 1.0 && mist_cl.slot >= 0 && grid.lamp_base >= 0) {
                        mist_lamp = mist_lamp * mix(ae3d_shaders_lit_lamp_shadow(mist_cl.slot, mist_up, FragPos, grid, cluster_lights, lamp_shadow_map, ae_smp_lamp_shadow_map, shading), 1.0, mist_by_ray);
                    }
                    if (mist_by_ray > 0.0 && mist_traces && mist_far > 0.05 && ae3d_shaders_lit_ray_blocked_to(FragPos, mist_gap / mist_far, max(mist_far - 0.6, 0.05), scene, cuts)) {
                        mist_lost = mist_lost + mist_lamp * ((1.0 - shading.shadow_intensity) * mist_by_ray);
                    }
                }
                mist_lamps = mist_lamps + mist_lamp;
            }
            if (mist_rays) {
                float3 mist_share = mist_lost / max(mist_lamps, float3(0.00001));
                mist_lamps = mist_lamps * float3(clamp(1.0 - ae3d_shaders_lit_quad_mean(mist_share.x, ae_frag_coord) * 4.0, 0.0, 1.0), clamp(1.0 - ae3d_shaders_lit_quad_mean(mist_share.y, ae_frag_coord) * 4.0, 0.0, 1.0), clamp(1.0 - ae3d_shaders_lit_quad_mean(mist_share.z, ae_frag_coord) * 4.0, 0.0, 1.0));
            }
            mist_lo = mist_lo + mist_lamps;
        }
        float3 mist_sky = float3(0.0);
        if (world.gi_off == 0) {
            mist_sky = material.soft < 0.0 ? sky_irradiance.sample(ae_smp_sky_irradiance, ae3d_shaders_lit_oct_uv(mist_up, 16.0), level(0.0)).rgb : ae3d_shaders_lit_sky_all_round(sky_irradiance, ae_smp_sky_irradiance);
            if (probes.on != 0) {
                mist_sky = ae3d_shaders_lit_probed_in_air(material.soft < 0.0, FragPos, normalize(eye.position - FragPos), mist_sky, probes, ddgi_irradiance, ae_smp_ddgi_irradiance, ddgi_distance, ae_smp_ddgi_distance, ddgi_state);
            }
        }
        if (world.gi_off == 0) {
            mist_sky = ae3d_shaders_lit_smoke_sky(mist_sky, mist_rise, sky_irradiance, ae_smp_sky_irradiance);
        }
        float3 mist_glow = material.emissive;
        if (material.emissive_map > 1) {
            mist_glow = HookData.xyz;
        }
        if (material.emissive_map == 1 || material.emissive_map == 3) {
            mist_glow = mist_glow * emissive_map.sample(ae_smp_emissive_map, fragTexCoord).rgb;
        }
        float3 mist_colour = mist.albedo * (mist_lo + mist_sky * mist.occlusion / 3.14159265) * material.exposure + mist_glow + mist.emissive;
        if (weather.fog != 0) {
            float mist_reach = length(FragPos - eye.position);
            if (weather.fog_height.y > 0.0) {
                mist_reach = mist_reach * ae3d_shaders_lit_fog_height_share(eye.position, FragPos, weather);
            }
            float mist_haze = smoothstep(weather.fog_start, weather.fog_end, mist_reach) * weather.fog_intensity;
            mist_colour = mix(mist_colour, ae3d_shaders_lit_fog_light(FragPos - eye.position, weather, sky_light, ae_smp_sky_light), clamp(mist_haze, 0.0, 1.0));
        }
        ae_out.out_colour = float4(mist_colour, mist_cover);
        ae_out.out_velocity = ae3d_shaders_lit_of_most(moved, mist_cover);
        return ae_out;
    }
    if (draw.meadow != 0) {
        float3 blade_n = normalize(Normal);
        float3 blade_view = normalize(eye.position - FragPos);
        float3 blade_albedo = material.diffuse * colour_map.sample(ae_smp_colour_map, fragTexCoord).rgb * InstanceColor;
        if (eye.capture == 1) {
            ae_out.out_colour = float4(blade_albedo, 1.0);
            ae_out.out_velocity = ae3d_shaders_lit_of_most(moved, 1.0);
            return ae_out;
        }
        if (eye.capture == 2) {
            ae_out.out_colour = float4(blade_n * 0.5 + float3(0.5), 1.0);
            ae_out.out_velocity = ae3d_shaders_lit_of_most(moved, 1.0);
            return ae_out;
        }
        float blade_water = 0.0;
        float3 blade_shine = float3(0.0);
        if (world.wetness > 0.001) {
            float blade_film_share = world.wetness * (1.0 - material.porosity);
            float blade_up = clamp(blade_n.y, 0.0, 1.0);
            blade_water = blade_film_share * blade_up * blade_up;
            blade_albedo = ae3d_shaders_lit_rained_on(blade_albedo, world.wetness * material.porosity, blade_film_share);
        }
        float blade_shaded = 1.0;
        if (cascades.on != 0 && shading.shadows != 0) {
            blade_shaded = ae3d_shaders_lit_shadow_factor(float3(0.0, 1.0, 0.0), FragPos, world, eye, cascades, shading, shadow_map, ae_smp_shadow_map);
        }
        if (grid.key_lamp >= 0 && grid.lamp_base >= 0 && shading.shadows != 0) {
            blade_shaded = ae3d_shaders_lit_lamp_shadow(grid.key_lamp, float3(0.0, 1.0, 0.0), FragPos, grid, cluster_lights, lamp_shadow_map, ae_smp_lamp_shadow_map, shading);
        }
        float blade_sunlit = ae3d_shaders_lit_cloud_shadow(FragPos, float2(world.cloud_drift.z, world.cloud_drift.w), world);
        if (smoke.across.w > 0.5 && world.light_count > 0 && world.lights[0].kind == 1) {
            blade_sunlit = blade_sunlit * exp(-0.7 * ae3d_shaders_lit_smoke_over(FragPos, 0.0, 0.0, smoke, smoke_light).x);
        }
        float3 blade_lo = float3(0.0);
        for (int blade_gi = 0; blade_gi < 16; blade_gi += 1) {
            if (blade_gi >= world.light_count) {
                break;
            }
            if (world.lights[blade_gi].kind != 1) {
                float3 blade_gap = world.lights[blade_gi].position - FragPos;
                if (dot(blade_gap, blade_gap) * world.lights[blade_gi].quadratic > 64.0) {
                    continue;
                }
            }
            float3 blade_one = ae3d_shaders_lit_blade_light(world.lights[blade_gi], blade_n, blade_view, FragPos, material);
            blade_lo = blade_lo + (blade_gi == 0 ? blade_one * (blade_shaded * blade_sunlit) : blade_one);
            if (blade_water > 0.001) {
                float blade_kept = blade_gi == 0 ? blade_shaded * blade_sunlit : 1.0;
                blade_shine = blade_shine + ae3d_shaders_lit_blade_glint(world.lights[blade_gi], blade_n, blade_view, FragPos, material) * blade_kept;
            }
        }
        if (grid.dims.w > 0.5) {
            int blade_cell = ae3d_shaders_lit_cluster_of(FragPos, grid, eye);
            int blade_first = int((cluster_words[(blade_cell * 2)] + 0.5));
            int blade_count = int((cluster_words[(blade_cell * 2 + 1)] + 0.5));
            for (int blade_gk = 0; blade_gk < blade_count; blade_gk += 1) {
                ClusterLamp blade_cl = ae3d_shaders_lit_clustered_light(int((cluster_words[(blade_first + blade_gk)] + 0.5)), cluster_lights);
                float3 blade_lgap = blade_cl.light.position - FragPos;
                float blade_far2 = dot(blade_lgap, blade_lgap);
                if (blade_far2 >= blade_cl.reach * blade_cl.reach) {
                    continue;
                }
                float3 blade_lamp = ae3d_shaders_lit_blade_light(blade_cl.light, blade_n, blade_view, FragPos, material) * (1.0 - smoothstep(0.75 * blade_cl.reach, blade_cl.reach, sqrt(blade_far2)));
                float blade_dim = 1.0;
                if (blade_cl.slot >= 0 && grid.lamp_base >= 0 && shading.shadows != 0 && dot(blade_lamp, float3(0.333)) > eye.least_light) {
                    blade_dim = ae3d_shaders_lit_lamp_shadow(blade_cl.slot, float3(0.0, 1.0, 0.0), FragPos, grid, cluster_lights, lamp_shadow_map, ae_smp_lamp_shadow_map, shading);
                    blade_lamp = blade_lamp * blade_dim;
                }
                blade_lo = blade_lo + blade_lamp;
                if (blade_water > 0.001) {
                    blade_shine = blade_shine + ae3d_shaders_lit_blade_glint(blade_cl.light, blade_n, blade_view, FragPos, material) * (blade_dim * (1.0 - smoothstep(0.75 * blade_cl.reach, blade_cl.reach, sqrt(blade_far2))));
                }
            }
        }
        float3 blade_sky = world.gi_off != 0 ? float3(0.0) : sky_irradiance.sample(ae_smp_sky_irradiance, ae3d_shaders_lit_oct_uv(normalize(blade_n + float3(0.0, 1.0, 0.0)), 16.0)).rgb;
        float3 blade_colour = blade_albedo / 3.14159265 * (blade_lo + blade_sky) * material.exposure;
        if (blade_water > 0.001) {
            if (world.gi_off == 0) {
                float2 blade_lobe = brdf_lut.sample(ae_smp_brdf_lut, float2(clamp(dot(blade_n, blade_view), 0.001, 1.0), material.wet_roughness), level(0.0)).xy;
                blade_shine = blade_shine + ae3d_shaders_lit_sky_reflection(reflect(-blade_view, blade_n), material.wet_roughness, sky_light, ae_smp_sky_light) * (0.02 * blade_lobe.x + blade_lobe.y);
            }
            blade_colour = blade_colour + blade_shine * (blade_water * material.exposure);
        }
        if (weather.fog != 0) {
            float blade_reach = length(FragPos - eye.position);
            if (weather.fog_height.y > 0.0) {
                blade_reach = blade_reach * ae3d_shaders_lit_fog_height_share(eye.position, FragPos, weather);
            }
            float blade_haze = smoothstep(weather.fog_start, weather.fog_end, blade_reach) * weather.fog_intensity;
            blade_colour = mix(blade_colour, ae3d_shaders_lit_fog_light(FragPos - eye.position, weather, sky_light, ae_smp_sky_light), clamp(blade_haze, 0.0, 1.0));
        }
        float blade_film = eye.film != 0 ? 0.0 : 1.0;
        ae_out.out_colour = float4(blade_colour, blade_film);
        ae_out.out_velocity = ae3d_shaders_lit_of_most(moved, 1.0);
        return ae_out;
    }
    float2 uv_dx = dfdx(fragTexCoord);
    float2 uv_dy = dfdy(fragTexCoord);
    float3 pos_dx = dfdx(FragPos);
    float3 pos_dy = dfdy(FragPos);
    Parallax px = Parallax{fragTexCoord, 1.0, float2(0.0)};
    int px_layered = material.layers > 0 ? 1 : 0;
    float4 px_w = float4(float3(1.0, 0.0, 0.0), 0.0);
    bool px_on = material.parallax.x > 0.0 && material.triplanar <= 0.0 && (material.layers == 0 || material.tile_breakup <= 0.0);
    if (px_on) {
        if (material.layers > 0) {
            float px_total = Splat.x + Splat.y + Splat.z + Splat.w;
            if (px_total > 0.0001) {
                px_w = Splat / px_total;
            }
        }
        px = ae3d_shaders_lit_parallax_uv(px_layered, px_w, uv_dx, uv_dy, normalize(Normal), pos_dx, pos_dy, surface_map, ae_smp_surface_map, layer_maps, ae_smp_layer_maps, material, fragTexCoord, FragPos, eye);
    }
    float2 uv = px.uv;
    int tri_on = 0;
    int hex_on = 0;
    Tri tri = Tri{float3(0.0, 1.0, 0.0), float2(0.0), float2(0.0), float2(0.0)};
    Hex hx = Hex{float2(0.0), float2(0.0), float2(0.0), float2x2(1.0, 0.0, 0.0, 1.0), float2x2(1.0, 0.0, 0.0, 1.0), float2x2(1.0, 0.0, 0.0, 1.0), float2(0.0), float2(0.0), float3(1.0, 0.0, 0.0)};
    float3 hex_weights = float3(1.0, 0.0, 0.0);
    float4 tex_colour = float4(0.0);
    Ground gr = Ground{float4(1.0), float3(0.0, 0.0, 1.0), 1.0, 0.0, 1.0, float4(0.0)};
    if (material.layers > 0) {
        int ground_mode = material.triplanar > 0.0 ? 2 : (material.tile_breakup > 0.0 ? 1 : 0);
        gr = ae3d_shaders_lit_ground(ground_mode, normalize(Normal), world.normal_strength * material.normal_strength, uv, Splat, fragTexCoord, material, FragPos, layer_maps, ae_smp_layer_maps);
        tex_colour = gr.colour;
    } else if (material.triplanar > 0.0) {
        tri = ae3d_shaders_lit_tri_setup(normalize(Normal), FragPos, material.triplanar);
        tri_on = 1;
        tex_colour = ae3d_shaders_lit_tri_texture(colour_map, ae_smp_colour_map, tri);
    } else if (material.tile_breakup > 0.0) {
        hx = ae3d_shaders_lit_hex_setup(uv, material.tile_rotation);
        hex_on = 1;
        HexColour hc = ae3d_shaders_lit_hex_texture(colour_map, ae_smp_colour_map, hx);
        tex_colour = hc.colour;
        hex_weights = hc.weights;
    } else {
        tex_colour = colour_map.sample(ae_smp_colour_map, uv);
        if (FlipNext.z >= 0.0) {
            tex_colour = mix(tex_colour, colour_map.sample(ae_smp_colour_map, FlipNext.xy), FlipNext.z);
        }
    }
    if (material.cutout > 0.0) {
        gone = ae3d_shaders_lit_left_out(ae3d_shaders_lit_cut_away(tex_colour.w, blend_kind, uv, float2(float(colour_map.get_width()), float(colour_map.get_height())), ae_frag_coord.xy, material, BindPos, cut) || gone);
    }
    float detail_weight = 0.0;
    if (material.detail_scale > 0.0 && tri_on == 0 && (material.layers == 0 || material.triplanar <= 0.0)) {
        float away = length(FragPos - eye.position);
        detail_weight = material.detail_strength * (1.0 - smoothstep(material.detail_fade * 0.5, material.detail_fade, away));
    }
    if (material.fire > 0.0) {
        float heat = clamp(tex_colour.x * InstanceColor.x, 0.0, 1.0);
        float3 glowing = ae3d_shaders_lit_black_body(heat * material.fire) * (heat * heat * heat * heat) * max(material.exposure * 0.1, 1.0);
        ae_out.out_colour = float4(glowing * material.diffuse, tex_colour.w * material.alpha * ParticleAlpha * ae3d_shaders_lit_soft_fade(material, eye, scene_depth, ae_smp_scene_depth, FragPos, ae_frag_coord));
        ae_out.out_velocity = ae3d_shaders_lit_of_most(moved, 1.0);
        return ae_out;
    }
    if (material.exposure > 10.0) {
        float glow_alpha = blend_kind != 0 ? tex_colour.w * material.alpha * ParticleAlpha * ae3d_shaders_lit_soft_fade(material, eye, scene_depth, ae_smp_scene_depth, FragPos, ae_frag_coord) : 1.0;
        ae_out.out_colour = float4(material.diffuse * tex_colour.rgb * InstanceColor * (material.exposure * 0.1), glow_alpha);
        ae_out.out_velocity = ae3d_shaders_lit_of_most(moved, 1.0);
        return ae_out;
    }
    float3 norm = normalize(Normal);
    float3 coat_n = norm;
    float coat = material.clearcoat;
    float coat_rough = material.clearcoat_roughness;
    if (coat <= 0.0 && shading.clearcoat != 0) {
        coat = shading.clearcoat_intensity;
        coat_rough = shading.clearcoat_roughness;
    }
    coat_rough = clamp(coat_rough, 0.03, 1.0);
    float normal_variance = 0.0;
    if (draw.impostor != 0) {
        gone = ae3d_shaders_lit_left_out(gone || tex_colour.w < 0.5);
        float3 facing = normalize(Normal);
        float3 baked = normal_map.sample(ae_smp_normal_map, uv).xyz * 2.0 - float3(1.0);
        norm = normalize(facing * baked.x + float3(0.0, baked.y, 0.0) + float3(-facing.z, 0.0, facing.x) * baked.z);
    } else if (material.layers > 0) {
        if (material.triplanar > 0.0) {
            norm = normalize(gr.normal);
        } else {
            Frame gf = ae3d_shaders_lit_cotangent_frame(norm, FragPos, fragTexCoord);
            float3 bumps = gr.normal;
            if (detail_weight > 0.0) {
                float grain_at = material.layer_scale.x * material.detail_scale;
                float3 bump = layer_maps.sample(ae_smp_layer_maps, (uv * grain_at), uint(rint(4.0)), gradient2d((uv_dx * grain_at), (uv_dy * grain_at))).xyz * 2.0 - float3(1.0);
                bumps = float3(bumps.xy + bump.xy * (detail_weight * world.normal_strength * material.normal_strength), bumps.z);
            }
            norm = normalize((float3x3(gf.tangent, gf.bitangent, gf.normal) * bumps));
        }
        normal_variance = gr.variance;
    } else if (material.normal_map != 0) {
        MappedNormal mn = ae3d_shaders_lit_mapped_normal(norm, FragPos, uv, tri_on, tri, hex_on, hx, hex_weights, detail_weight, fragTexCoord, world, material, normal_map, ae_smp_normal_map);
        norm = mn.normal;
        normal_variance = mn.variance;
    }
    Laid second = Laid{0.0, float3(0.0), norm, 1.0, 0.0, 0.0};
    if (damage.on == 3) {
        float2 some_at = damage.rect.xy + clamp(MaskUV, float2(damage.clamp), float2(1.0 - damage.clamp)) * float2(damage.rect.z, damage.rect.w);
        float3 some = damage_mask.sample(ae_smp_damage_mask, some_at).rgb + damage.colours[0].rgb + float3((1.0 - ParticleAlpha) * damage.colours[0].w, 0.0, 0.0);
        int laid_mode = material.triplanar > 0.0 ? 2 : (material.tile_breakup > 0.0 ? 1 : 0);
        second = ae3d_shaders_lit_topcoat(clamp(some, float3(0.0), float3(1.0)), laid_mode, normalize(Normal), world.normal_strength * material.normal_strength, uv, uv_dx, uv_dy, fragTexCoord, material, FragPos, damage, layer_maps, ae_smp_layer_maps);
        if (second.share > 0.0) {
            norm = normalize(mix(norm, second.normal, second.share));
            normal_variance = mix(normal_variance, second.variance, second.share);
            detail_weight = detail_weight * (1.0 - second.share);
        }
    }
    if (eye.capture == 1) {
        ae_out.out_colour = float4(mix(material.diffuse * tex_colour.rgb * InstanceColor, second.colour, second.share), tex_colour.w);
        ae_out.out_velocity = ae3d_shaders_lit_of_most(moved, 1.0);
        return ae_out;
    }
    if (eye.capture == 2) {
        ae_out.out_colour = float4(norm * 0.5 + float3(0.5), 1.0);
        ae_out.out_velocity = ae3d_shaders_lit_of_most(moved, 1.0);
        return ae_out;
    }
    if (eye.capture == 3) {
        float2 shown = moved * eye.screen_size / 200.0 + float2(0.5);
        ae_out.out_colour = float4(float3(shown.x, shown.y, 0.0), 1.0);
        ae_out.out_velocity = ae3d_shaders_lit_of_most(moved, 1.0);
        return ae_out;
    }
    float3 view_dir = normalize(eye.position - FragPos);
    float3 albedo0 = mix(material.diffuse * tex_colour.rgb * InstanceColor, second.colour, second.share);
    float3 albedo1 = albedo0;
    if (wounds.count > 0) {
        albedo1 = mix(albedo0, wounds.layers[0].rgb, ae3d_shaders_lit_splat_cover(BindPos, wounds));
    }
    float2 mask_at = damage.rect.xy + clamp(MaskUV, float2(damage.clamp), float2(1.0 - damage.clamp)) * float2(damage.rect.z, damage.rect.w);
    float4 damaged = damage_mask.sample(ae_smp_damage_mask, mask_at);
    float3 albedo2 = albedo1;
    if (damage.on == 2) {
        float3 pigment = mix(damage.colours[0].rgb, damage.colours[1].rgb, damaged.w);
        albedo2 = mix(albedo1, pigment, damaged.z);
    }
    if (damage.on == 1) {
        for (int k = 0; k < 4; k += 1) {
            albedo2 = mix(albedo2, damage.colours[k].rgb, clamp(damaged[k] * damage.colours[k].w, 0.0, 1.0));
        }
    }
    float3 albedo3 = albedo2;
    if (wound_at < 1.0) {
        float3 layer = wounds.layers[0].rgb;
        for (int j = 1; j < 4; j += 1) {
            if (wound_at < wounds.layers[j].w) {
                layer = wounds.layers[j].rgb;
            }
        }
        albedo3 = mix(albedo2, layer, smoothstep(1.0, 0.94, wound_at));
    }
    float3 albedo4 = albedo3;
    if (detail_weight > 0.0) {
        float3 fine = float3(1.0);
        float3 mean = float3(1.0);
        if (material.layers > 0) {
            float fine_at = material.layer_scale.x * material.detail_scale;
            fine = layer_maps.sample(ae_smp_layer_maps, (uv * fine_at), uint(rint(0.0)), gradient2d((uv_dx * fine_at), (uv_dy * fine_at))).rgb;
            mean = max(layer_maps.sample(ae_smp_layer_maps, uv, uint(rint(0.0)), level(16.0)).rgb, float3(0.02));
        } else {
            fine = colour_map.sample(ae_smp_colour_map, (uv * material.detail_scale)).rgb;
            mean = max(colour_map.sample(ae_smp_colour_map, uv, level(16.0)).rgb, float3(0.02));
        }
        albedo4 = albedo3 * mix(float3(1.0), clamp(fine / mean, float3(0.0), float3(2.0)), detail_weight);
    }
    float3 albedo5 = albedo4;
    if (material.variation > 0.0) {
        float3 cell = FragPos / max(material.variation_scale, 0.01);
        float v0 = ae3d_shaders_lit_clip_value_noise(cell) * 0.65 + ae3d_shaders_lit_clip_value_noise(cell * 2.7 + float3(13.1, 7.3, 2.9)) * 0.35;
        float v1 = smoothstep(0.25, 0.75, v0);
        albedo5 = albedo4 * (1.0 + (v1 * 2.0 - 1.0) * material.variation);
    }
    float3 albedo6 = albedo5;
    if (shading.perlin != 0) {
        float3 noise_coord = FragPos * shading.noise_scale;
        float noise_value = ae3d_shaders_lit_turbulence(noise_coord, shading.noise_octaves);
        albedo6 = mix(albedo5, albedo5 * (1.0 + noise_value * 0.3), shading.noise_intensity);
    }
    float metal_ = material.metallic;
    float rough = material.roughness;
    if (material.rough_metal_map != 0) {
        float4 rm = surface_map.sample(ae_smp_surface_map, uv);
        rough = material.roughness * rm.y;
        metal_ = material.metallic * rm.z;
        if (material.parallax.x <= 0.0 || material.layers > 0) {
            coat = coat * rm.w;
        }
    }
    if (material.layers > 0) {
        rough = rough * gr.rough;
    }
    if (second.share > 0.0) {
        rough = mix(rough, second.rough, second.share);
        metal_ = mix(metal_, second.metal_, second.share);
        coat = coat * (1.0 - second.share);
    }
    float3 decal_dpdx = dfdx(FragPos);
    float3 decal_dpdy = dfdy(FragPos);
    if (grid.decals > 0 && grid.dims.w > 0.5) {
        int decal_cell = ae3d_shaders_lit_cluster_of(FragPos, grid, eye);
        DecalSurface laid = ae3d_shaders_lit_lay_decals(decal_dpdx, decal_dpdy, normalize(Normal), albedo6, norm, rough, grid.decal_words + int((cluster_words[(grid.decal_words + decal_cell * 2)] + 0.5)), int((cluster_words[(grid.decal_words + decal_cell * 2 + 1)] + 0.5)), FragPos, grid, cluster_lights, cluster_words, decal_maps, ae_smp_decal_maps);
        albedo6 = laid.albedo;
        norm = laid.normal;
        rough = laid.rough;
    }
    int inside = 0;
    if (cut.section_on != 0 && dot(Normal, eye.position - FragPos) < 0.0) {
        inside = 1;
        albedo6 = cut.section_cap.xyz;
        norm = cut.section_plane.xyz;
        rough = 1.0;
        metal_ = 0.0;
        coat = 0.0;
        normal_variance = 0.0;
    }
    float baked = mix(1.0, Occlusion, world.occlusion_strength);
    if (material.occlusion_map != 0) {
        baked = baked * (1.0 + material.occlusion_strength * (surface_map.sample(ae_smp_surface_map, uv).x - 1.0));
    }
    HookSurface own = ae3d_shaders_lit_surface_hook(HookSurface{albedo6, norm, rough, metal_, baked, float3(0.0), tex_colour.w, FragPos, uv, InstanceColor, eye.position, world.wind_clock.x, HookData});
    float own_alpha = tex_colour.w;
    float3 own_light = float3(0.0);
    HookShadow looked_up = ae3d_shaders_lit_shadow_hook(HookShadow{FragPos, Normal, own.position, own.normal, own.data});
    float3 shadow_at = FragPos;
    float3 shadow_face = Normal;
    if (inside == 0) {
        albedo6 = own.albedo;
        norm = own.normal;
        rough = own.rough;
        metal_ = own.metal_;
        baked = own.occlusion;
        own_alpha = own.alpha;
        own_light = own.emissive;
        shadow_at = looked_up.position;
        shadow_face = looked_up.face;
    }
    if (draw.points != 0 && blend_kind == 1) {
        gone = ae3d_shaders_lit_left_out(gone || own_alpha * material.alpha * ParticleAlpha < 0.00196);
    }
    float4 told = float4(float3(1.0), 1.0);
    float own_layer = material.anisotropy.w > 7.5 ? 8.0 : 0.0;
    if (material.anisotropy.w - own_layer > 1.5) {
        told = layer_maps.sample(ae_smp_layer_maps, uv, uint(rint((material.anisotropy.w - 2.0))), gradient2d(dfdx(uv), dfdy(uv)));
    }
    float3 f0a = mix(float3(ae3d_shaders_lit_head_on_of(material)) * material.specular * told.rgb * told.w, float3(0.04), second.share);
    float3 f0 = mix(f0a, albedo6, metal_);
    if (coat > 0.0) {
        f0 = mix(f0, ae3d_shaders_lit_f0_under_coat(f0), coat);
    }
    OnGlass drop = ae3d_shaders_lit_dry_glass(norm);
    if (material.glass_ior > 1.0) {
        norm = ae3d_shaders_lit_pane_normal(norm, FragPos, material, world);
        if (dot(norm, view_dir) < 0.0) {
            norm = -norm;
        }
        if (blend_kind == 3 && material.sheet.x > 0.0) {
            drop = ae3d_shaders_lit_drop_on_glass(uv, uv_dx, uv_dy, pos_dx, pos_dy, norm, view_dir, surface_map, ae_smp_surface_map, material, Normal);
            norm = normalize(mix(norm, drop.normal, drop.cover));
        }
        float reflectance = (material.glass_ior - 1.0) / (material.glass_ior + 1.0);
        f0 = float3(reflectance * reflectance);
    }
    float ndotv = clamp(dot(norm, view_dir), 0.001, 1.0);
    float3 way = float3(0.0);
    if (ae3d_shaders_lit_ways_told(material.anisotropy.w)) {
        way = layer_maps.sample(ae_smp_layer_maps, uv, uint(rint(own_layer)), gradient2d(dfdx(uv), dfdy(uv))).rgb;
    }
    float brush = material.brush * (1.0 - second.share);
    float4 aniso = float4(float3(material.anisotropy.x * (1.0 - second.share), material.anisotropy.y, material.anisotropy.z), material.anisotropy.w);
    Grain grain = ae3d_shaders_lit_grain_of(norm, uv, brush, aniso, way, FragPos);
    float adjusted0 = max(sqrt(rough * rough + normal_variance), 0.08);
    float adjusted = adjusted0;
    float over = 0.0;
    float filmy = adjusted0;
    float stones = adjusted0;
    float level_ = clamp(norm.y, 0.0, 1.0);
    float wet = world.wetness * level_ * level_;
    if (draw.points != 0 && blend_kind != 0) {
        wet = 0.0;
    }
    if (damage.on == 2) {
        wet = damaged.x;
    }
    float wet_mirror = 0.0;
    float3 albedo = albedo6;
    float2 rain_dx = float2(0.0);
    float2 rain_dy = float2(0.0);
    if (world.rain_rate > 0.0) {
        rain_dx = dfdx(FragPos).xz;
        rain_dy = dfdy(FragPos).xz;
    }
    if (wet > 0.001) {
        float soak = wet * material.porosity * (1.0 - metal_);
        float film = wet * (1.0 - material.porosity);
        albedo = ae3d_shaders_lit_rained_on(albedo6, soak, film);
        float soaked = adjusted0 * mix(1.0, 0.6, soak);
        over = film;
        filmy = max(ae3d_shaders_lit_film_rough(normal_variance, material), 0.08);
        stones = soaked;
        adjusted = max(mix(soaked, ae3d_shaders_lit_film_rough(normal_variance, material), film), 0.08);
        if (world.rain_rate > 0.0 && film > 0.05 && ae3d_shaders_lit_in_the_open(FragPos, world)) {
            float3 rings = ae3d_shaders_lit_rain_rings(FragPos.xz, rain_dx, rain_dy, world) * film;
            float standing = ae3d_shaders_lit_water_depth_hook(HookWater{material.water_depth, uv, own_alpha, own.data});
            if (standing > 0.0) {
                rings = rings + ae3d_shaders_lit_pool_waves(FragPos.xz, rain_dx, rain_dy, standing, world) * film;
            }
            norm = normalize(norm - float3(rings.x, 0.0, rings.y));
            ndotv = clamp(dot(norm, view_dir), 0.001, 1.0);
            adjusted = sqrt(sqrt(adjusted * adjusted * adjusted * adjusted + 2.0 * rings.z * film));
            filmy = sqrt(sqrt(filmy * filmy * filmy * filmy + 2.0 * rings.z));
        }
        wet_mirror = film * 0.7;
    } else {
        wet_mirror = 0.0;
    }
    if (damage.on == 2) {
        float sheen = max(damaged.y, damaged.z * (1.0 - damaged.w));
        adjusted = mix(adjusted, min(adjusted, 0.12), sheen);
        stones = mix(stones, min(stones, 0.12), sheen);
        wet_mirror = max(wet_mirror, sheen * 0.45);
    }
    float f90 = 1.0 - (material.grazing_loss + (1.0 - material.grazing_loss) * (1.0 - told.w)) * (1.0 - metal_) * (1.0 - wet_mirror);
    float3 again = ae3d_shaders_lit_sent_on(f0, ndotv, adjusted, shading, brdf_lut, ae_smp_brdf_lut);
    float by_lights = adjusted;
    float coat_by_lights = coat_rough;
    float3 again_by_lights = again;
    if (eye.wide_lights != 0) {
        by_lights = 1.0;
        coat_by_lights = 1.0;
        again_by_lights = ae3d_shaders_lit_sent_on(f0, ndotv, 1.0, shading, brdf_lut, ae_smp_brdf_lut);
    }
    float2 lobe = ae3d_shaders_lit_grain_lobe(by_lights, brush, aniso.x, grain.strength);
    float3 about = ae3d_shaders_lit_grain_normal(norm, view_dir, grain, adjusted);
    float shaded0 = 1.0;
    if (cascades.on != 0 && shading.shadows != 0) {
        shaded0 = ae3d_shaders_lit_shadow_factor(shadow_face, shadow_at, world, eye, cascades, shading, shadow_map, ae_smp_shadow_map);
    }
    float shaded = shaded0;
    if (grid.key_lamp >= 0 && grid.lamp_base >= 0 && shading.shadows != 0) {
        shaded = ae3d_shaders_lit_lamp_shadow(grid.key_lamp, normalize(shadow_face), shadow_at, grid, cluster_lights, lamp_shadow_map, ae_smp_lamp_shadow_map, shading);
    }
    float shaded_back = shaded;
    if (material.diffuse_transmission.w > 0.0 && shading.shadows != 0) {
        shaded_back = 1.0;
        if (cascades.on != 0) {
            shaded_back = ae3d_shaders_lit_shadow_factor(-shadow_face, shadow_at, world, eye, cascades, shading, shadow_map, ae_smp_shadow_map);
        }
        if (grid.key_lamp >= 0 && grid.lamp_base >= 0) {
            shaded_back = ae3d_shaders_lit_lamp_shadow(grid.key_lamp, normalize(-shadow_face), shadow_at, grid, cluster_lights, lamp_shadow_map, ae_smp_lamp_shadow_map, shading);
        }
    }
    bool traced = world.rays != 0 && (eye.ray_reach <= 0.0 || distance(FragPos, eye.position) < eye.ray_reach);
    if (traced && world.rays == 1 && shading.shadows != 0 && world.light_count > 0 && world.lights[0].kind == 1 && world.lights[0].intensity > 0.0) {
        shaded = min(shaded, ae3d_shaders_lit_ray_shadow_factor(shadow_face, shadow_at, shaded, scene, cuts, world, shading, eye, ae_frag_coord));
        if (material.diffuse_transmission.w > 0.0) {
            shaded_back = min(shaded_back, ae3d_shaders_lit_ray_shadow_factor(-shadow_face, shadow_at, shaded_back, scene, cuts, world, shading, eye, ae_frag_coord));
        }
    }
    float sunlit = world.cloud_shadow.x > 0.0 ? ae3d_shaders_lit_ground_cloud_shadow(FragPos, float2(world.cloud_drift.x, world.cloud_drift.y), world) : ae3d_shaders_lit_cloud_shadow(FragPos, float2(world.cloud_drift.z, world.cloud_drift.w), world);
    if (smoke.across.w > 0.5 && world.light_count > 0 && world.lights[0].kind == 1) {
        sunlit = sunlit * exp(-0.7 * ae3d_shaders_lit_smoke_over(FragPos, 0.0, 0.0, smoke, smoke_light).x);
    }
    if (px_on && material.parallax_steps.z > 0.5 && world.light_count > 0 && world.lights[0].kind == 1) {
        shaded = shaded * ae3d_shaders_lit_parallax_shadow(px_layered, px_w, px, uv_dx, uv_dy, normalize(Normal), normalize(world.lights[0].direction), pos_dx, pos_dy, surface_map, ae_smp_surface_map, layer_maps, ae_smp_layer_maps, material);
    }
    float3 lo = float3(0.0);
    for (int i = 0; i < 16; i += 1) {
        if (i >= world.light_count) {
            break;
        }
        if (world.lights[i].kind != 1) {
            float3 gap = world.lights[i].position - FragPos;
            if (dot(gap, gap) * world.lights[i].quadratic > 64.0) {
                continue;
            }
            if (world.lights[i].kind == 2 && dot(normalize(-gap), normalize(world.lights[i].direction)) < world.lights[i].cos_outer) {
                continue;
            }
        }
        DirectLight dl = ae3d_shaders_lit_direct_light(world.lights[i], norm, view_dir, albedo, f0, f90, ndotv, by_lights, metal_, again_by_lights, coat, coat_by_lights, coat_n, lobe, grain.along, FragPos, shading, material);
        lo = lo + (i == 0 ? (dl.lit * shaded + dl.through * shaded_back) * sunlit : dl.lit + dl.through);
    }
    if (material.glitter > 0.0 && eye.wide_lights == 0 && world.light_count > 0 && world.lights[0].kind == 1) {
        lo = lo + ae3d_shaders_lit_glitter(norm, view_dir, world.lights[0], FragPos, material) * sunlit * shaded;
    }
    if (grid.dims.w > 0.5) {
        float3 place = FragPos;
        bool lamp_rays = world.rays == 1 && shading.shadows != 0;
        if (lamp_rays) {
            place = float3(ae3d_shaders_lit_quad_mean(place.x, ae_frag_coord), ae3d_shaders_lit_quad_mean(place.y, ae_frag_coord), ae3d_shaders_lit_quad_mean(place.z, ae_frag_coord));
        }
        int cell_at = ae3d_shaders_lit_cluster_of(place, grid, eye);
        int first = int((cluster_words[(cell_at * 2)] + 0.5));
        int count = int((cluster_words[(cell_at * 2 + 1)] + 0.5));
        float4 shut_one = float4(0.0);
        float4 shut_two = float4(0.0);
        if (lamp_rays && count > 0) {
            int tap = int(ae3d_shaders_lit_quad_place(ae_frag_coord));
            float hid_one = 0.0;
            float hid_two = 0.0;
            if (traced && tap < count) {
                hid_one = ae3d_shaders_lit_lamp_hidden(ae3d_shaders_lit_clustered_light(int((cluster_words[(first + tap)] + 0.5)), cluster_lights), scene, cuts, Normal, FragPos, world, eye, shading, ae_frag_coord);
            }
            if (traced && tap + 4 < count) {
                hid_two = ae3d_shaders_lit_lamp_hidden(ae3d_shaders_lit_clustered_light(int((cluster_words[(first + tap + 4)] + 0.5)), cluster_lights), scene, cuts, Normal, FragPos, world, eye, shading, ae_frag_coord);
            }
            shut_one = ae3d_shaders_lit_quad_lanes(tap, hid_one, ae_frag_coord);
            if (count > 4) {
                shut_two = ae3d_shaders_lit_quad_lanes(tap, hid_two, ae_frag_coord);
            }
        }
        for (int k2 = 0; k2 < count; k2 += 1) {
            ClusterLamp cl = ae3d_shaders_lit_clustered_light(int((cluster_words[(first + k2)] + 0.5)), cluster_lights);
            WorldLight lamp = cl.light;
            float3 lgap = lamp.position - FragPos;
            float far2 = dot(lgap, lgap);
            if (far2 >= cl.reach * cl.reach) {
                continue;
            }
            if (lamp.kind == 2 && dot(normalize(-lgap), normalize(lamp.direction)) < lamp.cos_outer) {
                continue;
            }
            float fade_out = 1.0 - smoothstep(0.75 * cl.reach, cl.reach, sqrt(far2));
            DirectLight ldl = ae3d_shaders_lit_direct_light(lamp, norm, view_dir, albedo, f0, f90, ndotv, by_lights, metal_, again_by_lights, coat, coat_by_lights, coat_n, lobe, grain.along, FragPos, shading, material);
            float3 lit = (ldl.lit + ldl.through) * fade_out;
            float shade = 1.0;
            if (shading.shadows != 0 && dot(lit, float3(0.333)) > eye.least_light) {
                float by_ray = traced && world.rays == 1 ? 1.0 - cl.skip_ray : 0.0;
                if (by_ray < 1.0 && cl.slot >= 0 && grid.lamp_base >= 0) {
                    shade = ae3d_shaders_lit_lamp_shadow(cl.slot, normalize(Normal), FragPos, grid, cluster_lights, lamp_shadow_map, ae_smp_lamp_shadow_map, shading);
                }
                if (by_ray > 0.0) {
                    float seen_of_it = 1.0;
                    if (lamp_rays && k2 < 4) {
                        seen_of_it = 1.0 - shut_one[k2];
                    } else if (lamp_rays && k2 < 8) {
                        seen_of_it = 1.0 - shut_two[(k2 - 4)];
                    } else {
                        seen_of_it = ae3d_shaders_lit_ray_lamp_factor(lamp.position, scene, cuts, Normal, FragPos, world, eye, shading, ae_frag_coord);
                    }
                    shade = mix(shade, seen_of_it, by_ray);
                }
            }
            lo = lo + lit * shade;
        }
    }
    if (world.ray_occlusion > 0.0 && (eye.history < 3 || blend_kind != 0 || draw.apart == 1)) {
        float hidden = 0.0;
        if (traced && (draw.points == 0 || blend_kind == 0)) {
            hidden = ae3d_shaders_lit_ray_occluded(scene, cuts, Normal, FragPos, eye, world, ae_frag_coord);
        }
        float shut_in = ae3d_shaders_lit_quad_mean(hidden, ae_frag_coord);
        baked = min(baked, clamp(1.0 - world.ray_occlusion_strength * shut_in, 0.0, 1.0));
    }
    float2 by_screen = ae3d_shaders_lit_screen_occlusion(blend_kind != 0 || draw.apart != 0, eye, ClipNow, ClipPrev, occlusion_map, ae_smp_occlusion_map);
    float shut = eye.history == 3 ? min(baked, min(by_screen.x, by_screen.y)) : baked * by_screen.x;
    float4 bounce = float4(0.0);
    float bounce_reach = 65504.0;
    float coat_reach = 65504.0;
    Mirrored glowing = Mirrored{float4(0.0), 65504.0};
    float pixel_cone = max(length(dfdx(view_dir)), length(dfdy(view_dir)));
    float rough_limit = reflections.rough_limit;
    if (material.reflection_limit > 0.0) {
        rough_limit = material.reflection_limit;
    }
    int coat_first = 0;
    float2 own_ray = float2(adjusted, 1.0 - smoothstep(rough_limit * 0.5, rough_limit, min(adjusted, max(mix(stones, material.wet_roughness, over), 0.08))));
    float3 lead_way = float3(0.0);
    Lobe lead_lobe = ae3d_shaders_lit_no_lobe();
    if (reflections.reach > 0.01 && own_ray.y > 0.0 && world.gi_off == 0 && shading.ibl != 0) {
        float3 reflected_dir = reflect(-view_dir, about);
        float3 face = normalize(Normal);
        if (dot(face, view_dir) < 0.0) {
            face = -face;
        }
        Lobe own_lobe = ae3d_shaders_lit_no_lobe();
        if (dot(face, reflected_dir) > 0.0) {
            Mirrored hit_light = ae3d_shaders_lit_mirror_light(face, reflected_dir, own_lobe, own_ray.x, pixel_cone, scene, cuts, FragPos, reflections, cluster_lights, world, sky_irradiance, ae_smp_sky_irradiance, sky_light, ae_smp_sky_light, reflection_maps, ae_smp_reflection_maps, eye, weather, probes, ddgi_irradiance, ae_smp_ddgi_irradiance, ddgi_distance, ae_smp_ddgi_distance, ddgi_state);
            bounce = float4(hit_light.light.xyz, hit_light.light.w * own_ray.y);
            if (bounce.w > 0.0) {
                bounce_reach = hit_light.far;
            }
        }
    }
    float4 coat_bounce = float4(0.0);
    float3 through_drop = float3(0.0);
    int rays = 0;
    if (coat > 0.0 && reflections.reach > 0.01 && coat_rough < rough_limit && world.gi_off == 0 && shading.ibl != 0) {
        rays = 1;
    }
    if (drop.cover > 0.0) {
        rays = drop.pixel > 0.15 && reflections.reach > 0.01 ? 4 : 1;
    }
    int ray = 0;
    while (ray < 4) {
        if (ray >= rays) {
            break;
        }
        float3 coat_face = normalize(Normal);
        float coat_fade = 1.0 - smoothstep(rough_limit * 0.5, rough_limit, coat_rough);
        Lobe coat_lobe = ae3d_shaders_lit_no_lobe();
        float3 coat_dir = reflect(-view_dir, coat_n);
        float satin = coat_rough;
        float3 around = float3(0.0);
        float lets = 1.0;
        if (drop.cover > 0.0) {
            float2 shift = rays == 1 ? float2(0.0, 0.0) : float2(float((ray & 1)) * 0.5 - 0.25, float((ray >> 1)) * 0.5 - 0.25);
            float4 through = ae3d_shaders_lit_drop_way(drop, view_dir, shift);
            coat_dir = through.xyz;
            lets = through.w;
            if (dot(coat_face, coat_dir) < 0.0) {
                coat_face = -coat_face;
            }
            satin = 0.1;
            around = ae3d_shaders_lit_scene_reflection(FragPos, coat_dir, 0.1, sky_light, ae_smp_sky_light, reflections, reflection_maps, ae_smp_reflection_maps);
        } else {
            if (dot(coat_face, view_dir) < 0.0) {
                coat_face = -coat_face;
            }
        }
        float4 coat_seen = float4(0.0);
        if (reflections.reach > 0.01 && dot(coat_face, coat_dir) > 0.0) {
            Mirrored coat_light = ae3d_shaders_lit_mirror_light(coat_face, coat_dir, coat_lobe, satin, pixel_cone, scene, cuts, FragPos, reflections, cluster_lights, world, sky_irradiance, ae_smp_sky_irradiance, sky_light, ae_smp_sky_light, reflection_maps, ae_smp_reflection_maps, eye, weather, probes, ddgi_irradiance, ae_smp_ddgi_irradiance, ddgi_distance, ae_smp_ddgi_distance, ddgi_state);
            coat_seen = coat_light.light;
            if (drop.cover <= 0.0) {
                coat_bounce = float4(coat_seen.xyz, coat_seen.w * coat_fade);
                if (coat_bounce.w > 0.0) {
                    coat_reach = coat_light.far;
                }
            }
        }
        if (drop.cover > 0.0) {
            through_drop = through_drop + mix(around, coat_seen.xyz, coat_seen.w) / float(rays);
        }
        ray = ray + 1;
    }
    float3 apart = abs(norm - coat_n) + abs(about - coat_n);
    int same_face = apart.x + apart.y + apart.z == 0.0 ? 1 : 0;
    int coated = coat > 0.0 && coat_bounce.w < 1.0 ? same_face : 0;
    SkyProbed under = ae3d_shaders_lit_sky_lit_probed(coated, bounce, norm, view_dir, about, albedo, f0, f90, adjusted, metal_, ndotv, again, world, shading, sky_irradiance, ae_smp_sky_irradiance, sky_light, ae_smp_sky_light, brdf_lut, ae_smp_brdf_lut, FragPos, probes, ddgi_irradiance, ae_smp_ddgi_irradiance, ddgi_distance, ae_smp_ddgi_distance, ddgi_state, material, reflections, reflection_maps, ae_smp_reflection_maps);
    float3 around_seen = ae3d_shaders_lit_coat_sky_probed(coat_bounce, under, same_face, view_dir, coat_n, coat, coat_rough, world, shading, sky_irradiance, ae_smp_sky_irradiance, sky_light, ae_smp_sky_light, brdf_lut, ae_smp_brdf_lut, FragPos, probes, ddgi_irradiance, ae_smp_ddgi_irradiance, ddgi_distance, ae_smp_ddgi_distance, ddgi_state, reflections, reflection_maps, ae_smp_reflection_maps);
    float3 around_lit = around_seen * shut;
    float3 colour0 = around_lit + lo;
    float distance_to_camera = length(FragPos - eye.position);
    float3 colour2 = colour0 + ae3d_shaders_lit_caustic_light(FragPos, norm, shading, world) * albedo;
    float3 colour3 = colour2 * material.exposure;
    float3 colour4 = colour3;
    if (material.embers > 0.0) {
        colour4 = colour3 + ae3d_shaders_lit_ember_light(FragPos, world, material);
    }
    float3 glow = material.emissive;
    if (material.emissive_map > 1) {
        glow = HookData.xyz;
    }
    if (inside == 0 && (material.emissive_map == 1 || material.emissive_map == 3)) {
        colour4 = colour4 + glow * emissive_map.sample(ae_smp_emissive_map, uv).rgb;
    } else if (inside == 0) {
        colour4 = colour4 + glow;
    }
    colour4 = colour4 + own_light;
    float opacity = material.alpha;
    if (blend_kind == 3) {
        float3 reflected = ae3d_shaders_lit_fresnel_schlick(ndotv, f0, f90);
        opacity = max(0.0001, 1.0 - (1.0 - material.alpha) * (1.0 - reflected.x));
        if (drop.cover + drop.veil + drop.dirt > 0.0) {
            through_drop = through_drop * drop.cover;
            float3 mean = float3(0.0);
            if (drop.veil + drop.dirt > 0.0) {
                mean = ae3d_shaders_lit_scene_reflection(FragPos, -view_dir, 0.7, sky_light, ae_smp_sky_light, reflections, reflection_maps, ae_smp_reflection_maps);
            }
            float3 glare = float3(0.0);
            float toward = -1.0;
            if (drop.dirt > 0.0 && world.light_count > 0 && world.lights[0].kind == 1) {
                glare = world.lights[0].colour * ae3d_shaders_lit_kelvin_to_rgb(world.lights[0].temperature) * (world.lights[0].intensity * shaded);
                toward = -dot(view_dir, normalize(world.lights[0].direction));
            }
            float4 wears = ae3d_shaders_lit_glass_wears(drop, through_drop, mean, glare, toward);
            colour4 = colour4 + wears.xyz * (1.0 - reflected.x);
            opacity = 1.0 - (1.0 - opacity) * wears.w;
        }
        colour4 = colour4 / opacity;
    } else if (material.glass_ior > 1.0) {
        float eta = 1.0 / material.glass_ior;
        float cosine = ndotv;
        float bend = eta * cosine - sqrt(1.0 - eta * eta * (1.0 - cosine * cosine));
        float3 through_dir = norm * bend - view_dir * eta;
        float3 through_sky = ae3d_shaders_lit_scene_reflection(FragPos, through_dir, adjusted, sky_light, ae_smp_sky_light, reflections, reflection_maps, ae_smp_reflection_maps);
        float3 fresnel = ae3d_shaders_lit_fresnel_schlick(cosine, f0, 1.0);
        colour4 = colour4 * fresnel + through_sky * albedo * (float3(1.0) - fresnel);
    }
    float3 colour = colour4;
    float haze = 0.0;
    if (weather.fog != 0) {
        float fog_reach = distance_to_camera;
        if (weather.fog_height.y > 0.0) {
            fog_reach = distance_to_camera * ae3d_shaders_lit_fog_height_share(eye.position, FragPos, weather);
        }
        haze = clamp(smoothstep(weather.fog_start, weather.fog_end, fog_reach) * weather.fog_intensity, 0.0, 1.0);
        colour = mix(colour4, ae3d_shaders_lit_fog_light(FragPos - eye.position, weather, sky_light, ae_smp_sky_light), haze);
    }
    float final0 = own_alpha * material.alpha;
    float final1 = final0;
    if (material.alpha >= 0.99) {
        final1 = 1.0;
    }
    float final_alpha = final1;
    if (blend_kind != 0) {
        final_alpha = own_alpha * opacity * ParticleAlpha * ae3d_shaders_lit_soft_fade(material, eye, scene_depth, ae_smp_scene_depth, FragPos, ae_frag_coord);
    } else if (eye.film != 0) {
        level_ = clamp(normalize(Normal).y, 0.0, 1.0);
        float mirrored = max(ae3d_shaders_lit_luminance(around_lit) - under.laid * shut, 0.0) * material.exposure * (1.0 - haze);
        final_alpha = ae3d_shaders_film_film_pack((1.0 - material.porosity) * level_ * level_ * (1.0 - bounce.w), mirrored / max(ae3d_shaders_lit_luminance(colour), 0.000001));
    }
    ae_out.out_colour = float4(min(colour, float3(65504.0)), final_alpha);
    ae_out.out_velocity = ae3d_shaders_lit_of_most(moved, final_alpha);
    return ae_out;
}
