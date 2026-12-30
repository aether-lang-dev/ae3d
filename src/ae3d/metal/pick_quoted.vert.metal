// pick_vertex: written by ae3d.gpu from its quote.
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

struct Skin {
    int base;
    int prev_base;
    char ae_pad0[8];
};
static_assert(sizeof(Skin) == 16, "Skin: std140");
static_assert(__builtin_offsetof(Skin, base) == 0, "Skin.base: std140");
static_assert(__builtin_offsetof(Skin, prev_base) == 4, "Skin.prev_base: std140");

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
};
static_assert(sizeof(WorldBlock) == 2752, "WorldBlock: std140");
static_assert(__builtin_offsetof(WorldBlock, world) == 0, "WorldBlock.world: std140");
static_assert(__builtin_offsetof(WorldBlock, presses) == 1712, "WorldBlock.presses: std140");

struct ae_pick_vertex_in {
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
    float4 instanceExtras [[attribute(13)]];
    float4 inColour [[attribute(14)]];
    float4 instanceData [[attribute(11)]];
};

struct ae_pick_vertex_out {
    float4 ae_position [[position]];
    float2 fragTexCoord [[user(locn0)]];
    float3 Normal [[user(locn1)]];
    float3 FragPos [[user(locn2)]];
    float3 BindPos [[user(locn3)]];
    float ClipLimb [[user(locn4)]];
    float Instance [[user(locn5)]];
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

static float4x4 ae3d_shaders_lit_skin_bone(float joint, const device float4* skin_rows, constant Skin& skin) {
    int j = skin.base + int((joint + 0.5)) * 4;
    return float4x4(skin_rows[j], skin_rows[(j + 1)], skin_rows[(j + 2)], skin_rows[(j + 3)]);
}

static float4x4 ae3d_shaders_lit_skin_now_of(float4 inJoints, float4 inWeights, const device float4* skin_rows, constant Skin& skin) {
    return ((((inWeights.x * ae3d_shaders_lit_skin_bone(inJoints.x, skin_rows, skin)) + (inWeights.y * ae3d_shaders_lit_skin_bone(inJoints.y, skin_rows, skin))) + (inWeights.z * ae3d_shaders_lit_skin_bone(inJoints.z, skin_rows, skin))) + (inWeights.w * ae3d_shaders_lit_skin_bone(inJoints.w, skin_rows, skin)));
}

static float ae3d_shaders_lit_instance_opacity(float held, float along) {
    if (held < 2.0) {
        return held;
    }
    float both = held - 2.0;
    float first = floor(both / 2048.0);
    return mix(first, both - first * 2048.0, clamp(along, 0.0, 1.0)) / 2047.0;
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

static float3 ae3d_shaders_lit_pushed_bend(float3 p, float3 foot, float2 lean, constant Draw& draw) {
    float size = length(lean);
    if (size <= 0.0) {
        return float3(0.0);
    }
    float reach = max(draw.sway.w, 0.01);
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

static float3 ae3d_shaders_lit_leaf_shake(float spot, constant WorldState& world) {
    return float3(sin(world.wind_clock.x * (6.283185307179586 * 2867.0 / 1024.0) + spot), sin(world.wind_clock.x * (6.283185307179586 * 3739.0 / 1024.0) + spot * 1.31 + 1.7), cos(world.wind_clock.x * (6.283185307179586 * 2381.0 / 1024.0) + spot * 0.83));
}

static float3 ae3d_shaders_lit_wind_sway(float3 p, float3 origin, float2 drift, constant Draw& draw, constant DrawMaterial& material, constant WorldState& world) {
    if (draw.sway_mode == 0 || world.wind.z <= 0.0) {
        return float3(0.0);
    }
    float2 dir = float2(world.wind.x, world.wind.y);
    float2 across = float2(0.0 - world.wind.y, world.wind.x);
    float push = ae3d_shaders_lit_wind_push(origin.xz, drift, world) / max(draw.sway.x, 0.05);
    float phase = ae3d_shaders_lit_cloud_hash(float3(floor(origin.x * 8.0), floor(origin.z * 8.0), 17.0)) * 6.2831853;
    float reach = max(draw.sway.y, 0.01);
    float rise = max(p.y - origin.y, 0.0);
    float h = min(rise / reach, 1.5);
    if (draw.sway_mode == 1) {
        float bend = h * h * push * reach * 0.06;
        float lean = bend * (1.0 + 0.3 * sin(world.wind_clock.x * (6.283185307179586 * 225.0 / 1024.0) + phase));
        float side = bend * 0.25 * sin(world.wind_clock.x * (6.283185307179586 * 317.0 / 1024.0) + phase * 1.7);
        float leafy = 0.2 + 0.8 * step(0.0001, material.cutout);
        float outward = min(length(p.xz - origin.xz) / (reach * 0.35), 1.0);
        float flutter = 0.006 * reach * (0.3 + push) * min(h, 1.0) * leafy * (0.4 + 0.6 * outward);
        float3 shake = ae3d_shaders_lit_leaf_shake(phase + p.x * 1.9 + p.y * 2.7 + p.z * 1.3, world) * flutter;
        float drop = (lean * lean + side * side) * 0.5 / max(rise, reach * 0.1);
        return float3(dir.x * lean + across.x * side, 0.0 - drop, dir.y * lean + across.y * side) + shake;
    } else if (draw.sway_mode == 2) {
        float tip = h * h;
        float lean = min(push * 0.5, 0.9) * reach * tip * (0.75 + 0.25 * sin(world.wind_clock.x * (6.283185307179586 * 921.0 / 1024.0) + phase + dot(origin.xz, dir) * 0.35));
        float drop = lean * lean * 0.5 / max(rise, reach * 0.1);
        return float3(dir.x * lean, 0.0 - drop, dir.y * lean);
    }
    float away = length(p - origin);
    float w = min(away / reach, 1.0);
    float stream = 0.15 * push * reach * w;
    float ripple = 0.07 * reach * w * (0.3 + push) * sin(away * (6.2831853 / max(reach * 0.6, 0.05)) - world.wind_clock.x * (6.283185307179586 * 1638.0 / 1024.0) + phase);
    return float3(dir.x * stream + across.x * ripple, ripple * 0.3, dir.y * stream + across.y * ripple);
}

vertex ae_pick_vertex_out ae_pick_vertex_vertex(
    ae_pick_vertex_in ae_in [[stage_in]],
    constant DrawBlock& ae_set0 [[buffer(0)]],
    constant CameraBlock& ae_set1 [[buffer(1)]],
    constant WorldBlock& ae_set2 [[buffer(2)]],
    const device float4* skin_rows [[buffer(8)]],
    uint ae_instance_id [[instance_id]]) {
    ae_pick_vertex_out ae_out;
    float3 inPosition = ae_in.inPosition;
    float2 inTexCoord = ae_in.inTexCoord;
    float3 inNormal = ae_in.inNormal;
    float4x4 instanceModel = float4x4(ae_in.instanceModel_0, ae_in.instanceModel_1, ae_in.instanceModel_2, ae_in.instanceModel_3);
    float3 instanceColor = ae_in.instanceColor;
    float4 inJoints = ae_in.inJoints;
    float4 inWeights = ae_in.inWeights;
    float4 instanceExtras = ae_in.instanceExtras;
    float4 inColour = ae_in.inColour;
    float4 instanceData = ae_in.instanceData;
    constant Draw& draw = ae_set0.draw;
    constant DrawMaterial& material = ae_set0.material;
    constant Cut& cut = ae_set0.cut;
    constant Skin& skin = ae_set0.skin;
    constant Eye& eye = ae_set1.eye;
    constant WorldState& world = ae_set2.world;
    constant Presses& presses = ae_set2.presses;
    float clip_limb = ae3d_shaders_lit_clip_limb_of(inJoints, inWeights, draw, cut);
    float4x4 model_matrix = draw.instanced != 0 ? (draw.model * instanceModel) : draw.model;
    float4 posed0 = float4(inPosition, 1.0);
    float4 posed = posed0;
    float3 posed_normal = inNormal;
    if (draw.skinned != 0) {
        float4x4 skin_now = ae3d_shaders_lit_skin_now_of(inJoints, inWeights, skin_rows, skin);
        posed = (skin_now * posed0);
        posed_normal = (ae_mat3(skin_now) * inNormal);
    }
    float3 frag_pos0 = (model_matrix * posed).xyz;
    float3 frag_pos = frag_pos0;
    float4 clip_now0 = ((eye.view_projection * model_matrix) * posed);
    float4 clip_now = clip_now0;
    float3 tint0 = draw.instanced != 0 && draw.instance_colour > 0 ? instanceColor : float3(1.0, 1.0, 1.0);
    float4 hook_extras0 = ae3d_shaders_lit_hook_extras(tint0, inTexCoord.y, instanceExtras, draw);
    float4 hook_data0 = ae3d_shaders_lit_hook_data(instanceData, draw);
    float3 tint = tint0;
    float4 paint = float4(1.0);
    if (draw.vertex_colour != 0) {
        paint = inColour;
        tint = tint0 * inColour.xyz;
    }
    HookVertex hooked = ae3d_shaders_lit_vertex_hook(HookVertex{frag_pos0, normalize((ae_mat3(model_matrix) * posed_normal)), inTexCoord, tint, paint, posed.xyz, model_matrix[3].xyz, hook_extras0, eye.position, world.wind_clock.x, world.wind, hook_data0});
    float3 hook_shift = hooked.position - frag_pos0;
    float3 stood = frag_pos0;
    if (dot(hook_shift, hook_shift) > 0.0) {
        stood = hooked.position;
        frag_pos = stood;
        clip_now = (eye.view_projection * float4(stood, 1.0));
    }
    if (draw.sway.z > 0.0 && presses.count > 0) {
        float3 foot = model_matrix[3].xyz;
        float2 lean = ae3d_shaders_lit_pushed_lean(float3(stood.x, foot.y, stood.z), 0, presses);
        stood = stood + ae3d_shaders_lit_pushed_bend(stood, foot, lean * draw.sway.z, draw);
        frag_pos = stood;
        clip_now = (eye.view_projection * float4(stood, 1.0));
    }
    if (draw.sway_mode != 0) {
        frag_pos = stood + ae3d_shaders_lit_wind_sway(stood, model_matrix[3].xyz, world.wind_drift.xy, draw, material, world);
        clip_now = (eye.view_projection * float4(frag_pos, 1.0));
    }
    float3 normal_out = hooked.normal;
    ae_out.ae_position = clip_now;
    ae_out.fragTexCoord = hooked.uv;
    ae_out.Normal = normal_out;
    ae_out.FragPos = frag_pos;
    ae_out.BindPos = inPosition;
    ae_out.ClipLimb = clip_limb;
    ae_out.Instance = float(int(ae_instance_id));
    ae_out.ae_position.y = -ae_out.ae_position.y;
    return ae_out;
}
