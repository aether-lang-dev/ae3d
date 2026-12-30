// lit_vertex: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;
static inline float3x3 ae_mat3(float4x4 m) { return float3x3(m[0].xyz, m[1].xyz, m[2].xyz); }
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

struct Overhead {
    float4 rows[16];
};
static_assert(sizeof(Overhead) == 256, "Overhead: std140");
static_assert(__builtin_offsetof(Overhead, rows) == 0, "Overhead.rows: std140");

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

struct Skin {
    int base;
    int prev_base;
    char ae_pad0[8];
};
static_assert(sizeof(Skin) == 16, "Skin: std140");
static_assert(__builtin_offsetof(Skin, base) == 0, "Skin.base: std140");
static_assert(__builtin_offsetof(Skin, prev_base) == 4, "Skin.prev_base: std140");

struct Presses {
    float4 at[32];
    float4 motion[32];
    int count;
    char ae_pad0[12];
};
static_assert(sizeof(Presses) == 1040, "Presses: std140");
static_assert(__builtin_offsetof(Presses, at) == 0, "Presses.at: std140");
static_assert(__builtin_offsetof(Presses, motion) == 512, "Presses.motion: std140");
static_assert(__builtin_offsetof(Presses, count) == 1024, "Presses.count: std140");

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

struct DrawBlock {
    Draw draw;
    DrawMaterial material;
    char ae_pad0[112];
    Cut cut;
    char ae_pad1[1744];
    Skin skin;
};
static_assert(sizeof(DrawBlock) == 2816, "DrawBlock: std140");
static_assert(__builtin_offsetof(DrawBlock, draw) == 0, "DrawBlock.draw: std140");
static_assert(__builtin_offsetof(DrawBlock, material) == 480, "DrawBlock.material: std140");
static_assert(__builtin_offsetof(DrawBlock, cut) == 928, "DrawBlock.cut: std140");
static_assert(__builtin_offsetof(DrawBlock, skin) == 2800, "DrawBlock.skin: std140");

struct CameraBlock {
    Eye eye;
};
static_assert(sizeof(CameraBlock) == 288, "CameraBlock: std140");
static_assert(__builtin_offsetof(CameraBlock, eye) == 0, "CameraBlock.eye: std140");

struct WorldBlock {
    WorldState world;
    char ae_pad0[48];
    Presses presses;
    Overhead overhead;
};
static_assert(sizeof(WorldBlock) == 3008, "WorldBlock: std140");
static_assert(__builtin_offsetof(WorldBlock, world) == 0, "WorldBlock.world: std140");
static_assert(__builtin_offsetof(WorldBlock, presses) == 1712, "WorldBlock.presses: std140");
static_assert(__builtin_offsetof(WorldBlock, overhead) == 2752, "WorldBlock.overhead: std140");

struct ae_lit_vertex_in {
    float3 inPosition [[attribute(0)]];
    float2 inTexCoord [[attribute(1)]];
    float3 inNormal [[attribute(2)]];
    float4 instanceModel_0 [[attribute(3)]];
    float4 instanceModel_1 [[attribute(4)]];
    float4 instanceModel_2 [[attribute(5)]];
    float4 instanceModel_3 [[attribute(6)]];
    float3 instanceColor [[attribute(7)]];
    float4 inJoints [[attribute(8)]];
    float4 inWeights [[attribute(9)]];
    float inOcclusion [[attribute(10)]];
    float2 inMaskUV [[attribute(12)]];
    float4 instanceExtras [[attribute(13)]];
    float4 inColour [[attribute(14)]];
    float4 inSplat [[attribute(15)]];
    float4 instanceData [[attribute(11)]];
};

struct ae_lit_vertex_out {
    float4 ae_position [[position]];
    float2 fragTexCoord [[user(locn0)]];
    float3 Normal [[user(locn1)]];
    float3 FragPos [[user(locn2)]];
    float3 InstanceColor [[user(locn3)]];
    float4 FragPosLightSpace [[user(locn4)]];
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

struct StreakPlace {
    float4x4 frame;
    float alpha;
};

struct Blade {
    float3 at;
    float3 root;
    float height;
    float3 normal;
    float2 uv;
    float3 tint;
};

struct HookVertex {
    float3 position;
    float3 normal;
    float2 uv;
    float3 colour;
    float4 paint;
    float3 local;
    float3 origin;
    float4 extras;
    float3 eye;
    float time;
    float4 wind;
    float4 data;
};

static float ae3d_shaders_lit_clip_joint_on(float joint, constant Cut& cut) {
    int j = int((joint + 0.5));
    int w = j >> 5;
    int word = w < 4 ? (w < 2 ? (w == 0 ? cut.joints0 : cut.joints1) : (w == 2 ? cut.joints2 : cut.joints3)) : (w < 6 ? (w == 4 ? cut.joints4 : cut.joints5) : (w == 6 ? cut.joints6 : cut.joints7));
    return float((word >> (j & 31) & 1));
}

static float ae3d_shaders_lit_clip_limb_of(float4 joints, float4 weights, constant Draw& draw, constant Cut& cut) {
    if (draw.skinned == 0 || (cut.joints0 | cut.joints1 | cut.joints2 | cut.joints3 | cut.joints4 | cut.joints5 | cut.joints6 | cut.joints7) == 0) {
        return 1.0;
    }
    return weights.x * ae3d_shaders_lit_clip_joint_on(joints.x, cut) + weights.y * ae3d_shaders_lit_clip_joint_on(joints.y, cut) + weights.z * ae3d_shaders_lit_clip_joint_on(joints.z, cut) + weights.w * ae3d_shaders_lit_clip_joint_on(joints.w, cut);
}

static float ae3d_shaders_lit_instance_opacity(float held, float along) {
    if (held < 2.0) {
        return held;
    }
    float both = held - 2.0;
    float first = floor(both / 2048.0);
    return mix(first, both - first * 2048.0, clamp(along, 0.0, 1.0)) / 2047.0;
}

static float4 ae3d_shaders_lit_drift_place(float4 point, constant Draw& draw) {
    if (draw.drift_size.x <= 0.0) {
        return point;
    }
    float down = point.y + draw.drift_way.y;
    uint h = uint(int((point.x * 16777216.0))) * uint(-1640531535) + uint(int((floor(down) + draw.drift_way.w))) * uint(-2048144777);
    h = (h ^ h >> 15u) * uint(-2048144777);
    h = (h ^ h >> 13u) * uint(-1028477379);
    h = h ^ h >> 16u;
    float a = float((h >> 16u)) / 65536.0;
    float b = float((h * uint(65536) >> 16u)) / 65536.0;
    float sx = 0.0;
    float sz = 0.0;
    if (draw.drift_low.w > 0.0) {
        float phase = 6.283185307 * fract(a + b);
        sx = draw.drift_low.w / 1.7 * sin(1.7 * draw.drift_size.w + phase) / draw.drift_size.x;
        sz = 0.0 - draw.drift_low.w / 1.3 * cos(1.3 * draw.drift_size.w + 1.31 * phase) / draw.drift_size.z;
    }
    float3 share = float3(fract(point.x + draw.drift_way.x + a + sx), fract(down), fract(point.z + draw.drift_way.z + b + sz));
    return float4(draw.drift_low.xyz + share * draw.drift_size.xyz, point.w);
}

static float ae3d_shaders_lit_shelter_left(float3 p, int tile, texture2d<float> shelter_map, sampler ae_smp_shelter_map, constant Overhead& overhead) {
    int k = (tile - 1) * 4;
    float4 r0 = overhead.rows[k];
    float4 r1 = overhead.rows[k + 1];
    float4 r2 = overhead.rows[k + 2];
    float4 r3 = overhead.rows[k + 3];
    float x = dot(r0.xyz, p) + r0.w;
    float y = dot(r1.xyz, p) + r1.w;
    if (x < 0.0 || y < 0.0 || x >= r3.z || y >= r3.z) {
        return 1000000.0;
    }
    float4 d = shelter_map.read(uint2(int2((int(r3.x) + int(x)), (int(r3.y) + int(y)))), 0);
    if (d.x >= 1.0) {
        return 1000000.0;
    }
    return d.x * r3.w - dot(r2.xyz, p) - r2.w;
}

static float ae3d_shaders_lit_shelter_lands(float3 p, int tile, constant Draw& draw, texture2d<float> shelter_map, sampler ae_smp_shelter_map, constant Overhead& overhead) {
    if (tile <= 0) {
        return 2.0;
    }
    return 0.5 + ae3d_shaders_lit_shelter_left(p, tile, shelter_map, ae_smp_shelter_map, overhead) / max(draw.shelter_fall, 0.0001);
}

static float2 ae3d_shaders_lit_dry_kept(float3 a, float3 b, constant WorldState& world) {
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
        float3 from = a - r0.xyz;
        float3 way = b - a;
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

static float ae3d_shaders_lit_point_least(constant Draw& draw) {
    return draw.point_pixel > 0.0 ? draw.point_pixel * 2.34 : 0.0025;
}

static StreakPlace ae3d_shaders_lit_streak_place(int which, float3 point, float widest, float own, float2 lens, float lands, constant Draw& draw, constant Eye& eye, constant WorldState& world) {
    float3 whole = draw.streak.xyz;
    float3 a = point - whole * 0.5;
    float2 open_air = ae3d_shaders_lit_dry_kept(a, point + whole * 0.5, world);
    float2 kept = float2(open_air.x, min(open_air.y, lands));
    float3 from = a + whole * kept.x;
    float3 along = whole * max(kept.y - kept.x, 0.0);
    float3 middle = from + along * 0.5;
    float t = clamp(dot(eye.position - from, along) / max(dot(along, along), 0.000001), 0.0, 1.0);
    float3 near_end = from + along * t;
    float nearest = length(eye.position - near_end);
    float3 to_eye = eye.position - middle;
    float3 forward = to_eye / max(length(to_eye), 0.0001);
    float3 across = whole - forward * dot(whole, forward);
    float seen_long = length(across);
    float3 side = cross(float3(0.0, 1.0, 0.0), forward);
    float3 upright = dot(side, side) > 0.000001 ? normalize(cross(forward, side)) : float3(0.0, 0.0, 1.0);
    float3 up = seen_long > 0.0001 ? across / seen_long : upright;
    float3 right = cross(up, forward);
    float least = ae3d_shaders_lit_point_least(draw);
    float sharp = clamp(nearest * least, min(own, widest), widest);
    float fade = draw.streak.w > 0.0 ? clamp(nearest / draw.streak.w - 1.0, 0.0, 1.0) : 1.0;
    float share = min((draw.streak_rest + sharp) / (seen_long + sharp), 1.0);
    float slight = clamp((least - widest / max(nearest, 0.0001)) / (least * 0.6), 0.0, 1.0);
    float thin = max(share, 0.04 + 0.06 * slight);
    float many = share / thin;
    uint turn = uint(which) * uint(-1640531527);
    float place = float((turn >> 8u)) / 16777216.0;
    float drawn = clamp((many * 1.15 - place) / (many * 0.15), 0.0, 1.0);
    float off = lens.x * (dot(eye.depth_plane.xyz, near_end) + eye.depth_plane.w - lens.y);
    float wide = off * off > 0.0 ? sqrt(sharp * sharp + off * off) : sharp;
    float spread = sharp * (seen_long + sharp) / (wide * (seen_long + wide));
    float seen = kept.y > kept.x ? fade * thin * drawn * spread : 0.0;
    float shown = seen > 0.002 ? 1.0 : 0.0;
    return StreakPlace{float4x4(float4(right * (wide * shown), 0.0), float4((along + up * wide) * shown, 0.0), float4(forward * (wide * shown), 0.0), float4(middle, 1.0)), seen};
}

static float ae3d_shaders_lit_splash_left(float3 p, int tile, texture2d<float> shelter_map, sampler ae_smp_shelter_map, constant Overhead& overhead) {
    int k = (tile - 1) * 4;
    float4 r0 = overhead.rows[k];
    float4 r1 = overhead.rows[k + 1];
    float4 r2 = overhead.rows[k + 2];
    float4 r3 = overhead.rows[k + 3];
    float x = dot(r0.xyz, p) + r0.w;
    float y = dot(r1.xyz, p) + r1.w;
    if (x < 0.0 || y < 0.0 || x >= r3.z || y >= r3.z) {
        return 1000000.0;
    }
    float last = r3.z - 1.0;
    float fx = clamp(x - 0.5, 0.0, last);
    float fy = clamp(y - 0.5, 0.0, last);
    int x0 = int(r3.x) + int(fx);
    int y0 = int(r3.y) + int(fy);
    int x1 = int(r3.x) + int(min(fx + 1.0, last));
    int y1 = int(r3.y) + int(min(fy + 1.0, last));
    float d00 = shelter_map.read(uint2(int2(x0, y0)), 0).x;
    float d10 = shelter_map.read(uint2(int2(x1, y0)), 0).x;
    float d01 = shelter_map.read(uint2(int2(x0, y1)), 0).x;
    float d11 = shelter_map.read(uint2(int2(x1, y1)), 0).x;
    float sx = fract(fx);
    float sy = fract(fy);
    float above = sx < 0.5 ? d00 : d10;
    float below = sx < 0.5 ? d01 : d11;
    float own = sy < 0.5 ? above : below;
    if (own >= 1.0) {
        return 1000000.0;
    }
    float most = 0.5 / r3.w;
    float e00 = abs(d00 - own) < most ? d00 : own;
    float e10 = abs(d10 - own) < most ? d10 : own;
    float e01 = abs(d01 - own) < most ? d01 : own;
    float e11 = abs(d11 - own) < most ? d11 : own;
    return mix(mix(e00, e10, sx), mix(e01, e11, sx), sy) * r3.w - dot(r2.xyz, p) - r2.w;
}

static float ae3d_shaders_lit_splash_step(float a, float b) {
    return abs(a) < abs(b) ? a : b;
}

static float3 ae3d_shaders_lit_splash_faces(float3 p, int tile, texture2d<float> shelter_map, sampler ae_smp_shelter_map, constant Overhead& overhead) {
    int k = (tile - 1) * 4;
    float4 r0 = overhead.rows[k];
    float4 r1 = overhead.rows[k + 1];
    float4 r3 = overhead.rows[k + 3];
    int last = int(r3.z) - 1;
    int x = clamp(int((dot(r0.xyz, p) + r0.w)), 0, last);
    int y = clamp(int((dot(r1.xyz, p) + r1.w)), 0, last);
    int x0 = int(r3.x);
    int y0 = int(r3.y);
    float own = shelter_map.read(uint2(int2((x0 + x), (y0 + y))), 0).x;
    float along = ae3d_shaders_lit_splash_step(shelter_map.read(uint2(int2((x0 + min(x + 1, last)), (y0 + y))), 0).x - own, own - shelter_map.read(uint2(int2((x0 + clamp(x - 1, 0, last)), (y0 + y))), 0).x);
    float over = ae3d_shaders_lit_splash_step(shelter_map.read(uint2(int2((x0 + x), (y0 + min(y + 1, last)))), 0).x - own, own - shelter_map.read(uint2(int2((x0 + x), (y0 + clamp(y - 1, 0, last)))), 0).x);
    return normalize((r0.xyz * along + r1.xyz * over) * r3.w - overhead.rows[k + 2].xyz);
}

static uint ae3d_shaders_lit_splash_turn(int which) {
    return uint(which) * uint(-1640531527);
}

static float ae3d_shaders_lit_splash_kind(int which) {
    uint h = ae3d_shaders_lit_splash_turn(which) * uint(-1028477379);
    h = h ^ h >> 15u;
    return float((h * uint(-2048144777) >> 8u)) / 16777216.0;
}

static bool ae3d_shaders_lit_splash_is_ring(int which, constant Draw& draw) {
    return fract(ae3d_shaders_lit_splash_kind(which) * 256.0) < draw.streak.w;
}

static StreakPlace ae3d_shaders_lit_splash_place(int which, float3 point, float across, float tall, constant Draw& draw, constant Eye& eye, constant WorldState& world, texture2d<float> shelter_map, sampler ae_smp_shelter_map, constant Overhead& overhead) {
    StreakPlace nowhere = StreakPlace{float4x4(float4(0.0), float4(0.0), float4(0.0), float4(eye.position, 1.0)), 0.0};
    if (draw.shelter <= 0) {
        return nowhere;
    }
    int sheds = draw.shelter / 16;
    int tile = draw.shelter - sheds * 16;
    float3 way = overhead.rows[(tile - 1) * 4 + 2].xyz;
    if (way.y > -0.05) {
        return nowhere;
    }
    float2 lean = float2(way.x / way.y, way.z / way.y);
    float2 corner = float2(draw.drift_low.x - lean.x * eye.position.y, draw.drift_low.z - lean.y * eye.position.y);
    float2 at = float2(corner.x + draw.drift_size.x * fract((point.x - corner.x) / draw.drift_size.x), corner.y + draw.drift_size.z * fract((point.z - corner.y) / draw.drift_size.z));
    float3 over = float3(at.x + lean.x * eye.position.y, eye.position.y, at.y + lean.y * eye.position.y);
    float left = ae3d_shaders_lit_splash_left(over, tile, shelter_map, ae_smp_shelter_map, overhead);
    if (left > 900000.0) {
        return nowhere;
    }
    if (sheds > 0) {
        if (ae3d_shaders_lit_shelter_left(over, sheds, shelter_map, ae_smp_shelter_map, overhead) - ae3d_shaders_lit_shelter_left(over, tile, shelter_map, ae_smp_shelter_map, overhead) > 0.01) {
            return nowhere;
        }
    }
    float3 land = over + way * left;
    float2 kept = ae3d_shaders_lit_dry_kept(land, land + float3(0.0, 0.02, 0.0), world);
    if (kept.y <= kept.x) {
        return nowhere;
    }
    float3 faces = ae3d_shaders_lit_splash_faces(over, tile, shelter_map, ae_smp_shelter_map, overhead);
    float breaks = smoothstep(0.3, 0.7, -dot(faces, way));
    if (breaks <= 0.0 || ae3d_shaders_lit_splash_is_ring(which, draw) && faces.y < 0.97) {
        return nowhere;
    }
    float age = clamp(1.0 - (point.y - draw.drift_low.y) / draw.drift_size.y, 0.0, 1.0);
    float3 to_eye = eye.position - land;
    float off = max(length(to_eye), 0.0001);
    float3 forward = to_eye / off;
    float3 side = cross(faces, forward);
    float3 right = dot(side, side) > 0.000001 ? normalize(side) : normalize(cross(faces, float3(0.0, 0.0, 1.0)));
    float above = dot(faces, forward);
    float3 up = normalize(mix(faces, cross(forward, right), above * above));
    float grown = max(off * ae3d_shaders_lit_point_least(draw) / max(across, 0.0001), 1.0);
    float reach = min(draw.drift_size.x, draw.drift_size.z) * 0.5;
    float inside = clamp((reach - length(land - draw.drift_low.xyz - draw.drift_size.xyz * 0.5)) / (reach * 0.3), 0.0, 1.0);
    float many = inside * breaks / (grown * grown);
    float place = float((ae3d_shaders_lit_splash_turn(which) >> 8u)) / 16777216.0;
    float drawn = clamp((many * 1.15 - place) / max(many * 0.15, 0.000001), 0.0, 1.0);
    float own = 0.35 - 0.32 * log(1.0 - 0.96 * fract(place * 64.0));
    bool ring = ae3d_shaders_lit_splash_is_ring(which, draw);
    float wide0 = across * grown * own * (0.35 + 0.65 * sqrt(age));
    float high0 = tall * grown * own * (0.75 + 0.5 * fract(place * 4096.0)) * (0.2 + 3.2 * age * (1.0 - age));
    float wide = ring ? across * grown * own * (0.2 + 1.8 * age) : wide0;
    float high = ring ? wide : high0;
    float3 stands = ring ? cross(right, faces) : up;
    float3 foot = ring ? faces * (0.005 + 0.001 * off) : up * (high0 * 0.5);
    float3 past = draw.streak.xyz - forward * dot(draw.streak.xyz, forward);
    float gone = length(past);
    float3 dir = gone > 0.0001 ? past / gone : float3(0.0);
    float r_along = dot(right, dir);
    float u_along = dot(stands, dir);
    float extent = max(abs(r_along) * wide + abs(u_along) * high, 0.0001);
    float drawn_out = gone > 0.0001 ? gone / extent : 0.0;
    float spread = 1.0 / (1.0 + drawn_out);
    float seen = drawn * (1.0 - age * age) * spread * clamp((spread - 0.06) / 0.09, 0.0, 1.0);
    float shown = seen > 0.002 ? 1.0 : 0.0;
    return StreakPlace{float4x4(float4((right + dir * (r_along * drawn_out)) * (wide * shown), 0.0), float4((stands + dir * (u_along * drawn_out)) * (high * shown), 0.0), float4(forward * (wide * shown), 0.0), float4(land + foot, 1.0)), seen};
}

static float2 ae3d_shaders_lit_splash_uv(int which, float2 inTexCoord, constant Draw& draw) {
    if (draw.flip_columns <= 0 || draw.flip_rows <= 0) {
        return inTexCoord;
    }
    float kind = ae3d_shaders_lit_splash_kind(which);
    int last = draw.flip_columns * draw.flip_rows - 1;
    int any = min(int((kind * float(last))), last - 1);
    int frame = ae3d_shaders_lit_splash_is_ring(which, draw) ? last : any;
    float u = fract(kind * 4096.0) < 0.5 ? inTexCoord.x : 1.0 - inTexCoord.x;
    int row = frame / draw.flip_columns;
    return float2((float((frame - row * draw.flip_columns)) + u) / float(draw.flip_columns), 1.0 - (float(row) + 1.0 - inTexCoord.y) / float(draw.flip_rows));
}

static float ae3d_shaders_lit_row_float(int f, const device float4* skin_rows) {
    return skin_rows[(f / 4)][(f - f / 4 * 4)];
}

static float4 ae3d_shaders_lit_last_place(int i, const device float4* skin_rows, constant Draw& draw) {
    if (draw.last_places > 0) {
        return skin_rows[(draw.last_places - 1 + i)];
    }
    int at = (0 - draw.last_places - 1) * 4 + i * 9;
    return float4(float3(ae3d_shaders_lit_row_float(at, skin_rows), ae3d_shaders_lit_row_float(at + 1, skin_rows), ae3d_shaders_lit_row_float(at + 2, skin_rows)), 1.0);
}

static float4x4 ae3d_shaders_lit_skin_bone(float joint, const device float4* skin_rows, constant Skin& skin) {
    int j = skin.base + int((joint + 0.5)) * 4;
    return float4x4(skin_rows[j], skin_rows[(j + 1)], skin_rows[(j + 2)], skin_rows[(j + 3)]);
}

static float4x4 ae3d_shaders_lit_skin_now_of(float4 inJoints, float4 inWeights, const device float4* skin_rows, constant Skin& skin) {
    return ((((inWeights.x * ae3d_shaders_lit_skin_bone(inJoints.x, skin_rows, skin)) + (inWeights.y * ae3d_shaders_lit_skin_bone(inJoints.y, skin_rows, skin))) + (inWeights.z * ae3d_shaders_lit_skin_bone(inJoints.z, skin_rows, skin))) + (inWeights.w * ae3d_shaders_lit_skin_bone(inJoints.w, skin_rows, skin)));
}

static float4x4 ae3d_shaders_lit_prev_bone(float joint, const device float4* skin_rows, constant Skin& skin) {
    int j = skin.prev_base + int((joint + 0.5)) * 3;
    return transpose(float4x4(skin_rows[j], skin_rows[(j + 1)], skin_rows[(j + 2)], float4(float3(0.0, 0.0, 0.0), 1.0)));
}

static float4x4 ae3d_shaders_lit_skin_prev_of(float4 inJoints, float4 inWeights, const device float4* skin_rows, constant Skin& skin) {
    return ((((inWeights.x * ae3d_shaders_lit_prev_bone(inJoints.x, skin_rows, skin)) + (inWeights.y * ae3d_shaders_lit_prev_bone(inJoints.y, skin_rows, skin))) + (inWeights.z * ae3d_shaders_lit_prev_bone(inJoints.z, skin_rows, skin))) + (inWeights.w * ae3d_shaders_lit_prev_bone(inJoints.w, skin_rows, skin)));
}

static float4 ae3d_shaders_lit_hook_extras(float3 tint, float along, float4 instanceExtras, constant Draw& draw) {
    if (draw.instanced != 0 && draw.points != 0) {
        return instanceExtras;
    }
    float opacity = 1.0;
    if (draw.instanced != 0 && draw.instance_colour > 1) {
        opacity = ae3d_shaders_lit_instance_opacity(instanceExtras.w, along);
    }
    return float4(tint, opacity);
}

static float4 ae3d_shaders_lit_hook_data(float4 instanceData, constant Draw& draw) {
    if (draw.instanced != 0 && draw.points == 0) {
        return instanceData;
    }
    return float4(0.0);
}

static HookVertex ae3d_shaders_lit_vertex_hook(HookVertex v) {
    return v;
}

static float2 ae3d_shaders_lit_pushed_lean(float3 foot, int then, constant Presses& presses) {
    float2 lean = float2(0.0, 0.0);
    float most = 0.0;
    int i = 0;
    while (i < 32) {
        if (i >= presses.count) {
            break;
        }
        float4 a = presses.at[i];
        float4 m = presses.motion[i];
        float cx = a.x;
        float cz = a.z;
        float strength = m.x;
        if (then != 0) {
            cx = m.z;
            cz = m.w;
            strength = m.y;
        }
        float2 d = float2(foot.x - cx, foot.z - cz);
        float r = length(d);
        float reach = max(a.w, 0.01);
        float gap = abs(foot.y - a.y);
        if (r < reach && strength > 0.0 && gap < reach * 2.0) {
            float f = 1.0 - r / reach;
            float push = f * f * strength * clamp(2.0 - gap / reach, 0.0, 1.0);
            lean = lean + d * (push / max(r, 0.0001));
            most = max(most, push);
        }
        i = i + 1;
    }
    float size = length(lean);
    if (size > most && size > 0.0) {
        lean = lean * (most / size);
    }
    return lean;
}

static float3 ae3d_shaders_lit_pushed_bend(float3 p, float3 foot, float height, float2 lean) {
    float size = length(lean);
    if (size <= 0.0) {
        return float3(0.0);
    }
    float reach = max(height, 0.01);
    float rise = max(p.y - foot.y, 0.0);
    float h = min(rise / reach, 1.5);
    float angle = min(size, 1.0) * 1.3;
    float2 way = lean / size;
    float over = reach * h * h * sin(angle);
    float drop = rise * h * (1.0 - cos(angle));
    return float3(way.x * over, 0.0 - drop, way.y * over);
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

static float ae3d_shaders_lit_wind_push(float2 at, float2 drift, constant WorldState& world) {
    if (world.wind.z <= 0.0) {
        return 0.0;
    }
    float gust = ae3d_shaders_lit_cloud_noise2((at - drift) * (1.0 / 16.0), 6144.0, 91.0);
    return world.wind.z * 0.1 * (1.0 - world.wind.w + world.wind.w * 2.0 * gust);
}

static float3 ae3d_shaders_lit_leaf_shake(float spot, float t) {
    return float3(sin(t * (6.283185307179586 * 2867.0 / 1024.0) + spot), sin(t * (6.283185307179586 * 3739.0 / 1024.0) + spot * 1.31 + 1.7), cos(t * (6.283185307179586 * 2381.0 / 1024.0) + spot * 0.83));
}

static float3 ae3d_shaders_lit_wind_sway(float3 p, float3 origin, int mode, float4 sway, float cutout, float t, float2 drift, constant WorldState& world) {
    if (mode == 0 || world.wind.z <= 0.0) {
        return float3(0.0);
    }
    float2 dir = float2(world.wind.x, world.wind.y);
    float2 across = float2(0.0 - world.wind.y, world.wind.x);
    float push = ae3d_shaders_lit_wind_push(origin.xz, drift, world) / max(sway.x, 0.05);
    float phase = ae3d_shaders_lit_cloud_hash(float3(floor(origin.x * 8.0), floor(origin.z * 8.0), 17.0)) * 6.2831853;
    float reach = max(sway.y, 0.01);
    float rise = max(p.y - origin.y, 0.0);
    float h = min(rise / reach, 1.5);
    if (mode == 1) {
        float bend = h * h * push * reach * 0.06;
        float lean = bend * (1.0 + 0.3 * sin(t * (6.283185307179586 * 225.0 / 1024.0) + phase));
        float side = bend * 0.25 * sin(t * (6.283185307179586 * 317.0 / 1024.0) + phase * 1.7);
        float leafy = 0.2 + 0.8 * step(0.0001, cutout);
        float outward = min(length(p.xz - origin.xz) / (reach * 0.35), 1.0);
        float flutter = 0.006 * reach * (0.3 + push) * min(h, 1.0) * leafy * (0.4 + 0.6 * outward);
        float3 shake = ae3d_shaders_lit_leaf_shake(phase + p.x * 1.9 + p.y * 2.7 + p.z * 1.3, t) * flutter;
        float drop = (lean * lean + side * side) * 0.5 / max(rise, reach * 0.1);
        return float3(dir.x * lean + across.x * side, 0.0 - drop, dir.y * lean + across.y * side) + shake;
    } else if (mode == 2) {
        float tip = h * h;
        float lean = min(push * 0.5, 0.9) * reach * tip * (0.75 + 0.25 * sin(t * (6.283185307179586 * 921.0 / 1024.0) + phase + dot(origin.xz, dir) * 0.35));
        float drop = lean * lean * 0.5 / max(rise, reach * 0.1);
        return float3(dir.x * lean, 0.0 - drop, dir.y * lean);
    }
    float away = length(p - origin);
    float w = min(away / reach, 1.0);
    float stream = 0.15 * push * reach * w;
    float ripple = 0.07 * reach * w * (0.3 + push) * sin(away * (6.2831853 / max(reach * 0.6, 0.05)) - t * (6.283185307179586 * 1638.0 / 1024.0) + phase);
    return float3(dir.x * stream + across.x * ripple, ripple * 0.3, dir.y * stream + across.y * ripple);
}

static Blade ae3d_shaders_lit_meadow_device_blade(float3 inPosition, float4x4 instanceModel, float3 instanceColor, constant Draw& draw, constant Eye& eye) {
    float t = inPosition.y;
    float side = inPosition.z;
    float4 c0 = instanceModel[0];
    float4 c1 = instanceModel[1];
    float4 c2 = instanceModel[2];
    float3 root = c0.xyz;
    float tall = c0.w;
    float3 way = float3(c1.x, 0.0, c1.y);
    float lean = c1.w;
    float3 up = float3(0.0, 1.0, 0.0);
    float3 tip = root + up * (tall * sqrt(max(1.0 - lean * lean, 0.0))) + way * (tall * lean);
    float3 p1 = root + up * (tall * 0.45);
    float3 p2 = mix(p1, tip, 0.5) + up * (tall * 0.25 * c2.x);
    float u = 1.0 - t;
    float3 curve = root * (u * u * u) + p1 * (3.0 * u * u * t) + p2 * (3.0 * u * t * t) + tip * (t * t * t);
    float3 slope = (p1 - root) * (3.0 * u * u) + (p2 - p1) * (6.0 * u * t) + (tip - p2) * (3.0 * t * t);
    float3 to_eye = normalize(eye.position - root);
    float3 flat_eye = normalize(float3(to_eye.x, 0.0, to_eye.z) + float3(0.0001, 0.0, 0.0));
    float3 across0 = float3(0.0 - way.z, 0.0, way.x);
    float3 eye_side = float3(0.0 - flat_eye.z, 0.0, flat_eye.x);
    float edge = 1.0 - abs(dot(flat_eye, way));
    float3 eye_across = eye_side * (step(0.0, dot(across0, eye_side)) * 2.0 - 1.0);
    float3 across = normalize(mix(across0, eye_across, 0.6 * edge));
    float half_width = c1.z * 0.5 * (1.0 - pow(t, 1.5));
    float3 at = curve + across * (side * half_width);
    float3 face0 = normalize(cross(slope, across));
    float3 face = face0 * (step(0.0, dot(face0, to_eye)) * 2.0 - 1.0);
    float3 rounded = normalize(face + across * (side * 0.45));
    float far = smoothstep(8.0, 60.0, distance(eye.position, root));
    float3 normal = normalize(mix(rounded, up, 0.3 + 0.5 * far));
    float3 tint = mix(draw.meadow_root.xyz, draw.meadow_tip.xyz, t) * instanceColor * (0.7 + 0.3 * t);
    return Blade{at, root, max(tall, 0.01), normal, float2(c2.y, c2.z), tint};
}

static float4 ae3d_shaders_lit_blade_hash(float cx, float cz, float b) {
    uint vx = uint(int(cx));
    uint vy = uint(int(cz));
    uint vz = uint(int(b));
    vx = vx * 0x5F356495;
    vy = vy * uint(-482951495);
    vz = vz * uint(-1496170881);
    uint n = (vx ^ vy ^ vz) * 0x5F356495;
    n = n ^ n >> 16u;
    n = n * 0x7FEB352D;
    n = n ^ n >> 15u;
    n = n * uint(-2073254261);
    n = n ^ n >> 16u;
    return float4(float3(float((n & 255u)) + 0.5, float((n >> 8u & 255u)) + 0.5, float((n >> 16u & 255u)) + 0.5), float((n >> 24u)) + 0.5) * (1.0 / 256.0);
}

static float4 ae3d_shaders_lit_field_texel(int x, int y, int w, int h, texture2d<float> field_map, sampler ae_smp_field_map) {
    float4 c = field_map.read(uint2(int2(clamp(x, 0, w - 1), clamp(y, 0, h - 1))), 0);
    return float4(float3((c.x * 65280.0 + c.y * 255.0) / 65535.0, c.z, c.w), 0.0);
}

static float4 ae3d_shaders_lit_field_at(float2 uv, float2 texels, texture2d<float> field_map, sampler ae_smp_field_map) {
    int w = int(texels.x);
    int h = int(texels.y);
    float px = uv.x * texels.x - 0.5;
    float py = uv.y * texels.y - 0.5;
    float x0 = floor(px);
    float y0 = floor(py);
    float fx = px - x0;
    float fy = py - y0;
    int ix = int(x0);
    int iy = int(y0);
    float4 a = ae3d_shaders_lit_field_texel(ix, iy, w, h, field_map, ae_smp_field_map);
    float4 b = ae3d_shaders_lit_field_texel(ix + 1, iy, w, h, field_map, ae_smp_field_map);
    float4 c = ae3d_shaders_lit_field_texel(ix, iy + 1, w, h, field_map, ae_smp_field_map);
    float4 d = ae3d_shaders_lit_field_texel(ix + 1, iy + 1, w, h, field_map, ae_smp_field_map);
    return mix(mix(a, b, fx), mix(c, d, fx), fy);
}

static Blade ae3d_shaders_lit_meadow_blade(float3 inPosition, float4x4 instanceModel, float3 instanceColor, constant Draw& draw, constant Eye& eye, texture2d<float> field_map, sampler ae_smp_field_map) {
    if (draw.meadow == 2) {
        return ae3d_shaders_lit_meadow_device_blade(inPosition, instanceModel, instanceColor, draw, eye);
    }
    float4 cell = instanceModel[0];
    float b = floor(inPosition.x + 0.5);
    float t = inPosition.y;
    float side = inPosition.z;
    float cx = floor(cell.x / cell.w + 0.5);
    float cz = floor(cell.z / cell.w + 0.5);
    float4 r = ae3d_shaders_lit_blade_hash(cx, cz, b);
    float r1 = r.x;
    float r2 = r.y;
    float r3 = r.z;
    float r4 = r.w;
    float r5 = fract(r1 * 7.13 + r4 * 5.31);
    float2 root_xz = float2(cell.x + r1 * cell.w, cell.z + r2 * cell.w);
    float2 uv = float2((root_xz.x - draw.meadow_field.x) * draw.meadow_field.z, (root_xz.y - draw.meadow_field.y) * draw.meadow_field.w);
    float inside = step(0.0, uv.x) * step(0.0, uv.y) * step(uv.x, 1.0) * step(uv.y, 1.0);
    float4 ground = ae3d_shaders_lit_field_at(uv, float2(draw.meadow_heights.z, draw.meadow_heights.w), field_map, ae_smp_field_map);
    float ground_y = draw.meadow_heights.x + ground.x * draw.meadow_heights.y;
    float3 root = float3(root_xz.x, ground_y, root_xz.y);
    float alive = inside * step(r3, ground.y * draw.meadow_lod.z) * (1.0 - step(0.5, ground.z));
    float near = 1.0 - smoothstep(draw.meadow_fade.x, draw.meadow_fade.y, distance(eye.position, root));
    float tall = draw.meadow_blade.x * (0.6 + 0.8 * r4) * near * alive * (1.0 - ground.z);
    float wide = draw.meadow_blade.y * draw.meadow_lod.y * (0.7 + 0.6 * r5) * alive;
    float turn = fract(r1 * 7.13 + r2 * 3.71) * 6.2831853;
    float2 facing = float2(cos(turn), sin(turn));
    float2 across = float2(0.0 - facing.y, facing.x);
    float lean = tall * (0.1 + 0.3 * r4) * t * t * (1.0 + 1.25 * draw.meadow_lod.w);
    float half_width = wide * 0.5 * (1.0 - t);
    float3 at = float3(root.x + across.x * side * half_width + facing.x * lean, ground_y + t * tall, root.z + across.y * side * half_width + facing.y * lean);
    float3 normal = normalize(float3(facing.x * 0.6, 1.0, facing.y * 0.6));
    float shade = 1.0 + (r5 - 0.5) * draw.meadow_root.w;
    float3 tint = mix(draw.meadow_root.xyz, draw.meadow_tip.xyz, t) * shade;
    return Blade{at, root, max(tall, 0.01), normal, uv, tint};
}

vertex ae_lit_vertex_out ae_lit_vertex_vertex(
    ae_lit_vertex_in ae_in [[stage_in]],
    constant DrawBlock& ae_set0 [[buffer(0)]],
    constant CameraBlock& ae_set1 [[buffer(1)]],
    constant WorldBlock& ae_set2 [[buffer(2)]],
    texture2d<float> shelter_map [[texture(0)]], sampler ae_smp_shelter_map [[sampler(0)]],
    texture2d<float> field_map [[texture(1)]], sampler ae_smp_field_map [[sampler(1)]],
    const device float4* skin_rows [[buffer(8)]],
    uint ae_vertex_id [[vertex_id]],
    uint ae_instance_id [[instance_id]]) {
    ae_lit_vertex_out ae_out;
    float3 inPosition = ae_in.inPosition;
    float2 inTexCoord = ae_in.inTexCoord;
    float3 inNormal = ae_in.inNormal;
    float4x4 instanceModel = float4x4(ae_in.instanceModel_0, ae_in.instanceModel_1, ae_in.instanceModel_2, ae_in.instanceModel_3);
    float3 instanceColor = ae_in.instanceColor;
    float4 inJoints = ae_in.inJoints;
    float4 inWeights = ae_in.inWeights;
    float inOcclusion = ae_in.inOcclusion;
    float2 inMaskUV = ae_in.inMaskUV;
    float4 instanceExtras = ae_in.instanceExtras;
    float4 inColour = ae_in.inColour;
    float4 inSplat = ae_in.inSplat;
    float4 instanceData = ae_in.instanceData;
    constant Draw& draw = ae_set0.draw;
    constant DrawMaterial& material = ae_set0.material;
    constant Cut& cut = ae_set0.cut;
    constant Skin& skin = ae_set0.skin;
    constant Eye& eye = ae_set1.eye;
    constant WorldState& world = ae_set2.world;
    constant Presses& presses = ae_set2.presses;
    constant Overhead& overhead = ae_set2.overhead;
    float clip_limb = ae3d_shaders_lit_clip_limb_of(inJoints, inWeights, draw, cut);
    float2 mask_uv = inMaskUV.x < -0.5 ? inTexCoord : inMaskUV;
    float4x4 model_matrix0 = draw.instanced != 0 ? (draw.model * instanceModel) : draw.model;
    float4x4 model_matrix = model_matrix0;
    float particle_alpha = 1.0;
    if (draw.instanced != 0 && draw.points == 0 && draw.instance_colour > 1) {
        particle_alpha = ae3d_shaders_lit_instance_opacity(instanceExtras.w, inTexCoord.y);
    }
    float3 flip_next = float3(0.0, 0.0, -1.0);
    float2 tex_coord = inTexCoord;
    float4 splat = inSplat;
    if (draw.instanced != 0 && draw.points != 0) {
        float4 point = ae3d_shaders_lit_drift_place(instanceModel[0], draw);
        particle_alpha = instanceExtras.x;
        float lands = ae3d_shaders_lit_shelter_lands(point.xyz, draw.billboard == 4 ? 0 : draw.shelter, draw, shelter_map, ae_smp_shelter_map, overhead);
        if (draw.flip_columns > 0 && draw.flip_rows > 0) {
            int frames = draw.flip_columns * draw.flip_rows;
            float at = clamp(instanceExtras.y, 0.0, 1.0) * float((frames - 1));
            int frame = min(int(at), frames - 1);
            int next = min(frame + 1, frames - 1);
            float column = float((frame - frame / draw.flip_columns * draw.flip_columns));
            float row = float((frame / draw.flip_columns));
            tex_coord = float2((column + inTexCoord.x) / float(draw.flip_columns), 1.0 - (row + 1.0 - inTexCoord.y) / float(draw.flip_rows));
            float next_column = float((next - next / draw.flip_columns * draw.flip_columns));
            float next_row = float((next / draw.flip_columns));
            flip_next = float3((next_column + inTexCoord.x) / float(draw.flip_columns), 1.0 - (next_row + 1.0 - inTexCoord.y) / float(draw.flip_rows), at - float(frame));
        }
        model_matrix = float4x4(draw.model[0] * point.w, draw.model[1] * point.w, draw.model[2] * point.w, float4(point.xyz, 1.0));
        if (draw.billboard == 3) {
            StreakPlace placed = ae3d_shaders_lit_streak_place(int(ae_instance_id), point.xyz, length(draw.model[0].xyz) * point.w, length(draw.model[1].xyz) * point.w, float2(draw.lens_spread, draw.lens_focus), lands, draw, eye, world);
            model_matrix = placed.frame;
            particle_alpha = particle_alpha * placed.alpha;
        } else if (draw.billboard == 4) {
            StreakPlace splash = ae3d_shaders_lit_splash_place(int(ae_instance_id), point.xyz, length(draw.model[0].xyz) * point.w, length(draw.model[1].xyz) * point.w, draw, eye, world, shelter_map, ae_smp_shelter_map, overhead);
            tex_coord = ae3d_shaders_lit_splash_uv(int(ae_instance_id), inTexCoord, draw);
            flip_next = float3(0.0, 0.0, -1.0);
            model_matrix = splash.frame;
            particle_alpha = particle_alpha * splash.alpha;
        } else if (draw.billboard > 0) {
            float3 to_eye = eye.position - point.xyz;
            float3 up0 = float3(0.0, 1.0, 0.0);
            float3 forward = float3(0.0);
            if (draw.billboard == 1) {
                forward = normalize(float3(to_eye.x, 0.0, to_eye.z));
            } else {
                forward = normalize(to_eye);
            }
            float3 right0 = normalize(cross(up0, forward));
            float3 up1 = cross(forward, right0);
            float cn = cos(instanceExtras.z);
            float sn = sin(instanceExtras.z);
            float3 turned = right0 * cn + up1 * sn;
            float3 up = up1 * cn - right0 * sn;
            float3 right = turned * max(instanceExtras.w, 1.0);
            float sx = length(draw.model[0].xyz) * point.w;
            float sy = length(draw.model[1].xyz) * point.w;
            float sz = length(draw.model[2].xyz) * point.w;
            model_matrix = float4x4(float4(right * sx, 0.0), float4(up * sy, 0.0), float4(forward * sz, 0.0), float4(point.xyz + up * (sy * draw.lift), 1.0));
            splat = float4(point.xyz + up * (sy * draw.lift), 0.5 * sy);
        }
        if (lands < 0.5 && draw.billboard != 3) {
            model_matrix = float4x4(float4(0.0), float4(0.0), float4(0.0), float4(point.xyz, 1.0));
            particle_alpha = 0.0;
        }
    }
    float4 posed0 = float4(inPosition, 1.0);
    float4 posed = posed0;
    float4 posed_prev = posed0;
    if (draw.last_places != 0) {
        posed_prev = ae3d_shaders_lit_last_place(int(ae_vertex_id), skin_rows, draw);
    }
    float3 posed_normal = inNormal;
    if (draw.skinned != 0) {
        float4x4 skin_now = ae3d_shaders_lit_skin_now_of(inJoints, inWeights, skin_rows, skin);
        float4x4 skin_prev = ae3d_shaders_lit_skin_prev_of(inJoints, inWeights, skin_rows, skin);
        posed_prev = (skin_prev * posed_prev);
        posed = (skin_now * posed0);
        posed_normal = (ae_mat3(skin_now) * inNormal);
    }
    float4x4 prev_model_matrix0 = draw.instanced != 0 ? (draw.prev_model * instanceModel) : draw.prev_model;
    float4x4 prev_model_matrix = prev_model_matrix0;
    if (draw.instanced > 1) {
        prev_model_matrix = ae3d_shaders_lit_prev_bone(float(int(ae_instance_id)), skin_rows, skin);
    }
    if (draw.instanced != 0 && draw.points != 0) {
        prev_model_matrix = model_matrix;
    }
    float3 frag_pos0 = (model_matrix * posed).xyz;
    float3 frag_pos = frag_pos0;
    float4 clip_now0 = ((eye.view_projection * model_matrix) * posed);
    float4 clip_now = clip_now0;
    float4 clip_prev0 = ((eye.prev_view_projection * prev_model_matrix) * posed_prev);
    float4 clip_prev = clip_prev0;
    float3 normal0 = normalize((ae_mat3(model_matrix) * posed_normal));
    float3 tint0 = draw.instanced != 0 && draw.instance_colour > 0 ? instanceColor : float3(1.0, 1.0, 1.0);
    float4 hook_extras0 = ae3d_shaders_lit_hook_extras(tint0, inTexCoord.y, instanceExtras, draw);
    float4 hook_data0 = ae3d_shaders_lit_hook_data(instanceData, draw);
    float3 tint = tint0;
    float4 paint = float4(1.0);
    if (draw.vertex_colour != 0) {
        paint = inColour;
        tint = tint0 * inColour.xyz;
    }
    float3 was0 = (prev_model_matrix * posed_prev).xyz;
    HookVertex hooked = ae3d_shaders_lit_vertex_hook(HookVertex{frag_pos0, normal0, tex_coord, tint, paint, posed.xyz, model_matrix[3].xyz, hook_extras0, eye.position, world.wind_clock.x, world.wind, hook_data0});
    HookVertex hooked_was = ae3d_shaders_lit_vertex_hook(HookVertex{was0, normal0, tex_coord, tint, paint, posed_prev.xyz, prev_model_matrix[3].xyz, hook_extras0, eye.position, world.wind_clock.y, world.wind, hook_data0});
    float3 hook_shift = hooked.position - frag_pos0;
    float3 stood = frag_pos0;
    float3 stood_was = was0;
    if (dot(hook_shift, hook_shift) > 0.0) {
        stood = hooked.position;
        stood_was = hooked_was.position;
        frag_pos = stood;
        clip_now = (eye.view_projection * float4(stood, 1.0));
        clip_prev = (eye.prev_view_projection * float4(stood_was, 1.0));
    }
    tex_coord = hooked.uv;
    if (draw.sway.z > 0.0 && presses.count > 0) {
        float3 foot = model_matrix[3].xyz;
        float3 foot_was = prev_model_matrix[3].xyz;
        float2 lean = ae3d_shaders_lit_pushed_lean(float3(stood.x, foot.y, stood.z), 0, presses);
        float2 lean_was = ae3d_shaders_lit_pushed_lean(float3(stood_was.x, foot_was.y, stood_was.z), 1, presses);
        stood = stood + ae3d_shaders_lit_pushed_bend(stood, foot, draw.sway.w, lean * draw.sway.z);
        stood_was = stood_was + ae3d_shaders_lit_pushed_bend(stood_was, foot_was, draw.sway.w, lean_was * draw.sway.z);
        frag_pos = stood;
        clip_now = (eye.view_projection * float4(stood, 1.0));
        clip_prev = (eye.prev_view_projection * float4(stood_was, 1.0));
    }
    if (draw.sway_mode != 0) {
        frag_pos = stood + ae3d_shaders_lit_wind_sway(stood, model_matrix[3].xyz, draw.sway_mode, draw.sway, material.cutout, world.wind_clock.x, world.wind_drift.xy, world);
        clip_now = (eye.view_projection * float4(frag_pos, 1.0));
        float3 was_swayed = stood_was + ae3d_shaders_lit_wind_sway(stood_was, prev_model_matrix[3].xyz, draw.sway_mode, draw.sway, material.cutout, world.wind_clock.y, float2(world.wind_drift.z, world.wind_drift.w), world);
        clip_prev = (eye.prev_view_projection * float4(was_swayed, 1.0));
    }
    float3 normal_out = hooked.normal;
    float3 instance_colour = hooked.colour;
    float4 handed = hooked.data;
    if (draw.instance_colour < 0) {
        handed = float4(instanceColor, 1.0);
    }
    float4 light_space = (draw.light_space * float4(frag_pos, 1.0));
    if (draw.meadow != 0) {
        Blade blade = ae3d_shaders_lit_meadow_blade(inPosition, instanceModel, instanceColor, draw, eye, field_map, ae_smp_field_map);
        float4 bend = float4(float3(draw.meadow_blade.z, blade.height, 0.0), 0.0);
        float3 blade_now = blade.at;
        float3 blade_was = blade.at;
        if (draw.sway.z > 0.0 && presses.count > 0) {
            blade_now = blade.at + ae3d_shaders_lit_pushed_bend(blade.at, blade.root, blade.height, ae3d_shaders_lit_pushed_lean(blade.root, 0, presses) * draw.sway.z);
            blade_was = blade.at + ae3d_shaders_lit_pushed_bend(blade.at, blade.root, blade.height, ae3d_shaders_lit_pushed_lean(blade.root, 1, presses) * draw.sway.z);
        }
        frag_pos = blade_now + ae3d_shaders_lit_wind_sway(blade_now, blade.root, 2, bend, 0.0, world.wind_clock.x, world.wind_drift.xy, world);
        float3 was_at = blade_was + ae3d_shaders_lit_wind_sway(blade_was, blade.root, 2, bend, 0.0, world.wind_clock.y, float2(world.wind_drift.z, world.wind_drift.w), world);
        clip_now = (eye.view_projection * float4(frag_pos, 1.0));
        clip_prev = (eye.prev_view_projection * float4(was_at, 1.0));
        normal_out = blade.normal;
        tex_coord = blade.uv;
        instance_colour = blade.tint;
        light_space = (draw.light_space * float4(frag_pos, 1.0));
    }
    ae_out.ae_position = clip_now;
    ae_out.fragTexCoord = tex_coord;
    ae_out.Normal = normal_out;
    ae_out.FragPos = frag_pos;
    ae_out.InstanceColor = instance_colour;
    ae_out.FragPosLightSpace = light_space;
    ae_out.Occlusion = inOcclusion;
    ae_out.ClipNow = clip_now;
    ae_out.ClipPrev = clip_prev;
    ae_out.BindPos = inPosition;
    ae_out.ClipLimb = clip_limb;
    ae_out.MaskUV = mask_uv;
    ae_out.ParticleAlpha = particle_alpha;
    ae_out.FlipNext = flip_next;
    ae_out.Splat = splat;
    ae_out.HookData = handed;
    ae_out.ae_position.y = -ae_out.ae_position.y;
    return ae_out;
}
