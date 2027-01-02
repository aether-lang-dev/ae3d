#version 460
#extension GL_EXT_ray_query : require
// lit_rq: written by ae3d.gpu from its quote.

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
struct Wounds {
    int count;
    vec4 data[96];
    vec4 layers[4];
    float core;
};
struct Cut {
    int on;
    vec4 plane;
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
    vec4 section_plane;
    vec4 section_cap;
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
struct DrawMaterial {
    vec3 diffuse;
    vec3 specular;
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
    vec3 emissive;
    int emissive_map;
    int rough_metal_map;
    int occlusion_map;
    float occlusion_strength;
    float clearcoat;
    float clearcoat_roughness;
    int layers;
    vec4 layer_scale;
    vec4 layer_roughness;
    float layer_blend;
    vec4 parallax;
    vec4 parallax_steps;
    vec4 diffuse_transmission;
    vec4 anisotropy;
    float porosity;
    float brush;
    float glass_ior;
    float rain;
    float reflection_limit;
    float grazing_loss;
    vec2 sheet;
    float sheet_faces;
    float wet_roughness;
    float water_depth;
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
struct ShadowCascades {
    int on;
    mat4 matrices[4];
    vec4 splits;
    vec4 texel_world;
    int count;
};
struct Surface {
    int shadows;
    float shadow_intensity;
    float shadow_softness;
    int clearcoat;
    float clearcoat_roughness;
    float clearcoat_intensity;
    int sheen;
    vec3 sheen_colour;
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
struct SmokeLight {
    vec4 across;
    vec4 up;
    vec4 toward;
    vec4 low[3];
};
struct Draw {
    mat4 model;
    mat4 prev_model;
    mat4 light_space;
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
    vec4 sway;
    int meadow;
    float streak_rest;
    int last_places;
    int shelter;
    float shelter_fall;
    float point_pixel;
    float lens_spread;
    float lens_focus;
    vec4 streak;
    vec4 drift_low;
    vec4 drift_size;
    vec4 drift_way;
    vec4 meadow_field;
    vec4 meadow_heights;
    vec4 meadow_blade;
    vec4 meadow_lod;
    vec4 meadow_fade;
    vec4 meadow_root;
    vec4 meadow_tip;
};
struct Probes {
    int on;
    vec4 dims;
    vec4 base[2];
    vec4 spacing;
    vec4 atlas;
};
struct Weather {
    int fog;
    float fog_start;
    float fog_end;
    vec3 fog_radiance;
    float fog_intensity;
    vec4 fog_height;
};
struct Damage {
    int on;
    vec4 colours[4];
    vec4 rect;
    float clamp;
};
struct Reflections {
    int count;
    float reach;
    float rough_limit;
    int lamp_limit;
    vec4 at[8];
    vec4 low[8];
    vec4 high[8];
    vec4 air_low;
    vec4 air_cell;
    vec4 air_colour;
};
layout(std140, set = 0, binding = 0) uniform DrawBlock {
    Draw draw;
    DrawMaterial material;
    Surface shading;
    Cut cut;
    Wounds wounds;
    Damage damage;
};
layout(std140, set = 1, binding = 0) uniform CameraBlock {
    Eye eye;
    ShadowCascades cascades;
    Grid grid;
    Probes probes;
    Reflections reflections;
    SmokeLight smoke;
};
layout(std140, set = 2, binding = 0) uniform WorldBlock {
    WorldState world;
    Weather weather;
};
layout(set = 0, binding = 1) uniform sampler2D colour_map;
layout(set = 0, binding = 4) uniform sampler2D scene_depth;
layout(set = 1, binding = 1) uniform sampler2D shadow_map;
layout(set = 1, binding = 4) uniform sampler2D lamp_shadow_map;
layout(set = 2, binding = 3) uniform sampler2D sky_irradiance;
layout(set = 1, binding = 6) uniform sampler2D ddgi_irradiance;
layout(set = 1, binding = 7) uniform sampler2D ddgi_distance;
layout(set = 0, binding = 11) uniform sampler2D emissive_map;
layout(set = 2, binding = 1) uniform sampler2D sky_light;
layout(set = 2, binding = 2) uniform sampler2D brdf_lut;
layout(set = 0, binding = 12) uniform sampler2D surface_map;
layout(set = 0, binding = 14) uniform sampler2DArray layer_maps;
layout(set = 0, binding = 3) uniform sampler2D normal_map;
layout(set = 0, binding = 9) uniform sampler2D damage_mask;
layout(set = 1, binding = 9) uniform sampler2DArray decal_maps;
layout(set = 1, binding = 5) uniform sampler2D occlusion_map;
layout(set = 2, binding = 6) uniform sampler2DArray reflection_maps;
layout(std430, set = 1, binding = 2) readonly buffer cluster_lights_buffer { vec4 cluster_lights[]; };
layout(set = 2, binding = 4) uniform accelerationStructureEXT scene;
layout(std430, set = 2, binding = 5) readonly buffer cuts_buffer { vec4 cuts[]; };
layout(std430, set = 1, binding = 11) readonly buffer smoke_light_buffer { vec4 smoke_light[]; };
layout(std430, set = 1, binding = 3) readonly buffer cluster_words_buffer { float cluster_words[]; };
layout(std430, set = 1, binding = 8) readonly buffer ddgi_state_buffer { vec4 ddgi_state[]; };
layout(constant_id = 3) const bool ae_held0 = false;
layout(constant_id = 4) const bool ae_held1 = false;
layout(constant_id = 5) const bool ae_held2 = false;
layout(constant_id = 6) const bool ae_held3 = false;
layout(constant_id = 7) const bool ae_held4 = false;
layout(constant_id = 8) const bool ae_held5 = false;
layout(constant_id = 9) const bool ae_held6 = false;

struct SmokePuff {
    vec3 seen;
    vec3 view;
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
    vec3 irradiance;
    vec3 reflected;
    float overhead;
    float total;
};

struct Parallax {
    vec2 uv;
    float height;
    vec2 slope;
};

struct Tri {
    vec3 weights;
    vec2 x;
    vec2 y;
    vec2 z;
};

struct Hex {
    vec2 uv0;
    vec2 uv1;
    vec2 uv2;
    mat2 turn0;
    mat2 turn1;
    mat2 turn2;
    vec2 dx;
    vec2 dy;
    vec3 weights;
};

struct Ground {
    vec4 colour;
    vec3 normal;
    float rough;
    float variance;
    float height;
    vec4 shares;
};

struct TriGrad {
    vec2 xdx;
    vec2 xdy;
    vec2 ydx;
    vec2 ydy;
    vec2 zdx;
    vec2 zdy;
};

struct HexColour {
    vec4 colour;
    vec3 weights;
};

struct Frame {
    vec3 tangent;
    vec3 bitangent;
    vec3 normal;
};

struct MappedNormal {
    vec3 normal;
    float variance;
};

struct Laid {
    float share;
    vec3 colour;
    vec3 normal;
    float rough;
    float metal;
    float variance;
};

struct DecalSurface {
    vec3 albedo;
    vec3 normal;
    float rough;
};

struct OnGlass {
    vec3 normal;
    vec2 off;
    float steep;
    float pixel;
    vec3 u_way;
    vec3 v_way;
    float cover;
    vec3 face;
    float veil;
    float dirt;
    vec3 dust;
};

struct OnSheet {
    float veil;
    float thick;
    vec3 dust;
};

struct DropHere {
    vec2 off;
    float radius;
    float steep;
    float share;
};

struct Grain {
    vec3 along;
    float strength;
};

struct DirectLight {
    vec3 lit;
    vec3 through;
};

struct Lobe {
    vec3 n;
    vec3 v;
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
    vec4 light;
    float far;
};

struct SkyProbed {
    vec3 light;
    vec3 around;
    float over;
    float laid;
    vec3 reflected;
};

struct HookSurface {
    vec3 albedo;
    vec3 normal;
    float rough;
    float metal;
    float occlusion;
    vec3 emissive;
    float alpha;
    vec3 position;
    vec2 uv;
    vec3 colour;
    vec3 eye;
    float time;
    vec4 data;
};

struct HookShadow {
    vec3 position;
    vec3 face;
    vec3 moved;
    vec3 normal;
    vec4 data;
};

struct HookWater {
    float depth;
    vec2 uv;
    float alpha;
    vec4 data;
};

layout(location = 0) in vec2 fragTexCoord;
layout(location = 1) in vec3 Normal;
layout(location = 2) in vec3 FragPos;
layout(location = 3) in vec3 InstanceColor;
layout(location = 5) in float Occlusion;
layout(location = 6) in vec4 ClipNow;
layout(location = 7) in vec4 ClipPrev;
layout(location = 8) in vec3 BindPos;
layout(location = 9) in float ClipLimb;
layout(location = 10) in vec2 MaskUV;
layout(location = 11) in float ParticleAlpha;
layout(location = 12) in vec3 FlipNext;
layout(location = 13) in vec4 Splat;
layout(location = 14) in vec4 HookData;

bool ae_gone = false;

vec3 ae3d_shaders_lit_wound_unturn(vec4 q, vec3 v) {
    vec3 u = -q.xyz;
    vec3 t = cross(u, v) * 2.0;
    return v + t * q.w + cross(u, t);
}

float ae3d_shaders_lit_wound_depth(vec3 p) {
    float best = 2.0;
    for (int i = 0; i < 32; i += 1) {
        if (i >= (ae_held0 ? 0 : wounds.count)) {
            break;
        }
        if (wounds.data[i * 3].w > 0.5) {
            continue;
        }
        vec3 r = max(wounds.data[i * 3 + 1].xyz, vec3(0.0001));
        vec3 local = ae3d_shaders_lit_wound_unturn(wounds.data[i * 3 + 2], p - wounds.data[i * 3].xyz) / r;
        best = min(best, length(local));
    }
    return best;
}

bool ae3d_shaders_lit_left_out(bool gone) {
    if (((gone ? 0.0 : 1.0) + abs(dFdxFine(gone ? 0.0 : 1.0)) + abs(dFdyFine((gone ? 0.0 : 1.0) + abs(dFdxFine(gone ? 0.0 : 1.0)))) == 0.0)) {
        discard;
    }
    if (gone) {
        ae_gone = true;
    }
    return gone;
}

float ae3d_shaders_lit_clip_hash(vec3 p_in) {
    vec3 p0 = fract(p_in * 0.3183099 + vec3(0.71, 0.113, 0.419));
    vec3 p = p0 * 17.0;
    return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float ae3d_shaders_lit_clip_value_noise(vec3 p) {
    vec3 i = floor(p);
    vec3 f0 = fract(p);
    vec3 f = f0 * f0 * (vec3(3.0) - f0 * 2.0);
    return mix(mix(mix(ae3d_shaders_lit_clip_hash(i + vec3(0.0, 0.0, 0.0)), ae3d_shaders_lit_clip_hash(i + vec3(1.0, 0.0, 0.0)), f.x), mix(ae3d_shaders_lit_clip_hash(i + vec3(0.0, 1.0, 0.0)), ae3d_shaders_lit_clip_hash(i + vec3(1.0, 1.0, 0.0)), f.x), f.y), mix(mix(ae3d_shaders_lit_clip_hash(i + vec3(0.0, 0.0, 1.0)), ae3d_shaders_lit_clip_hash(i + vec3(1.0, 0.0, 1.0)), f.x), mix(ae3d_shaders_lit_clip_hash(i + vec3(0.0, 1.0, 1.0)), ae3d_shaders_lit_clip_hash(i + vec3(1.0, 1.0, 1.0)), f.x), f.y), f.z);
}

bool ae3d_shaders_lit_clipped_away(vec3 bind_pos) {
    if ((ae_held0 ? 0 : cut.on) == 0) {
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

bool ae3d_shaders_lit_faded_out(vec2 pixel) {
    if ((ae_held0 ? 0.0 : cut.fade) <= 0.0) {
        return false;
    }
    float grain = fract(52.9829189 * fract(0.06711056 * pixel.x + 0.00583715 * pixel.y));
    return fract(grain + cut.fade_turn) < (ae_held0 ? 0.0 : cut.fade);
}

bool ae3d_shaders_lit_sectioned_away() {
    if ((ae_held0 ? 0 : cut.section_on) == 0) {
        return false;
    }
    return dot(cut.section_plane.xyz, FragPos) > cut.section_plane.w;
}

vec2 ae3d_shaders_lit_velocity(vec4 now, vec4 prev, vec2 nudge) {
    if (now.w <= 0.0 || prev.w <= 0.0) {
        return vec2(0.0);
    }
    vec2 uv_now = now.xy / now.w * 0.5 + vec2(0.5) - nudge;
    vec2 uv_prev = prev.xy / prev.w * 0.5 + vec2(0.5);
    return uv_now - uv_prev;
}

layout(constant_id = 1) const bool ae_left = true;
bool ae3d_shaders_lit_blended() {
    return ae_left;
}

HookSurface ae3d_shaders_lit_surface_hook(HookSurface s) {
    return s;
}

vec2 ae3d_shaders_lit_quad_cell() {
    vec2 at = gl_FragCoord.xy;
    return vec2(at.x / max(abs(dFdxFine(at.x)), 1.0), at.y / max(abs(dFdyFine(at.y)), 1.0));
}

float ae3d_shaders_lit_quad_mean(float x) {
    vec2 at = ae3d_shaders_lit_quad_cell();
    vec2 toward = vec2(0.5) - (floor(at) - floor(at * 0.5) * 2.0);
    float across = x + dFdxFine(x) * toward.x;
    return across + dFdyFine(across) * toward.y;
}

bool ae3d_shaders_depth_camera_behind(float d, float surface, float tolerance) {
    if ((0.0) == 0.0) {
        return d < surface - tolerance;
    }
    return d > surface + tolerance;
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

vec3 ae3d_shaders_lit_surface_step(vec2 at, vec2 way, float d, vec3 behind) {
    float side = 1.0;
    float ahead = texture(scene_depth, (at + way) / eye.screen_size).x - d;
    float slope = ahead;
    float back = texture(scene_depth, (at - way) / eye.screen_size).x - d;
    if (abs(back) < abs(slope)) {
        side = 0.0 - 1.0;
        slope = back;
    }
    float beyond = texture(scene_depth, (at + way * (side * 2.0)) / eye.screen_size).x - d;
    if (abs(beyond - slope * 2.0) > abs(slope) * 0.5) {
        side = 0.0 - side;
        slope = ahead + back - slope;
        beyond = texture(scene_depth, (at + way * (side * 2.0)) / eye.screen_size).x - d;
        if (abs(beyond - slope * 2.0) > abs(slope) * 0.5) {
            slope = 0.0;
        }
    }
    vec4 next = ae3d_shaders_depth_camera_unproject((at + way * side) / eye.screen_size, d + slope);
    return (next.xyz / next.w - behind) * side;
}

float ae3d_shaders_lit_soft_fade() {
    if (material.soft <= 0.0 || eye.depth_on != 1) {
        return 1.0;
    }
    vec2 at = gl_FragCoord.xy;
    vec2 middle = at;
    float d = texture(scene_depth, at / eye.screen_size).x;
    vec2 half_block = (vec2(clamp(abs(dFdx(at.x)), 1.0, 4.0), clamp(abs(dFdy(at.y)), 1.0, 4.0)) - vec2(1.0)) * 0.5;
    if (half_block.x + half_block.y > 0.0) {
        for (int i = 0; i < 4; i += 1) {
            vec2 corner = middle + half_block * vec2(float((i & 1)) * 2.0 - 1.0, float((i >> 1)) * 2.0 - 1.0);
            float depth = texture(scene_depth, corner / eye.screen_size).x;
            if (i == 0 || ae3d_shaders_depth_camera_behind(depth, d, 0.0)) {
                d = depth;
                at = corner;
            }
        }
    }
    if (ae3d_shaders_depth_camera_sky(d)) {
        return 1.0;
    }
    vec4 world = ae3d_shaders_depth_camera_unproject(at / eye.screen_size, d);
    vec3 behind = world.xyz / world.w;
    float gap = distance(eye.position, behind) - distance(eye.position, FragPos);
    if (gap < 0.0) {
        for (int i = 0; i < 4; i += 1) {
            vec2 corner = middle + (half_block + vec2(1.0)) * vec2(float((i & 1)) * 2.0 - 1.0, float((i >> 1)) * 2.0 - 1.0);
            float depth = texture(scene_depth, corner / eye.screen_size).x;
            if (ae3d_shaders_depth_camera_behind(depth, d, 0.0)) {
                d = depth;
                at = corner;
            }
        }
        if (ae3d_shaders_depth_camera_sky(d)) {
            return 1.0;
        }
        world = ae3d_shaders_depth_camera_unproject(at / eye.screen_size, d);
        behind = world.xyz / world.w;
        gap = distance(eye.position, behind) - distance(eye.position, FragPos);
    }
    if (gap >= material.soft * 8.0 && gap > 100.0) {
        return 1.0;
    }
    vec3 across = cross(ae3d_shaders_lit_surface_step(at, vec2(1.0, 0.0), d, behind), ae3d_shaders_lit_surface_step(at, vec2(0.0, 1.0), d, behind));
    float size = dot(across, across);
    if (size <= 0.0) {
        return clamp(gap / material.soft, 0.0, 1.0);
    }
    vec3 to_foot = across * (dot(behind - FragPos, across) / size);
    float out_ = sqrt(dot(to_foot, to_foot));
    if (out_ * 3.0 >= min(gap, material.soft)) {
        return clamp(gap / material.soft, 0.0, 1.0);
    }
    vec4 right = ae3d_shaders_depth_camera_unproject((at + vec2(1.0, 0.0)) / eye.screen_size, d);
    vec4 up = ae3d_shaders_depth_camera_unproject((at + vec2(0.0, 1.0)) / eye.screen_size, d);
    vec3 pixel_x = right.xyz / right.w - behind;
    vec3 pixel_y = up.xyz / up.w - behind;
    vec3 facing = cross(pixel_x, pixel_y);
    vec3 foot = FragPos + to_foot - eye.position;
    float share = dot(foot, facing) / dot(behind - eye.position, facing);
    if (share > 0.0) {
        vec3 off = foot / share - (behind - eye.position);
        vec2 there = at + vec2(dot(off, pixel_x) / dot(pixel_x, pixel_x), dot(off, pixel_y) / dot(pixel_y, pixel_y));
        if (there.x > 0.0 && there.y > 0.0 && there.x < eye.screen_size.x && there.y < eye.screen_size.y) {
            there = floor(there) + vec2(0.5);
            d = texture(scene_depth, there / eye.screen_size).x;
            if (ae3d_shaders_depth_camera_sky(d)) {
                return clamp(gap / material.soft, 0.0, 1.0);
            }
            vec4 seen = ae3d_shaders_depth_camera_unproject(there / eye.screen_size, d);
            vec3 ray = seen.xyz / seen.w - eye.position;
            share = dot(behind - eye.position, across) / dot(ray, across);
            if (share < 1.0) {
                out_ = distance(foot + eye.position + ray * (1.0 - max(share, 0.0)), FragPos);
            }
        }
    }
    return clamp(min(gap, out_ * 3.0) / material.soft, 0.0, 1.0);
}

vec4 ae3d_shaders_lit_of_most(vec2 v, float cover) {
    return vec4(vec3(v.x, v.y, 0.0), cover > 0.5 ? 1.0 : 0.0);
}

float ae3d_shaders_lit_cascade_lit(int c, vec3 surface, vec3 to_light, float slope, vec3 frag_pos) {
    float texel_metres = cascades.texel_world[c];
    float radius = max(shading.shadow_softness, 1.0);
    vec3 off = surface * texel_metres * (1.0 + slope) + to_light * texel_metres * radius;
    vec4 light_space = (cascades.matrices[c] * vec4(frag_pos + off, 1.0));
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

float ae3d_shaders_lit_shadow_factor(vec3 normal, vec3 frag_pos) {
    vec3 surface = normalize(normal);
    vec3 to_light = normalize(-world.shadow_direction);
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
    float lit = ae3d_shaders_lit_cascade_lit(c, surface, to_light, slope, frag_pos);
    if (c + 1 < cascades.count) {
        float start = c == 0 ? 0.0 : cascades.splits[(c - 1)];
        float band = (cascades.splits[c] - start) * 0.1;
        float into = (cascades.splits[c] - depth) / max(band, 0.0001);
        if (into < 1.0) {
            lit = mix(ae3d_shaders_lit_cascade_lit(c + 1, surface, to_light, slope, frag_pos), lit, into);
        }
    }
    return mix(shading.shadow_intensity, 1.0, lit);
}

float ae3d_shaders_lit_lamp_distance(float depth, float near, float far) {
    return near * far / (far - depth * (far - near));
}

float ae3d_shaders_lit_lamp_shadow(int slot, vec3 surface, vec3 frag_pos) {
    int base = grid.lamp_base + slot * 26;
    vec4 head = cluster_lights[base];
    vec4 more = cluster_lights[(base + 1)];
    vec3 v = frag_pos - head.xyz;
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
    vec4 light_space = (face_matrix * vec4(frag_pos + surface * texel_world * (1.0 + slope), 1.0));
    vec3 projected = light_space.xyz / light_space.w;
    vec2 pxy = clamp(projected.xy * 0.5 + vec2(0.5), vec2(0.0), vec2(1.0));
    float mine = ae3d_shaders_lit_lamp_distance(projected.z, near, far);
    int tile = slot * 6 + face;
    float share = 1.0 / 8.0;
    vec2 origin = vec2(float((tile % 8)), float((tile / 8))) * share;
    vec2 texel = vec2(1.0) / vec2(textureSize(lamp_shadow_map, 0));
    float radius = max(shading.shadow_softness, 1.0);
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
    return mix(1.0, mix(shading.shadow_intensity, 1.0, lit / 9.0), strength);
}

bool ae3d_shaders_lit_quad_first() {
    vec2 at = floor(ae3d_shaders_lit_quad_cell());
    vec2 half_at = floor(at * 0.5) * 2.0;
    return at.x == half_at.x && at.y == half_at.y;
}

bool ae3d_shaders_lit_cut_through(int instance, int triangle, vec2 bary) {
    vec4 entry = cuts[instance];
    if (entry.x < 0.0) {
        return false;
    }
    int at = int(entry.x) + triangle * 2;
    vec4 a = cuts[at];
    vec4 b = cuts[(at + 1)];
    if (b.w <= 0.0) {
        return false;
    }
    float w0 = 1.0 - bary.x - bary.y;
    vec2 uv = vec2(a.x, a.y) * w0 + vec2(a.z, a.w) * bary.x + vec2(b.x, b.y) * bary.y;
    int size = int(b.w);
    int width = size >> 12;
    int height = size & 4095;
    int x = clamp(int(floor(fract(uv.x) * float(width))), 0, width - 1);
    int y = clamp(int(floor(fract(uv.y) * float(height))), 0, height - 1);
    int texel = y * width + x;
    int word = texel >> 4;
    vec4 v = cuts[(int(entry.y) + int(b.z) + (word >> 2))];
    int lane = int(v[(word & 3)]);
    return (lane >> (texel & 15) & 1) == 0;
}

bool ae3d_shaders_lit_ray_hit(vec3 origin, float near, vec3 direction, float far) {
    rayQueryEXT q;
    rayQueryInitializeEXT(q, scene, uint(int(gl_RayFlagsTerminateOnFirstHitEXT)), uint(1), origin, near, direction, far);
    while (rayQueryProceedEXT(q)) {
        if ((rayQueryGetIntersectionTypeEXT(q, false) == gl_RayQueryCandidateIntersectionTriangleEXT)) {
            if (!ae3d_shaders_lit_cut_through(rayQueryGetIntersectionInstanceCustomIndexEXT(q, false), rayQueryGetIntersectionPrimitiveIndexEXT(q, false), rayQueryGetIntersectionBarycentricsEXT(q, false))) {
                rayQueryConfirmIntersectionEXT(q);
            }
        }
    }
    return (rayQueryGetIntersectionTypeEXT(q, true) != gl_RayQueryCommittedIntersectionNoneEXT);
}

bool ae3d_shaders_lit_ray_blocked_to(vec3 origin, vec3 direction, float far) {
    return ae3d_shaders_lit_ray_hit(origin, 0.01, direction, far);
}

bool ae3d_shaders_lit_ray_blocked(vec3 origin, vec3 direction) {
    return ae3d_shaders_lit_ray_blocked_to(origin, direction, 500.0);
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

float ae3d_shaders_lit_ground_cloud_shadow(vec3 world_pos, vec2 drift) {
    if (world.cloud_shadow.x <= 0.0 || world.cloud_sun.y <= 0.05) {
        return 1.0;
    }
    vec3 sun = normalize(world.cloud_sun);
    vec2 at = world_pos.xz - sun.xz * (world_pos.y / sun.y);
    vec2 uv = (at - drift) / world.cloud_shadow.x;
    float n = ae3d_shaders_lit_cloud_noise2(uv, 4096.0, 61.0) * 0.6 + ae3d_shaders_lit_cloud_noise2(uv * 2.0, 8192.0, 62.0) * 0.3 + ae3d_shaders_lit_cloud_noise2(uv * 4.0, 16384.0, 63.0) * 0.1;
    float edge = 1.0 - world.cloud_shadow.y;
    float soft = max(world.cloud_shadow.z, 0.01) * 0.5;
    return 1.0 - world.cloud_shadow.w * smoothstep(edge - soft, edge + soft, n);
}

float ae3d_shaders_lit_cloud_coverage_from(vec2 weather, float cover) {
    float threshold = 1.0 - cover * (0.45 + 1.1 * weather.y);
    return smoothstep(threshold, threshold + 0.5, weather.x) * 0.9;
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

float ae3d_shaders_lit_cloud_coverage(vec2 at, float cover, vec2 drift) {
    return ae3d_shaders_lit_cloud_coverage_from(ae3d_shaders_lit_cloud_weather_at(ae3d_shaders_lit_cloud_weather_uv(at, drift)), cover);
}

float ae3d_shaders_lit_cloud_shadow(vec3 world_pos, vec2 drift) {
    if (world.cloud_cover <= 0.0 || world.cloud_sun.y <= 0.05) {
        return 1.0;
    }
    vec3 sun = normalize(world.cloud_sun);
    float up = (1400.0 + (2600.0 - 1400.0) * 0.35 - world_pos.y) / max(sun.y, 0.05);
    vec2 at = world_pos.xz + sun.xz * up;
    return 1.0 - 0.65 * ae3d_shaders_lit_cloud_coverage(at, world.cloud_cover, drift);
}

SmokePuff ae3d_shaders_lit_smoke_puff(vec4 ball, float cover) {
    vec3 view = normalize(FragPos - eye.position);
    vec3 beside = FragPos - ball.xyz;
    float square = ball.w * ball.w;
    float chord = sqrt(max(square - dot(beside, beside), 0.0));
    float thick = -log(1.0 - min(cover, 0.98));
    return SmokePuff(beside + view * (chord * (2.0 / (2.0 + thick) - 1.0)), view, square, thick / max(2.0 * chord, max(0.6 * ball.w, 0.000001)));
}

float ae3d_shaders_lit_smoke_rise(vec4 ball, float cover) {
    if (ball.w <= 0.0) {
        return 0.0;
    }
    vec3 beside = (FragPos - ball.xyz) / ball.w;
    vec3 out_ = beside - normalize(FragPos - eye.position) * sqrt(max(1.0 - dot(beside, beside), 0.0));
    return 0.5 * clamp(cover, 0.0, 1.0) * clamp(out_.y, -1.0, 1.0);
}

float ae3d_shaders_lit_smoke_cell(int level, vec3 cell) {
    vec3 kept = clamp(cell, vec3(0.0), vec3(62.999));
    vec3 low = floor(kept);
    vec3 part = kept - low;
    int at = level * 262144 + (int(low.z) * 64 + int(low.y)) * 64 + int(low.x);
    vec4 pair = mix(smoke_light[at], smoke_light[(at + 64)], part.y);
    return mix(mix(pair.x, pair.y, part.x), mix(pair.z, pair.w, part.x), part.z);
}

vec3 ae3d_shaders_lit_smoke_over(vec3 p, float radius, float edge) {
    vec3 place = vec3(dot(p, smoke.across.xyz), dot(p, smoke.up.xyz), dot(p, smoke.toward.xyz));
    vec3 depth = vec3(0.0);
    float left = 1.0;
    for (int level = 0; level < 3; level += 1) {
        float side = smoke.low[level].w;
        vec3 cell = (place - smoke.low[level].xyz) / side - vec3(0.5);
        float within = min(min(min(cell.x, cell.y), cell.z), 63.0 - max(max(cell.x, cell.y), cell.z));
        if (within <= 0.0) {
            continue;
        }
        float share = left * min(within / 6.0, 1.0);
        float whole = radius > 0.0 ? ae3d_shaders_lit_smoke_cell(level, vec3(cell.x, cell.y, 0.0)) : 0.0;
        float beyond = edge / side + max(1.5 - radius / side, 0.0);
        float front = radius > 0.0 ? ae3d_shaders_lit_smoke_cell(level, vec3(cell.x, cell.y, cell.z + beyond)) : 0.0;
        depth = depth + share * vec3(ae3d_shaders_lit_smoke_cell(level, cell), whole, front);
        left = left - share;
        if (left <= 0.0) {
            break;
        }
    }
    return depth;
}

vec2 ae3d_shaders_lit_smoke_edges(SmokePuff puff, vec3 toward) {
    float ahead = dot(puff.seen, toward);
    float half_ = sqrt(max(ahead * ahead - dot(puff.seen, puff.seen) + puff.square, 0.0));
    return vec2(half_ - ahead, half_ + ahead);
}

float ae3d_shaders_lit_phase_of(float g, float along) {
    float d = 1.0 + g * g - 2.0 * g * along;
    return (1.0 - g * g) / (d * sqrt(d));
}

float ae3d_shaders_lit_smoke_sent(float depth, float whole, float along) {
    float once = 0.7 * ae3d_shaders_lit_phase_of(0.5, along) + 0.3 * ae3d_shaders_lit_phase_of(-0.3, along);
    float again = 0.7 * ae3d_shaders_lit_phase_of(0.25, along) + 0.3 * ae3d_shaders_lit_phase_of(-0.15, along);
    float often = 1.9 * whole * max(whole + 1.2 - depth, 0.0) / ((whole + 1.2) * (whole + 2.4));
    return 0.5 * (once * exp(-depth) + again * often);
}

float ae3d_shaders_lit_smoke_lit(vec4 ball, SmokePuff puff, vec3 sun) {
    if (ball.w <= 0.0) {
        return exp(-ae3d_shaders_lit_smoke_over(FragPos, 0.0, 0.0).x);
    }
    vec2 edges = ae3d_shaders_lit_smoke_edges(puff, sun);
    vec2 own = edges * puff.dense;
    vec3 column = ae3d_shaders_lit_smoke_over(ball.xyz + puff.seen, ball.w, edges.x);
    float front = own.x + column.z;
    float whole = max(column.y, front + own.y);
    float depth = max(front, min(column.x, whole - own.y));
    return ae3d_shaders_lit_smoke_sent(depth, whole, dot(puff.view, sun));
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

vec3 ae3d_shaders_lit_scattered_light(WorldLight l, vec3 p) {
    float reaches = 1.0;
    if (l.kind != 1) {
        vec3 away = p - l.position;
        float dist = length(away);
        reaches = 1.0 / (l.constant + l.linear * dist + l.quadratic * dist * dist);
        if (l.kind == 2) {
            reaches = reaches * smoothstep(l.cos_outer, l.cos_inner, dot(away / max(dist, 0.0001), normalize(l.direction)));
        }
    }
    return l.colour * ae3d_shaders_lit_kelvin_to_rgb(l.temperature) * (l.intensity * reaches * (0.5 / 3.14159265359));
}

float ae3d_shaders_lit_smoke_by_lamp(SmokePuff puff, WorldLight l) {
    vec3 toward = normalize(l.kind == 1 ? l.direction : l.position - FragPos);
    vec2 edges = ae3d_shaders_lit_smoke_edges(puff, toward) * puff.dense;
    return ae3d_shaders_lit_smoke_sent(edges.x, edges.x + edges.y, dot(puff.view, toward));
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

vec3 ae3d_shaders_lit_sky_all_round() {
    return (textureLod(sky_irradiance, ae3d_shaders_lit_oct_uv(vec3(0.57735027, 0.57735027, 0.57735027), 16.0), 0.0).rgb + textureLod(sky_irradiance, ae3d_shaders_lit_oct_uv(vec3(0.57735027, -0.57735027, -0.57735027), 16.0), 0.0).rgb + textureLod(sky_irradiance, ae3d_shaders_lit_oct_uv(vec3(-0.57735027, 0.57735027, -0.57735027), 16.0), 0.0).rgb + textureLod(sky_irradiance, ae3d_shaders_lit_oct_uv(vec3(-0.57735027, -0.57735027, 0.57735027), 16.0), 0.0).rgb) * 0.25;
}

vec3 ae3d_shaders_lit_ddgi_grid(int c, vec3 p) {
    return p / probes.spacing[c] - probes.base[c].xyz - vec3(0.5);
}

float ae3d_shaders_lit_ddgi_inside(int c, vec3 p) {
    vec3 grid_pos = ae3d_shaders_lit_ddgi_grid(c, p);
    vec3 edge = min(grid_pos, probes.dims.xyz - vec3(1.0) - grid_pos);
    return min(edge.x, min(edge.y, edge.z));
}

int ae3d_shaders_lit_ddgi_wrap(int v, int d) {
    return v - d * int(floor(float(v) / float(d)));
}

vec2 ae3d_shaders_lit_ddgi_facing(vec3 n) {
    return ae3d_shaders_lit_oct_encode(n) * 0.5 + vec2(0.5);
}

bool ae3d_shaders_lit_ddgi_on(int c, int gx, int gy, int gz, int index) {
    vec4 stamp = ddgi_state[(index * 2 + 1)];
    vec4 b = probes.base[c];
    return abs(ddgi_state[(index * 2)].w - 1.0) < 0.5 && abs(stamp.w - 1.0) < 0.5 && stamp.x == b.x + float(gx) && stamp.y == b.y + float(gy) && stamp.z == b.z + float(gz);
}

vec3 ae3d_shaders_lit_ddgi_home(int c, int gx, int gy, int gz) {
    vec4 b = probes.base[c];
    return (b.xyz + vec3(float(gx), float(gy), float(gz)) + vec3(0.5)) * probes.spacing[c];
}

vec3 ae3d_shaders_lit_ddgi_probe_position(int c, int gx, int gy, int gz, int index) {
    return ae3d_shaders_lit_ddgi_home(c, gx, gy, gz) + ddgi_state[(index * 2)].xyz;
}

vec2 ae3d_shaders_lit_ddgi_uv(vec2 place, vec2 facing, float side, vec2 atlas) {
    return (place * (side + 2.0) + vec2(1.0) + facing * side) / atlas;
}

Probed ae3d_shaders_lit_ddgi_cascade(int c, vec3 p, vec3 n, vec3 v, vec3 r, int onto, int mirrors) {
    float cell = probes.spacing[c];
    float bias_view = 0.8 * clamp(dot(n, v), 0.0, 1.0);
    vec3 biased = p + (n * (1.0 - bias_view) + v * bias_view) * (0.3 * cell);
    vec3 grid_pos = ae3d_shaders_lit_ddgi_grid(c, biased);
    int g0x = int(floor(grid_pos.x));
    int g0y = int(floor(grid_pos.y));
    int g0z = int(floor(grid_pos.z));
    vec3 alpha = clamp(grid_pos - vec3(float(g0x), float(g0y), float(g0z)), vec3(0.0), vec3(1.0));
    vec3 sum = vec3(0.0);
    vec3 sum_r = vec3(0.0);
    float sum_up = 0.0;
    float total = 0.0;
    int dx = int(probes.dims.x);
    int dy = int(probes.dims.y);
    int dz = int(probes.dims.z);
    vec4 b = probes.base[c];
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
    vec2 light_atlas = vec2(probes.atlas.x, probes.atlas.y);
    vec2 distance_atlas = vec2(probes.atlas.z, probes.atlas.w);
    vec2 at_n = onto == 2 ? ae3d_shaders_lit_ddgi_facing(vec3(0.57735027, 0.57735027, 0.57735027)) : ae3d_shaders_lit_ddgi_facing(n);
    vec2 at_b = ae3d_shaders_lit_ddgi_facing(vec3(0.57735027, -0.57735027, -0.57735027));
    vec2 at_c = ae3d_shaders_lit_ddgi_facing(vec3(-0.57735027, 0.57735027, -0.57735027));
    vec2 at_d = ae3d_shaders_lit_ddgi_facing(vec3(-0.57735027, -0.57735027, 0.57735027));
    vec2 at_r = ae3d_shaders_lit_ddgi_facing(r);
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
        vec2 place = vec2(float((sx + sy * dx)), float((sz + c * dz)));
        if (!ae3d_shaders_lit_ddgi_on(c, gx, gy, gz, index)) {
            continue;
        }
        vec3 probe = ae3d_shaders_lit_ddgi_probe_position(c, gx, gy, gz, index);
        vec3 tri = vec3(mix(1.0 - alpha.x, alpha.x, float(ox)), mix(1.0 - alpha.y, alpha.y, float(oy)), mix(1.0 - alpha.z, alpha.z, float(oz)));
        vec3 to_probe = probe - p;
        vec3 dir_to_probe = normalize(to_probe);
        float facing = onto == 2 ? 0.5 : (dot(dir_to_probe, n) + 1.0) * 0.5;
        float weight = facing * facing + 0.2;
        vec3 from_probe = biased - probe;
        float far = length(from_probe);
        vec2 moments = textureLod(ddgi_distance, ae3d_shaders_lit_ddgi_uv(place, ae3d_shaders_lit_ddgi_facing(from_probe / max(far, 0.0001)), 14.0, distance_atlas), 0.0).xy;
        float variance = max(moments.y - moments.x * moments.x, 0.0);
        float visible = 1.0;
        if (far > moments.x) {
            float gap = far - moments.x;
            visible = variance / max(variance + gap * gap, 0.00000001);
            visible = max(visible * visible * visible, 0.0);
        }
        weight = max(weight * max(visible, 0.05), 0.000001);
        if (weight < 0.2) {
            weight = weight * (weight * weight / 0.04);
        }
        weight = weight * tri.x * tri.y * tri.z;
        float above = 0.0;
        if (onto != 0) {
            vec4 light = textureLod(ddgi_irradiance, ae3d_shaders_lit_ddgi_uv(place, at_n, 6.0, light_atlas), 0.0);
            if (onto == 2) {
                light = (light + textureLod(ddgi_irradiance, ae3d_shaders_lit_ddgi_uv(place, at_b, 6.0, light_atlas), 0.0) + textureLod(ddgi_irradiance, ae3d_shaders_lit_ddgi_uv(place, at_c, 6.0, light_atlas), 0.0) + textureLod(ddgi_irradiance, ae3d_shaders_lit_ddgi_uv(place, at_d, 6.0, light_atlas), 0.0)) * 0.25;
            }
            sum = sum + light.rgb * weight;
            above = light.w;
        }
        if (mirrors != 0) {
            vec4 seen = textureLod(ddgi_irradiance, ae3d_shaders_lit_ddgi_uv(place, at_r, 6.0, light_atlas), 0.0);
            sum_r = sum_r + seen.rgb * weight;
            above = seen.w;
        }
        sum_up = sum_up + above * weight;
        total = total + weight;
    }
    if (total <= 0.0) {
        return Probed(vec3(0.0), vec3(0.0), 0.0, total);
    }
    return Probed(sum / total * 3.14159265, sum_r / total * 3.14159265, sum_up / total * 3.14159265, total);
}

Probed ae3d_shaders_lit_ddgi_irradiance(vec3 p, vec3 n, vec3 v, vec3 r, int onto, int mirrors, vec3 beyond, vec3 beyond_r, float beyond_up) {
    vec3 result = vec3(0.0);
    vec3 result_r = vec3(0.0);
    float result_up = 0.0;
    float left = 1.0;
    for (int c = 0; c < 2; c += 1) {
        float inside = ae3d_shaders_lit_ddgi_inside(c, p);
        if (inside <= 0.0) {
            continue;
        }
        Probed found = ae3d_shaders_lit_ddgi_cascade(c, p, n, v, r, onto, mirrors);
        if (found.total <= 0.0) {
            continue;
        }
        float share = clamp(inside, 0.0, 1.0) * left;
        result = result + found.irradiance * share;
        result_r = result_r + found.reflected * share;
        result_up = result_up + found.overhead * share;
        left = left - share;
        if (left <= 0.0) {
            return Probed(result, result_r, result_up, 1.0);
        }
    }
    return Probed(result + beyond * left, result_r + beyond_r * left, result_up + beyond_up * left, 1.0);
}

vec3 ae3d_shaders_lit_probed_in_air(bool above, vec3 p, vec3 v, vec3 beyond) {
    int onto = above ? 1 : 2;
    return ae3d_shaders_lit_ddgi_irradiance(p, vec3(0.0, 1.0, 0.0), v, vec3(0.0, 1.0, 0.0), onto, 0, beyond, beyond, 0.0).irradiance;
}

vec3 ae3d_shaders_lit_smoke_sky(vec3 all_round, float rise) {
    if (rise == 0.0) {
        return all_round;
    }
    float way = rise > 0.0 ? 1.0 : -1.0;
    vec3 there = textureLod(sky_irradiance, ae3d_shaders_lit_oct_uv(vec3(0.0, way, 0.0), 16.0), 0.0).rgb;
    return all_round * mix(vec3(1.0), there / max(ae3d_shaders_lit_sky_all_round(), vec3(0.00001)), abs(rise));
}

float ae3d_shaders_lit_fog_height_share(vec3 from, vec3 to) {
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

vec3 ae3d_shaders_lit_sky_reflection(vec3 r, float rough) {
    float level = clamp(rough, 0.0, 1.0) * (6.0 - 1.0);
    return textureLod(sky_light, ae3d_shaders_lit_oct_uv(r, 256.0), level).rgb;
}

vec3 ae3d_shaders_lit_fog_light(vec3 toward) {
    if (weather.fog_height.w <= 0.0) {
        return weather.fog_radiance;
    }
    vec3 ahead = normalize(toward);
    float height = max(ahead.y, 0.02);
    float wide = 0.2 * min((height - 0.02) / 0.14, 1.0);
    return mix(weather.fog_radiance, ae3d_shaders_lit_sky_reflection(normalize(vec3(ahead.x, height, ahead.z)), wide), weather.fog_height.w);
}

vec3 ae3d_shaders_lit_wet_through(vec3 a) {
    return vec3(0.5145 * a.x / (1.0 - 0.475 * a.x), 0.5145 * a.y / (1.0 - 0.475 * a.y), 0.5145 * a.z / (1.0 - 0.475 * a.z));
}

vec3 ae3d_shaders_lit_rained_on(vec3 a, float soak, float film) {
    return a * (1.0 - soak - 0.35 * film) + ae3d_shaders_lit_wet_through(a) * soak;
}

vec4 ae3d_shaders_lit_blade_reached(WorldLight l) {
    vec3 to_light = vec3(0.0);
    float attenuation = 1.0;
    if (l.kind == 1) {
        to_light = normalize(l.direction);
    } else {
        vec3 gap = l.position - FragPos;
        float dist = length(gap);
        to_light = gap / max(dist, 0.0001);
        attenuation = 1.0 / (l.constant + l.linear * dist + l.quadratic * dist * dist);
        if (l.kind == 2) {
            attenuation = attenuation * smoothstep(l.cos_outer, l.cos_inner, dot(-to_light, normalize(l.direction)));
        }
    }
    return vec4(to_light, attenuation);
}

vec3 ae3d_shaders_lit_blade_light(WorldLight l, vec3 n, vec3 view_dir) {
    vec4 reached = ae3d_shaders_lit_blade_reached(l);
    vec3 to_light = reached.xyz;
    float facing = dot(n, to_light);
    float wrap = clamp((facing + 0.4) / 1.4, 0.0, 1.0);
    float far_wrap = clamp((0.4 - facing) / 1.4, 0.0, 1.0);
    float through = pow(clamp(dot(view_dir, -to_light), 0.0, 1.0), 4.0) * 0.35 + far_wrap * material.diffuse_transmission.w;
    return l.colour * ae3d_shaders_lit_kelvin_to_rgb(l.temperature) * (l.intensity * reached.w * (wrap + through));
}

float ae3d_shaders_lit_distribution_ggx(vec3 n, vec3 h, float rough) {
    float a = rough * rough;
    float a2 = a * a;
    float ndoth = max(dot(n, h), 0.0);
    float denom0 = ndoth * ndoth * (a2 - 1.0) + 1.0;
    return a2 / (3.14159265359 * denom0 * denom0);
}

float ae3d_shaders_lit_visibility_smith(float ndotv, float ndotl, float rough) {
    float a = rough * rough;
    float a2 = a * a;
    float seen = ndotl * sqrt(ndotv * ndotv * (1.0 - a2) + a2);
    float reached = ndotv * sqrt(ndotl * ndotl * (1.0 - a2) + a2);
    return 0.5 / max(seen + reached, 0.0000001);
}

vec3 ae3d_shaders_lit_fresnel_schlick(float cos_theta, vec3 f0, float f90) {
    float inv = clamp(1.0 - cos_theta, 0.0, 1.0);
    float inv2 = inv * inv;
    float inv5 = inv2 * inv2 * inv;
    return f0 + (vec3(f90) - f0) * inv5;
}

vec3 ae3d_shaders_lit_blade_glint(WorldLight l, vec3 n, vec3 view_dir) {
    vec4 reached = ae3d_shaders_lit_blade_reached(l);
    vec3 to_light = reached.xyz;
    vec3 half_ = normalize(to_light + view_dir + vec3(0.0, 0.00001, 0.0));
    float ndotl = max(dot(n, to_light), 0.0);
    float lobe = ae3d_shaders_lit_distribution_ggx(n, half_, material.wet_roughness) * ae3d_shaders_lit_visibility_smith(max(dot(n, view_dir), 0.001), ndotl, material.wet_roughness) * ae3d_shaders_lit_fresnel_schlick(max(dot(view_dir, half_), 0.0), vec3(0.02), 1.0).x;
    return l.colour * ae3d_shaders_lit_kelvin_to_rgb(l.temperature) * (l.intensity * reached.w * lobe * ndotl);
}

float ae3d_shaders_lit_height_at(int layered, vec4 w, vec2 uv, vec2 dx, vec2 dy) {
    if (layered == 0) {
        return textureGrad(surface_map, uv, dx, dy).w;
    }
    float h = 0.0;
    if (w.x > 0.002) {
        h = h + w.x * textureGrad(layer_maps, vec3((uv * material.layer_scale.x), 0.0), (dx * material.layer_scale.x), (dy * material.layer_scale.x)).w;
    }
    if (w.y > 0.002) {
        h = h + w.y * textureGrad(layer_maps, vec3((uv * material.layer_scale.y), 1.0), (dx * material.layer_scale.y), (dy * material.layer_scale.y)).w;
    }
    if (w.z > 0.002) {
        h = h + w.z * textureGrad(layer_maps, vec3((uv * material.layer_scale.z), 2.0), (dx * material.layer_scale.z), (dy * material.layer_scale.z)).w;
    }
    if (w.w > 0.002) {
        h = h + w.w * textureGrad(layer_maps, vec3((uv * material.layer_scale.w), 3.0), (dx * material.layer_scale.w), (dy * material.layer_scale.w)).w;
    }
    return h;
}

Parallax ae3d_shaders_lit_parallax_uv(int layered, vec4 w, vec2 dx, vec2 dy, vec3 normal, vec3 dpx, vec3 dpy) {
    vec3 gap = FragPos - eye.position;
    float far = length(gap);
    float fade = 1.0 - smoothstep(material.parallax.z, material.parallax.w, far);
    Parallax out_ = Parallax(fragTexCoord, material.parallax.y, vec2(0.0));
    if (fade <= 0.0 || (ae_held1 ? 0.0 : material.parallax.x) <= 0.0) {
        return out_;
    }
    vec3 ray = gap / max(far, 0.0001);
    float descent = 0.0 - dot(ray, normal);
    if (descent <= 0.02) {
        return out_;
    }
    vec3 perp_y = cross(dpy, normal);
    vec3 perp_x = cross(normal, dpx);
    float det = dot(dpx, perp_y);
    if (abs(det) < 0.0000000001) {
        return out_;
    }
    vec3 grad_u = (perp_y * dx.x + perp_x * dy.x) / det;
    vec3 grad_v = (perp_y * dx.y + perp_x * dy.y) / det;
    vec2 slope = vec2(dot(grad_u, ray), dot(grad_v, ray)) / descent;
    vec2 span = slope * (ae_held1 ? 0.0 : material.parallax.x);
    vec2 top = fragTexCoord - span * (1.0 - material.parallax.y);
    float count = mix(material.parallax_steps.y, material.parallax_steps.x, clamp(descent, 0.0, 1.0));
    int n = int((count + 0.5));
    float step_depth = 1.0 / max(float(n), 1.0);
    float depth = 0.0;
    float was_depth = 0.0;
    float was_gap = 0.0 - 1.0;
    vec2 hit_uv = top + span;
    float hit_height = 0.0;
    for (int k = 0; k < 64; k += 1) {
        if (k > n) {
            break;
        }
        vec2 here = top + span * depth;
        float h = ae3d_shaders_lit_height_at(layered, w, here, dx, dy);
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
    return Parallax(fragTexCoord + (hit_uv - fragTexCoord) * fade, mix(material.parallax.y, hit_height, fade), slope);
}

Tri ae3d_shaders_lit_tri_setup(vec3 n, vec3 position, float metres) {
    vec3 w = pow(abs(n), vec3(4.0));
    vec3 q = position / metres;
    return Tri(w / max(w.x + w.y + w.z, 1e-6), q.zy, q.xz, q.xy);
}

mat2 ae3d_shaders_lit_hex_rotation(int cx, int cy, float strength) {
    float angle0 = abs(float((cx * cy))) + abs(float((cx + cy))) + 3.14159265;
    float angle1 = mod(angle0, 6.28318531);
    float angle2 = angle1;
    if (angle1 > 3.14159265) {
        angle2 = angle1 - 6.28318531;
    }
    float angle = angle2 * strength;
    float c = cos(angle);
    float s = sin(angle);
    return mat2(c, -s, s, c);
}

vec3 ae3d_shaders_lit_cell_random(vec3 cell) {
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
    return vec3(float((a >> 8u)), float((b >> 8u)), float((c >> 8u))) * (1.0 / 16777216.0);
}

vec2 ae3d_shaders_lit_hex_offset(int cx, int cy) {
    vec3 h = ae3d_shaders_lit_cell_random(vec3(float(cx), float(cy), 0.0));
    return vec2(h.x, h.y);
}

Hex ae3d_shaders_lit_hex_setup_at(vec2 uv, vec2 dx, vec2 dy, float rotation) {
    vec2 skewed = (mat2(1.0, -0.57735027, 0.0, 1.15470054) * (uv * 3.46410162));
    int bx = int(floor(skewed.x));
    int by = int(floor(skewed.y));
    vec2 t = fract(skewed);
    float tz = 1.0 - t.x - t.y;
    float s = step(0.0, -tz);
    float s2 = 2.0 * s - 1.0;
    vec3 weights = vec3(-tz * s2, s - t.y * s2, s - t.x * s2);
    int si = int(s);
    int c0x = bx + si;
    int c0y = by + si;
    int c1x = bx + si;
    int c1y = by + (1 - si);
    int c2x = bx + (1 - si);
    int c2y = by + si;
    mat2 turn0 = ae3d_shaders_lit_hex_rotation(c0x, c0y, rotation);
    vec2 middle0 = (mat2(1.0, 0.0, 0.5, 0.86602540) * vec2(float(c0x), float(c0y))) / 3.46410162;
    vec2 uv0 = (turn0 * (uv - middle0)) + middle0 + ae3d_shaders_lit_hex_offset(c0x, c0y);
    mat2 turn1 = ae3d_shaders_lit_hex_rotation(c1x, c1y, rotation);
    vec2 middle1 = (mat2(1.0, 0.0, 0.5, 0.86602540) * vec2(float(c1x), float(c1y))) / 3.46410162;
    vec2 uv1 = (turn1 * (uv - middle1)) + middle1 + ae3d_shaders_lit_hex_offset(c1x, c1y);
    mat2 turn2 = ae3d_shaders_lit_hex_rotation(c2x, c2y, rotation);
    vec2 middle2 = (mat2(1.0, 0.0, 0.5, 0.86602540) * vec2(float(c2x), float(c2y))) / 3.46410162;
    vec2 uv2 = (turn2 * (uv - middle2)) + middle2 + ae3d_shaders_lit_hex_offset(c2x, c2y);
    return Hex(uv0, uv1, uv2, turn0, turn1, turn2, dx, dy, weights);
}

vec4 ae3d_shaders_lit_layer_colour(float layer, int mode, vec2 uv, vec2 dx, vec2 dy, Tri tri, TriGrad tg, float s) {
    if (mode == 2) {
        return textureGrad(layer_maps, vec3((tri.x * s), layer), (tg.xdx * s), (tg.xdy * s)) * tri.weights.x + textureGrad(layer_maps, vec3((tri.y * s), layer), (tg.ydx * s), (tg.ydy * s)) * tri.weights.y + textureGrad(layer_maps, vec3((tri.z * s), layer), (tg.zdx * s), (tg.zdy * s)) * tri.weights.z;
    }
    if (mode == 1) {
        Hex hx = ae3d_shaders_lit_hex_setup_at(uv * s, dx * s, dy * s, material.tile_rotation);
        vec4 c0 = textureGrad(layer_maps, vec3(hx.uv0, layer), (hx.turn0 * hx.dx), (hx.turn0 * hx.dy));
        vec4 c1 = textureGrad(layer_maps, vec3(hx.uv1, layer), (hx.turn1 * hx.dx), (hx.turn1 * hx.dy));
        vec4 c2 = textureGrad(layer_maps, vec3(hx.uv2, layer), (hx.turn2 * hx.dx), (hx.turn2 * hx.dy));
        vec3 luma = vec3(0.299, 0.587, 0.114);
        vec3 bright = mix(vec3(1.0), vec3(dot(c0.rgb, luma), dot(c1.rgb, luma), dot(c2.rgb, luma)), 0.6);
        vec3 w0 = bright * pow(hx.weights, vec3(7.0));
        vec3 w = w0 / max(w0.x + w0.y + w0.z, 1e-6);
        return c0 * w.x + c1 * w.y + c2 * w.z;
    }
    return textureGrad(layer_maps, vec3((uv * s), layer), (dx * s), (dy * s));
}

vec4 ae3d_shaders_lit_layer_share(vec4 splat, vec4 heights) {
    float total = splat.x + splat.y + splat.z + splat.w;
    vec4 w = total > 0.0001 ? splat / total : vec4(vec3(1.0, 0.0, 0.0), 0.0);
    if (material.layer_blend <= 0.0) {
        return w;
    }
    vec4 reach = heights + w;
    float top = max(max(reach.x, reach.y), max(reach.z, reach.w)) - material.layer_blend;
    vec4 kept = vec4(vec3(w.x * max(reach.x - top, 0.0), w.y * max(reach.y - top, 0.0), w.z * max(reach.z - top, 0.0)), w.w * max(reach.w - top, 0.0));
    float sum = kept.x + kept.y + kept.z + kept.w;
    return sum > 0.00001 ? kept / sum : w;
}

float ae3d_shaders_lit_pixel_side(vec2 dx, vec2 dy) {
    float long2 = max(dot(dx, dx), dot(dy, dy));
    return sqrt(max(abs(dx.x * dy.y - dx.y * dy.x), long2 / 16.0));
}

vec4 ae3d_shaders_lit_layer_normal(float layer, int mode, vec3 n, float strength, vec2 uv, vec2 dx, vec2 dy, Tri tri, TriGrad tg, float s) {
    if (mode == 2) {
        vec3 tx0 = textureGrad(layer_maps, vec3((tri.x * s), layer), (tg.xdx * s), (tg.xdy * s)).xyz * 2.0 - vec3(1.0);
        vec3 ty0 = textureGrad(layer_maps, vec3((tri.y * s), layer), (tg.ydx * s), (tg.ydy * s)).xyz * 2.0 - vec3(1.0);
        vec3 tz0 = textureGrad(layer_maps, vec3((tri.z * s), layer), (tg.zdx * s), (tg.zdy * s)).xyz * 2.0 - vec3(1.0);
        vec3 tx = vec3(tx0.xy * strength + n.zy, abs(tx0.z) * n.x);
        vec3 ty = vec3(ty0.xy * strength + n.xz, abs(ty0.z) * n.y);
        vec3 tz = vec3(tz0.xy * strength + n.xy, abs(tz0.z) * n.z);
        vec2 at = tri.y;
        float wide = ae3d_shaders_lit_pixel_side(tg.ydx, tg.ydy) * s;
        if (tri.weights.x > max(tri.weights.y, tri.weights.z)) {
            at = tri.x;
            wide = ae3d_shaders_lit_pixel_side(tg.xdx, tg.xdy) * s;
        } else if (tri.weights.z > tri.weights.y) {
            at = tri.z;
            wide = ae3d_shaders_lit_pixel_side(tg.zdx, tg.zdy) * s;
        }
        float hidden = 1.0 - textureGrad(layer_maps, vec3((at * s), layer), vec2(wide, 0.0), vec2(0.0, wide)).w;
        return vec4(normalize(tx.zyx * tri.weights.x + ty.xzy * tri.weights.y + tz * tri.weights.z), hidden);
    }
    float wide = ae3d_shaders_lit_pixel_side(dx, dy) * s;
    float hidden = 1.0 - textureGrad(layer_maps, vec3((uv * s), layer), vec2(wide, 0.0), vec2(0.0, wide)).w;
    if (mode == 1) {
        Hex hx = ae3d_shaders_lit_hex_setup_at(uv * s, dx * s, dy * s, material.tile_rotation);
        vec3 hw0 = pow(hx.weights, vec3(7.0));
        vec3 hw = hw0 / max(hw0.x + hw0.y + hw0.z, 1e-6);
        vec3 s0 = textureGrad(layer_maps, vec3(hx.uv0, layer), (hx.turn0 * hx.dx), (hx.turn0 * hx.dy)).xyz * 2.0 - vec3(1.0);
        vec3 s1 = textureGrad(layer_maps, vec3(hx.uv1, layer), (hx.turn1 * hx.dx), (hx.turn1 * hx.dy)).xyz * 2.0 - vec3(1.0);
        vec3 s2 = textureGrad(layer_maps, vec3(hx.uv2, layer), (hx.turn2 * hx.dx), (hx.turn2 * hx.dy)).xyz * 2.0 - vec3(1.0);
        vec3 h = vec3((transpose(hx.turn0) * s0.xy), s0.z) * hw.x + vec3((transpose(hx.turn1) * s1.xy), s1.z) * hw.y + vec3((transpose(hx.turn2) * s2.xy), s2.z) * hw.z;
        return vec4(vec3(h.xy * strength, h.z), hidden);
    }
    vec3 t = textureGrad(layer_maps, vec3((uv * s), layer), (dx * s), (dy * s)).xyz * 2.0 - vec3(1.0);
    return vec4(vec3(t.xy * strength, t.z), hidden);
}

float ae3d_shaders_lit_bumps_hidden(float root, float strength) {
    float s = root * strength;
    return min(s * s, 1.0);
}

Ground ae3d_shaders_lit_ground_at(vec4 splat, int mode, vec3 n, float strength, vec2 uv, vec2 dx, vec2 dy, Tri tri, TriGrad tg, vec4 rough) {
    vec4 s = mode == 2 ? vec4(vec3(1.0 / material.layer_scale.x, 1.0 / material.layer_scale.y, 1.0 / material.layer_scale.z), 1.0 / material.layer_scale.w) : material.layer_scale;
    float total = splat.x + splat.y + splat.z + splat.w;
    vec4 w0 = total > 0.0001 ? splat / total : vec4(vec3(1.0, 0.0, 0.0), 0.0);
    vec4 a0 = vec4(0.0);
    vec4 a1 = vec4(0.0);
    vec4 a2 = vec4(0.0);
    vec4 a3 = vec4(0.0);
    if (w0.x > 0.002) {
        a0 = ae3d_shaders_lit_layer_colour(0.0, mode, uv, dx, dy, tri, tg, s.x);
    }
    if (w0.y > 0.002) {
        a1 = ae3d_shaders_lit_layer_colour(1.0, mode, uv, dx, dy, tri, tg, s.y);
    }
    if (w0.z > 0.002) {
        a2 = ae3d_shaders_lit_layer_colour(2.0, mode, uv, dx, dy, tri, tg, s.z);
    }
    if (w0.w > 0.002) {
        a3 = ae3d_shaders_lit_layer_colour(3.0, mode, uv, dx, dy, tri, tg, s.w);
    }
    vec4 w = ae3d_shaders_lit_layer_share(w0, vec4(vec3(a0.w, a1.w, a2.w), a3.w));
    vec4 nt = vec4(0.0);
    if (w.x > 0.002) {
        nt = nt + ae3d_shaders_lit_layer_normal(4.0, mode, n, strength, uv, dx, dy, tri, tg, s.x) * w.x;
    }
    if (w.y > 0.002) {
        nt = nt + ae3d_shaders_lit_layer_normal(5.0, mode, n, strength, uv, dx, dy, tri, tg, s.y) * w.y;
    }
    if (w.z > 0.002) {
        nt = nt + ae3d_shaders_lit_layer_normal(6.0, mode, n, strength, uv, dx, dy, tri, tg, s.z) * w.z;
    }
    if (w.w > 0.002) {
        nt = nt + ae3d_shaders_lit_layer_normal(7.0, mode, n, strength, uv, dx, dy, tri, tg, s.w) * w.w;
    }
    vec4 colour = a0 * w.x + a1 * w.y + a2 * w.z + a3 * w.w;
    return Ground(vec4(colour.rgb, 1.0), nt.xyz, rough.x * w.x + rough.y * w.y + rough.z * w.z + rough.w * w.w, ae3d_shaders_lit_bumps_hidden(nt.w, strength), colour.w, w);
}

Ground ae3d_shaders_lit_ground(int mode, vec3 n, float strength, vec2 uv) {
    vec2 dx = dFdx(fragTexCoord);
    vec2 dy = dFdy(fragTexCoord);
    Tri tri = ae3d_shaders_lit_tri_setup(n, FragPos, 1.0);
    TriGrad tg = TriGrad(dFdx(tri.x), dFdy(tri.x), dFdx(tri.y), dFdy(tri.y), dFdx(tri.z), dFdy(tri.z));
    return ae3d_shaders_lit_ground_at(Splat, mode, n, strength, uv, dx, dy, tri, tg, material.layer_roughness);
}

vec4 ae3d_shaders_lit_tri_texture(sampler2D tex, Tri tri) {
    return texture(tex, tri.x) * tri.weights.x + texture(tex, tri.y) * tri.weights.y + texture(tex, tri.z) * tri.weights.z;
}

Hex ae3d_shaders_lit_hex_setup(vec2 uv, float rotation) {
    return ae3d_shaders_lit_hex_setup_at(uv, dFdx(uv), dFdy(uv), rotation);
}

HexColour ae3d_shaders_lit_hex_texture(sampler2D tex, Hex hx) {
    vec4 c0 = textureGrad(tex, hx.uv0, (hx.turn0 * hx.dx), (hx.turn0 * hx.dy));
    vec4 c1 = textureGrad(tex, hx.uv1, (hx.turn1 * hx.dx), (hx.turn1 * hx.dy));
    vec4 c2 = textureGrad(tex, hx.uv2, (hx.turn2 * hx.dx), (hx.turn2 * hx.dy));
    vec3 luma = vec3(0.299, 0.587, 0.114);
    vec3 bright = mix(vec3(1.0), vec3(dot(c0.rgb, luma), dot(c1.rgb, luma), dot(c2.rgb, luma)), 0.6);
    vec3 w0 = bright * pow(hx.weights, vec3(7.0));
    vec3 w = w0 / max(w0.x + w0.y + w0.z, 1e-6);
    return HexColour(c0 * w.x + c1 * w.y + c2 * w.z, w);
}

bool ae3d_shaders_lit_cut_away(float alpha, int blend, vec2 uv, vec2 texels, vec2 pixel) {
    vec2 across = dFdx(uv * texels);
    vec2 down = dFdy(uv * texels);
    float small = clamp(0.5 * log2(max(max(dot(across, across), dot(down, down)), 1.0)), 0.0, 1.0);
    vec3 out_of = cross(dFdx(BindPos), dFdy(BindPos));
    if (small <= 0.0 || blend != 0 || alpha >= 1.0 || alpha <= 0.0) {
        return alpha < (ae_held0 ? 0.0 : material.cutout);
    }
    vec3 way = out_of * inversesqrt(max(dot(out_of, out_of), 1e-30));
    float step_on = dot(way, BindPos * 16.0 + vec3(0.8191725, 0.6710436, 0.5497005));
    float grain = fract(52.9829189 * fract(0.06711056 * pixel.x + 0.00583715 * pixel.y));
    float level = fract(grain + cut.fade_turn + step_on);
    return alpha < mix((ae_held0 ? 0.0 : material.cutout), level, small);
}

vec3 ae3d_shaders_lit_black_body(float kelvin) {
    float t = max(kelvin, 500.0) / 100.0;
    float g = t <= 6.6 ? 0.0 : clamp((99.4708025861 * log(t) - 161.1195681661) / 255.0, 0.0, 1.0);
    float b = t <= 19.0 ? 0.0 : clamp((138.5177312231 * log(t - 10.0) - 305.0447927307) / 255.0, 0.0, 1.0);
    return pow(vec3(1.0, g, b), vec3(2.2));
}

Frame ae3d_shaders_lit_cotangent_frame(vec3 normal, vec3 position, vec2 uv) {
    vec3 dpx = dFdx(position);
    vec3 dpy = dFdy(position);
    vec2 duvx = dFdx(uv);
    vec2 duvy = dFdy(uv);
    vec3 perp_y = cross(dpy, normal);
    vec3 perp_x = cross(normal, dpx);
    vec3 tangent = perp_y * duvx.x + perp_x * duvy.x;
    vec3 bitangent = perp_y * duvx.y + perp_x * duvy.y;
    float handed = dot(dpx, perp_y) < 0.0 ? -1.0 : 1.0;
    float scale = handed * inversesqrt(max(max(dot(tangent, tangent), dot(bitangent, bitangent)), 0.00000000000000000001));
    return Frame(tangent * scale, bitangent * scale, normal);
}

MappedNormal ae3d_shaders_lit_tri_normal(vec3 n, float strength, Tri tri) {
    vec3 tx0 = texture(normal_map, tri.x).xyz * 2.0 - vec3(1.0);
    vec3 ty0 = texture(normal_map, tri.y).xyz * 2.0 - vec3(1.0);
    vec3 tz0 = texture(normal_map, tri.z).xyz * 2.0 - vec3(1.0);
    float wx = ae3d_shaders_lit_pixel_side(dFdx(tri.x), dFdy(tri.x));
    float wy = ae3d_shaders_lit_pixel_side(dFdx(tri.y), dFdy(tri.y));
    float wz = ae3d_shaders_lit_pixel_side(dFdx(tri.z), dFdy(tri.z));
    vec2 at = tri.y;
    float wide = wy;
    if (tri.weights.x > max(tri.weights.y, tri.weights.z)) {
        at = tri.x;
        wide = wx;
    } else if (tri.weights.z > tri.weights.y) {
        at = tri.z;
        wide = wz;
    }
    float variance = ae3d_shaders_lit_bumps_hidden(1.0 - textureGrad(normal_map, at, vec2(wide, 0.0), vec2(0.0, wide)).w, strength);
    vec2 txy = tx0.xy * strength;
    vec2 tyy = ty0.xy * strength;
    vec2 tzy = tz0.xy * strength;
    vec3 tx = vec3(txy + n.zy, abs(tx0.z) * n.x);
    vec3 ty = vec3(tyy + n.xz, abs(ty0.z) * n.y);
    vec3 tz = vec3(tzy + n.xy, abs(tz0.z) * n.z);
    return MappedNormal(normalize(tx.zyx * tri.weights.x + ty.xzy * tri.weights.y + tz * tri.weights.z), variance);
}

vec3 ae3d_shaders_lit_hex_normal(Hex hx, vec3 weights) {
    vec3 s0 = textureGrad(normal_map, hx.uv0, (hx.turn0 * hx.dx), (hx.turn0 * hx.dy)).xyz * 2.0 - vec3(1.0);
    vec2 t0 = (transpose(hx.turn0) * s0.xy);
    vec3 n0 = vec3(0.0) + vec3(t0, s0.z) * weights.x;
    vec3 s1 = textureGrad(normal_map, hx.uv1, (hx.turn1 * hx.dx), (hx.turn1 * hx.dy)).xyz * 2.0 - vec3(1.0);
    vec2 t1 = (transpose(hx.turn1) * s1.xy);
    vec3 n1 = n0 + vec3(t1, s1.z) * weights.y;
    vec3 s2 = textureGrad(normal_map, hx.uv2, (hx.turn2 * hx.dx), (hx.turn2 * hx.dy)).xyz * 2.0 - vec3(1.0);
    vec2 t2 = (transpose(hx.turn2) * s2.xy);
    return n1 + vec3(t2, s2.z) * weights.z;
}

MappedNormal ae3d_shaders_lit_mapped_normal(vec3 normal, vec3 position, vec2 uv, int tri_on, Tri tri, int hex_on, Hex hx, vec3 weights, float detail_weight) {
    float strength = world.normal_strength * material.normal_strength;
    if (tri_on != 0) {
        return ae3d_shaders_lit_tri_normal(normal, strength, tri);
    }
    vec3 sampled0 = hex_on != 0 ? ae3d_shaders_lit_hex_normal(hx, weights) : texture(normal_map, uv).xyz * 2.0 - vec3(1.0);
    float wide = ae3d_shaders_lit_pixel_side(dFdx(uv), dFdy(uv));
    float variance = ae3d_shaders_lit_bumps_hidden(1.0 - textureGrad(normal_map, uv, vec2(wide, 0.0), vec2(0.0, wide)).w, strength);
    vec3 sampled1 = sampled0;
    if (detail_weight > 0.0) {
        vec3 fine = texture(normal_map, uv * (ae_held1 ? 0.0 : material.detail_scale)).xyz * 2.0 - vec3(1.0);
        sampled1 = vec3(sampled0.xy + fine.xy * detail_weight, sampled0.z);
    }
    vec2 sxy = sampled1.xy * strength;
    vec3 sampled = vec3(sxy, sampled1.z);
    Frame fr = ae3d_shaders_lit_cotangent_frame(normal, position, fragTexCoord);
    return MappedNormal(normalize((mat3(fr.tangent, fr.bitangent, fr.normal) * sampled)), variance);
}

Laid ae3d_shaders_lit_topcoat(vec3 some, int mode, vec3 n, float strength, vec2 uv, vec2 dx, vec2 dy) {
    Frame fr = ae3d_shaders_lit_cotangent_frame(n, FragPos, fragTexCoord);
    Tri tri = ae3d_shaders_lit_tri_setup(n, FragPos, 1.0);
    TriGrad tg = TriGrad(dFdx(tri.x), dFdy(tri.x), dFdx(tri.y), dFdy(tri.y), dFdx(tri.z), dFdy(tri.z));
    float total = min(some.x + some.y + some.z, 1.0);
    if (total <= 0.0) {
        return Laid(0.0, vec3(0.0), n, 1.0, 0.0, 0.0);
    }
    Ground g = ae3d_shaders_lit_ground_at(vec4(vec3(0.0, some.x, some.y), some.z), mode, n, strength, uv, dx, dy, tri, tg, damage.colours[2]);
    vec3 facing = mode == 2 ? normalize(g.normal) : normalize((mat3(fr.tangent, fr.bitangent, fr.normal) * g.normal));
    float under = 0.0;
    if (total < 1.0) {
        under = textureGrad(layer_maps, vec3((uv * material.layer_scale.x), 0.0), (dx * material.layer_scale.x), (dy * material.layer_scale.x)).w;
    }
    vec4 taken = ae3d_shaders_lit_layer_share(vec4(vec3(1.0 - total, total, 0.0), 0.0), vec4(vec3(under, g.height, 0.0), 0.0));
    return Laid(taken.y, g.colour.rgb, facing, g.rough, damage.colours[1].y * g.shares.y + damage.colours[1].z * g.shares.z + damage.colours[1].w * g.shares.w, g.variance);
}

float ae3d_shaders_lit_splat_cover(vec3 p) {
    float most = 0.0;
    for (int i = 0; i < 32; i += 1) {
        if (i >= (ae_held0 ? 0 : wounds.count)) {
            break;
        }
        if (wounds.data[i * 3].w < 0.5) {
            continue;
        }
        vec3 r = max(wounds.data[i * 3 + 1].xyz, vec3(0.0001));
        vec3 local = ae3d_shaders_lit_wound_unturn(wounds.data[i * 3 + 2], p - wounds.data[i * 3].xyz) / r;
        float edge = 1.0 + 0.35 * (ae3d_shaders_lit_clip_value_noise(local * 3.0 + wounds.data[i * 3].xyz * 7.0) * 2.0 - 1.0);
        float cover = wounds.data[i * 3 + 1].w * (1.0 - smoothstep(0.8 * edge, edge, length(local)));
        most = max(most, cover);
    }
    return most;
}

float ae3d_shaders_lit_fade(float t) {
    return t * t * t * (t * (t * 6.0 - 15.0) + 10.0);
}

int ae3d_shaders_lit_lattice_hash(int x, int y, int z) {
    int n0 = x + y * 57 + z * 113;
    int n = n0 << 13 ^ n0;
    return abs(n * (n * n * 15731 + 789221) + 1376312589) & 255;
}

vec3 ae3d_shaders_lit_get_gradient(int hashed) {
    int h = hashed & 15;
    float u = h < 8 ? 1.0 : -1.0;
    float v = (h & 1) == 0 ? 1.0 : -1.0;
    float w = (h & 2) == 0 ? 1.0 : -1.0;
    if (h < 4) {
        return vec3(u, v, 0.0);
    } else if (h < 8) {
        return vec3(u, 0.0, w);
    } else if (h < 12) {
        return vec3(0.0, v, w);
    } else {
        return vec3(u, v, w);
    }
}

float ae3d_shaders_lit_lerp(float t, float a, float b) {
    return a + t * (b - a);
}

float ae3d_shaders_lit_perlin_noise3d(vec3 p) {
    int ix = int(floor(p.x));
    int iy = int(floor(p.y));
    int iz = int(floor(p.z));
    vec3 f = p - vec3(float(ix), float(iy), float(iz));
    vec3 u = vec3(ae3d_shaders_lit_fade(f.x), ae3d_shaders_lit_fade(f.y), ae3d_shaders_lit_fade(f.z));
    int n000 = ae3d_shaders_lit_lattice_hash(ix, iy, iz);
    int n001 = ae3d_shaders_lit_lattice_hash(ix, iy, iz + 1);
    int n010 = ae3d_shaders_lit_lattice_hash(ix, iy + 1, iz);
    int n011 = ae3d_shaders_lit_lattice_hash(ix, iy + 1, iz + 1);
    int n100 = ae3d_shaders_lit_lattice_hash(ix + 1, iy, iz);
    int n101 = ae3d_shaders_lit_lattice_hash(ix + 1, iy, iz + 1);
    int n110 = ae3d_shaders_lit_lattice_hash(ix + 1, iy + 1, iz);
    int n111 = ae3d_shaders_lit_lattice_hash(ix + 1, iy + 1, iz + 1);
    float d000 = dot(ae3d_shaders_lit_get_gradient(n000), f);
    float d001 = dot(ae3d_shaders_lit_get_gradient(n001), f - vec3(0.0, 0.0, 1.0));
    float d010 = dot(ae3d_shaders_lit_get_gradient(n010), f - vec3(0.0, 1.0, 0.0));
    float d011 = dot(ae3d_shaders_lit_get_gradient(n011), f - vec3(0.0, 1.0, 1.0));
    float d100 = dot(ae3d_shaders_lit_get_gradient(n100), f - vec3(1.0, 0.0, 0.0));
    float d101 = dot(ae3d_shaders_lit_get_gradient(n101), f - vec3(1.0, 0.0, 1.0));
    float d110 = dot(ae3d_shaders_lit_get_gradient(n110), f - vec3(1.0, 1.0, 0.0));
    float d111 = dot(ae3d_shaders_lit_get_gradient(n111), f - vec3(1.0, 1.0, 1.0));
    return ae3d_shaders_lit_lerp(u.z, ae3d_shaders_lit_lerp(u.y, ae3d_shaders_lit_lerp(u.x, d000, d100), ae3d_shaders_lit_lerp(u.x, d010, d110)), ae3d_shaders_lit_lerp(u.y, ae3d_shaders_lit_lerp(u.x, d001, d101), ae3d_shaders_lit_lerp(u.x, d011, d111)));
}

float ae3d_shaders_lit_turbulence(vec3 p, int octaves) {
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

DecalSurface ae3d_shaders_lit_lay_decals(vec3 dpdx, vec3 dpdy, vec3 facing, vec3 albedo, vec3 norm, float rough, int first, int count) {
    vec3 laid_albedo = albedo;
    vec3 laid_normal = norm;
    float laid_rough = rough;
    for (int dk = 0; dk < count; dk += 1) {
        int di = grid.decal_base + int((cluster_words[(first + dk)] + 0.5)) * 5;
        vec4 da = cluster_lights[di];
        vec4 dx = cluster_lights[(di + 1)];
        vec4 dy = cluster_lights[(di + 2)];
        vec4 dz = cluster_lights[(di + 3)];
        vec4 de = cluster_lights[(di + 4)];
        vec3 rel = FragPos - da.xyz;
        vec3 local = vec3(dot(dx.xyz, rel), dot(dy.xyz, rel), dot(dz.xyz, rel));
        vec3 reach = abs(local);
        if (reach.x > 1.0 || reach.y > 1.0 || reach.z > 1.0) {
            continue;
        }
        vec3 up = normalize(dy.xyz);
        float turned = smoothstep(de.y, de.x, dot(facing, up));
        float deep = 1.0 - smoothstep(0.9, 1.0, reach.y);
        vec2 uv = vec2(local.x, local.z) * 0.5 + vec2(0.5);
        vec2 uv_dx = vec2(dot(dx.xyz, dpdx), dot(dz.xyz, dpdx)) * 0.5;
        vec2 uv_dy = vec2(dot(dx.xyz, dpdy), dot(dz.xyz, dpdy)) * 0.5;
        vec4 picture = textureGrad(decal_maps, vec3(uv, dx.w), uv_dx, uv_dy);
        float cover = clamp(picture.w * dz.w * turned * deep, 0.0, 1.0);
        if (cover <= 0.0) {
            continue;
        }
        if (de.w > 0.5) {
            laid_albedo = laid_albedo * mix(vec3(1.0), picture.rgb, cover);
        } else {
            laid_albedo = mix(laid_albedo, picture.rgb, cover);
        }
        if (dy.w >= 0.0) {
            vec3 bump = textureGrad(decal_maps, vec3(uv, dy.w), uv_dx, uv_dy).xyz * 2.0 - vec3(1.0);
            laid_normal = normalize(laid_normal + (normalize(dx.xyz) * bump.x + normalize(dz.xyz) * bump.y) * cover);
        }
        if (de.z >= 0.0) {
            laid_rough = mix(laid_rough, de.z, cover);
        }
    }
    return DecalSurface(laid_albedo, laid_normal, laid_rough);
}

HookShadow ae3d_shaders_lit_shadow_hook(HookShadow k) {
    return k;
}

float ae3d_shaders_lit_head_on_of() {
    return max(0.04, 0.16 * material.reflectivity * material.reflectivity);
}

vec3 ae3d_shaders_lit_f0_under_coat(vec3 f0) {
    return clamp(f0 * (f0 * (vec3(0.941892) - f0 * 0.263008) + vec3(0.346479)) - vec3(0.0285998), vec3(0.0), vec3(1.0));
}

OnGlass ae3d_shaders_lit_dry_glass(vec3 n) {
    return OnGlass(n, vec2(0.0, 0.0), 0.0, 0.0, vec3(0.0), vec3(0.0), 0.0, n, 0.0, 0.0, vec3(0.0));
}

vec3 ae3d_shaders_lit_pane_normal(vec3 n) {
    vec3 side = cross(vec3(0.0, 1.0, 0.0), n);
    if (material.rain <= 0.0 || dot(side, side) < 0.01) {
        return n;
    }
    side = normalize(side);
    float u = dot(side, FragPos) * 15.0;
    vec3 seed = ae3d_shaders_lit_cell_random(vec3(floor(u), 0.0, 1.0));
    float v = FragPos.y * 2.5 + seed.x + world.time * (0.2 + seed.y * seed.y * 1.6);
    vec3 drop = ae3d_shaders_lit_cell_random(vec3(floor(u), floor(v), 2.0));
    float x = (fract(u) - 0.24 - drop.x * 0.52) * 5.0;
    float y = (fract(v) - 0.25 - drop.y * 0.45) * 13.0;
    float bead = 1.0 - smoothstep(0.2, 1.0, x * x + y * y);
    float trail = (1.0 - smoothstep(0.0, 0.3, x * x)) * smoothstep(0.0, 0.5, y) * (1.0 - smoothstep(0.5, 3.0, y));
    vec3 slope = side * (x * (bead + trail)) + cross(n, side) * (y * bead);
    return normalize(n + slope * (material.rain * (0.4 + drop.z)));
}

float ae3d_shaders_composite_haze_hash(vec2 p) {
    vec3 a = fract(vec3(p.x, p.y, p.x) * 0.1031);
    vec3 b = a + vec3(dot(a, a.yzx + vec3(33.33)));
    return fract((b.x + b.y) * b.z);
}

vec2 ae3d_shaders_pane_grit(vec2 p) {
    vec2 id = floor(p + vec2((p.x + p.y) * 0.3660254));
    vec2 a = p - id + vec2((id.x + id.y) * 0.2113249);
    float step_x = a.x > a.y ? 1.0 : 0.0;
    vec2 next = vec2(step_x, 1.0 - step_x);
    vec2 b = a - next + vec2(0.2113249);
    vec2 c = a - vec2(0.5773503);
    float na = ae3d_shaders_composite_haze_hash(id) * 6.2831853;
    float nb = ae3d_shaders_composite_haze_hash(id + next) * 6.2831853;
    float nc = ae3d_shaders_composite_haze_hash(id + vec2(1.0)) * 6.2831853;
    float wa = max(0.5 - dot(a, a), 0.0);
    float wb = max(0.5 - dot(b, b), 0.0);
    float wc = max(0.5 - dot(c, c), 0.0);
    vec2 sum = vec2(cos(na) * a.x + sin(na) * a.y, cos(na) * a.y - sin(na) * a.x) * (wa * wa * wa * wa) + vec2(cos(nb) * b.x + sin(nb) * b.y, cos(nb) * b.y - sin(nb) * b.x) * (wb * wb * wb * wb) + vec2(cos(nc) * c.x + sin(nc) * c.y, cos(nc) * c.y - sin(nc) * c.x) * (wc * wc * wc * wc);
    return clamp(vec2(0.5) + sum * 49.5, vec2(0.0), vec2(1.0));
}

float ae3d_shaders_pane_ramp(float x, float apart) {
    if (x >= apart) {
        return x;
    }
    if (x <= -apart) {
        return 0.0;
    }
    return (x + apart) * (x + apart) / (4.0 * apart);
}

OnSheet ae3d_shaders_pane_marks_over(vec2 uv, float wide) {
    if (vec2(textureSize(surface_map, 0)).y < 270.0) {
        return OnSheet(0.0, 0.0, vec3(0.0));
    }
    float x = clamp(uv.x * 256.0 - 0.5, 0.0, 255.0);
    float y = clamp(uv.y * 144.0 - 0.5, 0.0, 143.0);
    float x0 = floor(x);
    float y0 = floor(y);
    float x1 = min(x0 + 1.0, 255.0);
    float y1 = min(y0 + 1.0, 143.0);
    vec4 first = texelFetch(surface_map, ivec2(vec2(x0 + 0.5, y0 + 129.5)), 0);
    vec4 mark = mix(mix(first, texelFetch(surface_map, ivec2(vec2(x1 + 0.5, y0 + 129.5)), 0), x - x0), mix(texelFetch(surface_map, ivec2(vec2(x0 + 0.5, y1 + 129.5)), 0), texelFetch(surface_map, ivec2(vec2(x1 + 0.5, y1 + 129.5)), 0), x - x0), y - y0);
    if (mark.y <= 0.0) {
        return OnSheet(mark.x * 0.3, 0.0, vec3(0.0));
    }
    vec2 p = vec2(uv.x * material.sheet.x, uv.y * material.sheet.y);
    float own = floor(first.z * 255.0 + 0.5);
    vec2 coarse = ae3d_shaders_pane_grit(vec2(p.x * 0.8776 - p.y * 0.4794, p.x * 0.4794 + p.y * 0.8776) * 700.0 + vec2(3.7 + own * 5.31, 11.1 + own * 3.17));
    vec2 fine = ae3d_shaders_pane_grit(vec2(-0.3233 * p.x - 0.9463 * p.y, 0.9463 * p.x - 0.3233 * p.y) * 1900.0 + vec2(27.3 + own * 2.73, 8.9 + own * 7.19));
    vec2 blotch = ae3d_shaders_pane_grit(vec2(p.x * 0.4536 - p.y * 0.8912, p.x * 0.8912 + p.y * 0.4536) * 70.0 + vec2(5.3 + own * 4.57, 2.1 + own * 6.83));
    float seen_coarse = exp(-(wide * wide * 490000.0));
    float seen_fine = exp(-(wide * wide * 3610000.0));
    float seen_patch = exp(-(wide * wide * 4900.0));
    float grains = 2.0 * mark.y - 0.5 + (coarse.x - 0.5) * (0.35 * seen_coarse) + (fine.x - 0.5) * (0.25 * seen_fine) + (blotch.x - 0.5) * (0.4 * seen_patch);
    float lost = 0.175 * (1.0 - seen_coarse) + 0.125 * (1.0 - seen_fine) + 0.2 * (1.0 - seen_patch);
    float thick = clamp(mark.y * 0.35 + 0.65 * (ae3d_shaders_pane_ramp(grains, lost) - ae3d_shaders_pane_ramp(grains - 1.0, lost)), 0.0, 1.0);
    return OnSheet(mark.x * 0.3, thick, texelFetch(surface_map, ivec2(vec2(0.5, 273.5)), 0).rgb);
}

vec4 ae3d_shaders_pane_drop_word(float at) {
    return texelFetch(surface_map, ivec2(vec2(mod(at, 256.0) + 0.5, floor(at / 256.0) + 0.5)), 0);
}

float ae3d_shaders_pane_word(float low, float high) {
    return floor(low * 255.0 + 0.5) + 256.0 * floor(high * 255.0 + 0.5);
}

DropHere ae3d_shaders_pane_drop_over(vec2 uv, float across) {
    vec2 p = vec2(uv.x * across, uv.y);
    vec2 off = vec2(0.0, 0.0);
    float radius = 0.0;
    float steep = 0.87;
    float share = 1.0;
    float top = 0.0;
    float cell = 12288.0 + 4.0 * (min(floor(uv.y * 54.0), 53.0) * 96.0 + min(floor(uv.x * 96.0), 95.0));
    vec4 two = vec4(0.0);
    float k = 0.0;
    while (k < 8.0) {
        float one = 0.0;
        if (mod(k, 2.0) < 0.5) {
            two = ae3d_shaders_pane_drop_word(cell + k * 0.5);
            one = ae3d_shaders_pane_word(two.x, two.y);
        } else {
            one = ae3d_shaders_pane_word(two.z, two.w);
        }
        if (one < 0.5) {
            break;
        }
        k = k + 1.0;
        float from = (one - 1.0) * 3.0;
        vec4 place = ae3d_shaders_pane_drop_word(from);
        vec4 size = ae3d_shaders_pane_drop_word(from + 1.0);
        float broad = ae3d_shaders_pane_word(size.x, size.y) * (0.5 / 65535.0);
        float reach = ae3d_shaders_pane_word(size.z, size.w) * (0.5 / 65535.0);
        vec2 rel = p - vec2((ae3d_shaders_pane_word(place.x, place.y) * (1.25 / 65535.0) - 0.125) * across, ae3d_shaders_pane_word(place.z, place.w) * (1.25 / 65535.0) - 0.125);
        if (broad <= 0.0 || dot(rel, rel) > reach * reach * 2.09) {
            continue;
        }
        vec4 way = ae3d_shaders_pane_drop_word(from + 2.0);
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
            off = vec2(along * wx - beside * wy, along * wy + beside * wx) * sqrt(uneven);
            radius = broad;
            share = stays;
            float leans = running ? 1.0 : told / 127.0;
            steep = 0.87 + 0.1 * leans * along;
        }
    }
    return DropHere(off, radius, steep, share);
}

OnGlass ae3d_shaders_lit_drop_on_glass(vec2 uv, vec2 uv_dx, vec2 uv_dy, vec3 p_dx, vec3 p_dy, vec3 n, vec3 view_dir) {
    OnGlass dry = ae3d_shaders_lit_dry_glass(n);
    float wide = sqrt(length(cross(p_dx, p_dy)));
    float laid = uv_dx.x * uv_dy.y - uv_dx.y * uv_dy.x;
    float turned = laid < 0.0 ? -1.0 : 1.0;
    vec2 at = uv;
    if (material.sheet_faces != 0.0) {
        vec3 flat_ = cross(p_dx, p_dy);
        if (abs(laid) * material.sheet.x * material.sheet.y < 0.2 * wide * wide) {
            return dry;
        }
        if (dot(flat_, view_dir) * dot(flat_, Normal) <= 0.0) {
            return dry;
        }
        vec3 along = normalize((p_dx * uv_dy.y - p_dy * uv_dx.y) * turned);
        vec3 down = normalize((p_dy * uv_dx.x - p_dx * uv_dy.x) * turned);
        if (dot(cross(along, down), Normal) * material.sheet_faces < 0.0) {
            vec3 aside = (n * dot(n, view_dir) - view_dir) / max((ae_held1 ? 0.0 : material.glass_ior), 1.0);
            vec3 on = aside * (abs(material.sheet_faces) / sqrt(max(1.0 - dot(aside, aside), 0.1)));
            at = uv + vec2(dot(on, along) / material.sheet.x, dot(on, down) / material.sheet.y);
        }
    }
    if (at.x < 0.0 || at.x > 1.0 || at.y < 0.0 || at.y > 1.0) {
        return dry;
    }
    OnSheet mark = ae3d_shaders_pane_marks_over(at, wide);
    OnGlass marked = OnGlass(n, vec2(0.0, 0.0), 0.0, 0.0, vec3(0.0), vec3(0.0), 0.0, n, mark.veil, mark.thick, mark.dust);
    if (wide >= 0.0015) {
        return marked;
    }
    DropHere here = ae3d_shaders_pane_drop_over(at, material.sheet.x / material.sheet.y);
    if (here.radius <= 0.0) {
        return marked;
    }
    float r = min(length(here.off), 1.0);
    float lean = min(r * here.steep, 0.98);
    vec3 u_way = normalize((p_dx * uv_dy.y - p_dy * uv_dx.y) * turned);
    vec3 v_way = normalize((p_dy * uv_dx.x - p_dx * uv_dy.x) * turned);
    vec3 off = (u_way * here.off.x + v_way * here.off.y) / max(length(here.off), 0.0001);
    float facing = sqrt(1.0 - lean * lean);
    float edge = 1.0 - smoothstep(max(1.0 - 1.5 * wide / (here.radius * material.sheet.y), 0.0), 1.0, r);
    return OnGlass(normalize(n * facing + off * lean), here.off, here.steep, wide / (here.radius * material.sheet.y), u_way, v_way, here.share * edge * (1.0 - smoothstep(0.0008, 0.0015, wide)), n, mark.veil, mark.thick, mark.dust);
}

bool ae3d_shaders_lit_ways_told(float held) {
    float kind = held > 7.5 ? held - 8.0 : held;
    return abs(kind - 1.0) < 0.5 || kind > 2.5;
}

float ae3d_shaders_lit_sign_or_one(float x) {
    if (x < 0.0) {
        return 0.0 - 1.0;
    }
    return 1.0;
}

Grain ae3d_shaders_lit_grain_of(vec3 normal, vec2 uv, float brush, vec4 aniso, vec3 told) {
    if (brush == 0.0 && aniso.x <= 0.0) {
        return Grain(vec3(0.0), 0.0);
    }
    Frame basis = ae3d_shaders_lit_cotangent_frame(normal, FragPos, uv);
    vec3 axis = basis.tangent;
    if (brush < 0.0) {
        axis = basis.bitangent;
    }
    float strength = abs(brush);
    if (aniso.x > 0.0) {
        strength = aniso.x;
        vec2 twice = vec2(aniso.y, aniso.z);
        if (ae3d_shaders_lit_ways_told(aniso.w)) {
            vec2 at = told.xy * 2.0 - vec2(1.0, 1.0);
            float size = sqrt(at.x * at.x + at.y * at.y);
            strength = strength * min(size, 1.0);
            if (size > 0.001) {
                vec2 q = at / size;
                twice = vec2(q.x * twice.x - q.y * twice.y, q.x * twice.y + q.y * twice.x);
            }
        }
        vec3 side = basis.bitangent * inversesqrt(max(dot(basis.bitangent, basis.bitangent), 0.00000001));
        vec3 ahead = basis.tangent * inversesqrt(max(dot(basis.tangent, basis.tangent), 0.00000001));
        axis = ahead * sqrt(max(0.5 + 0.5 * twice.x, 0.0)) + side * (ae3d_shaders_lit_sign_or_one(twice.y) * sqrt(max(0.5 - 0.5 * twice.x, 0.0)));
    }
    if (dot(axis, axis) <= 0.000001) {
        return Grain(vec3(0.0), 0.0);
    }
    return Grain(normalize(axis), strength);
}

float ae3d_shaders_lit_film_rough(float variance) {
    return sqrt(sqrt(material.wet_roughness * material.wet_roughness * material.wet_roughness * material.wet_roughness + 2.0 * variance));
}

vec2 ae3d_shaders_lit_dry_kept(vec3 b) {
    vec2 kept = vec2(0.0, 1.0);
    int i = 0;
    while (i < 4) {
        if (i >= world.dry_count) {
            break;
        }
        vec4 r0 = world.dry[i * 3];
        vec4 r1 = world.dry[i * 3 + 1];
        vec4 r2 = world.dry[i * 3 + 2];
        vec3 ax = r1.xyz;
        vec3 ay = r2.xyz;
        vec3 az = cross(ax, ay);
        vec3 from = FragPos - r0.xyz;
        vec3 way = b - FragPos;
        vec3 o = vec3(dot(from, ax), dot(from, ay), dot(from, az));
        vec3 d0 = vec3(dot(way, ax), dot(way, ay), dot(way, az));
        vec3 d = vec3(abs(d0.x) < 0.000001 ? 0.000001 : d0.x, abs(d0.y) < 0.000001 ? 0.000001 : d0.y, abs(d0.z) < 0.000001 ? 0.000001 : d0.z);
        vec3 h = vec3(r0.w, r1.w, r2.w);
        vec3 t0 = (vec3(0.0) - h - o) / d;
        vec3 t1 = (h - o) / d;
        vec3 lo = min(t0, t1);
        vec3 hi = max(t0, t1);
        float enters = max(max(lo.x, lo.y), lo.z);
        float leaves = min(min(hi.x, hi.y), hi.z);
        if (enters < leaves && enters < kept.y && leaves > kept.x) {
            if (enters - kept.x >= kept.y - leaves) {
                kept = vec2(kept.x, enters);
            } else {
                kept = vec2(leaves, kept.y);
            }
        }
        i = i + 1;
    }
    return kept;
}

bool ae3d_shaders_lit_in_the_open() {
    vec2 kept = ae3d_shaders_lit_dry_kept(FragPos + vec3(0.0, 0.02, 0.0));
    return kept.y > kept.x;
}

vec3 ae3d_shaders_lit_rain_rings(vec2 p, vec2 dx, vec2 dy) {
    float much = 10927.0;
    float a = much * dot(dx, dx);
    float b = much * dot(dy, dy);
    vec2 slope = vec2(0.0);
    if (min(a, b) < 4.0) {
        int i = 0;
        while (i < 4) {
            vec2 at = p * 4.0 + vec2(0.37, 0.61) * float(i);
            vec2 cell = floor(at);
            float t = world.rain_clock * 2.0 + ae3d_shaders_lit_cloud_hash(vec3(cell.x, cell.y, float(i)));
            float turn = floor(t);
            float age = (t - turn) * 0.5;
            float drop = ae3d_shaders_lit_cloud_hash(vec3(cell.x + 131.0 * turn, cell.y, float((i + 4))));
            if (drop * 25.0 < world.rain_rate && age < 0.34) {
                vec2 off = (at - cell - vec2(0.3) - vec2(fract(drop * 97.0), fract(drop * 7919.0)) * 0.4) * 0.25;
                float far = max(length(off), 0.0005);
                vec2 away = off / far;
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
    return vec3(slope.x, slope.y, 0.000376 * world.rain_rate / 25.0 * (1.0 - shown));
}

float ae3d_shaders_lit_water_depth_hook(HookWater w) {
    return w.depth;
}

float ae3d_shaders_lit_pool_share(float k, float omega, float depth) {
    float e = exp(2.0 * min(k * depth, 10.0));
    float slowed = omega * sqrt((e - 1.0) / (e + 1.0));
    return 1.0 / (1.0 + 2.0 * e * sqrt(125000.0 * slowed) / (k * (e * e - 1.0)));
}

vec3 ae3d_shaders_lit_pool_waves(vec2 p, vec2 dx, vec2 dy, float depth) {
    vec2 slope = vec2(0.0);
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
            vec2 at = vec2(p.x * c - p.y * s, p.x * s + p.y * c) * cells + vec2(17.3, 5.1) * float(b);
            vec2 low = floor(at);
            vec2 in_cell = (at - low) * 1.5707963;
            float high = 2.0 * sqrt(here);
            float e = exp(2.0 * min(k * depth, 10.0));
            float slowed = omega * sqrt((e - 1.0) / (e + 1.0));
            for (int q = 0; q < 4; q += 1) {
                float right = float((q & 1));
                float up = float((q >> 1));
                float weight = (right > 0.5 ? sin(in_cell.x) : cos(in_cell.x)) * (up > 0.5 ? sin(in_cell.y) : cos(in_cell.y));
                vec2 corner = low + vec2(right, up);
                float t = world.rain_clock * 1.25 + ae3d_shaders_lit_cloud_hash(vec3(corner.x, corner.y, float((b + 11))));
                float turn = floor(t);
                float age = t - turn;
                float drop = ae3d_shaders_lit_cloud_hash(vec3(corner.x + 131.0 * turn, corner.y, float((b + 17))));
                vec2 off = (at - corner - (vec2(fract(drop * 97.0), fract(drop * 7919.0)) - vec2(0.5)) * 2.4) / cells;
                float far = max(length(off), 0.0005);
                vec2 away = off / far;
                vec2 way = vec2(away.x * c + away.y * s, away.y * c - away.x * s);
                float seen_x = dot(dx, way);
                float seen_y = dot(dy, way);
                float own = 0.82 + 0.36 * fract(drop * 613.0);
                float turned = k * own * far - slowed * age * 0.8 + 6.2831853 * fract(drop * 97.0);
                slope = slope + way * (high * weight * sin(3.1415927 * age) * min(0.4 * k * far, 1.0) * exp(0.0 - much * (seen_x * seen_x + seen_y * seen_y)) * sin(turned));
            }
        }
    }
    return vec3(slope.x, slope.y, left);
}

vec3 ae3d_shaders_lit_sent_on(vec3 f0, float ndotv, float rough) {
    if (shading.multiple_scattering == 0) {
        return vec3(1.0);
    }
    vec2 ab = textureLod(brdf_lut, vec2(ndotv, rough), 0.0).xy;
    return vec3(1.0) + f0 * (1.0 / clamp(ab.x + ab.y, 0.1, 1.0) - 1.0);
}

vec2 ae3d_shaders_lit_grain_lobe(float roughness, float brush, float aniso, float strength) {
    float alpha = roughness * roughness;
    if (aniso > 0.0) {
        return vec2(mix(alpha, 1.0, strength * strength), alpha);
    }
    float aspect = sqrt(1.0 - 0.9 * abs(brush));
    return vec2(alpha / aspect, alpha * aspect);
}

vec3 ae3d_shaders_lit_grain_normal(vec3 n, vec3 v, Grain grain, float rough) {
    if (grain.strength <= 0.0) {
        return n;
    }
    vec3 across = cross(n, grain.along);
    vec3 facing = cross(cross(across, v), across);
    float left = 1.0 - grain.strength * (1.0 - rough);
    float kept = left * left * left * left;
    return normalize(facing * (1.0 - kept) + n * kept);
}

layout(constant_id = 0) const bool ae_part = false;
bool ae3d_shaders_lit_guides_wanted() {
    return ae_part;
}

vec3 ae3d_shaders_lit_white_noise(int salt) {
    vec2 at = floor(gl_FragCoord.xy);
    return ae3d_shaders_lit_cell_random(vec3(at.x, at.y, float((eye.ray_frame + salt * 4096))));
}

float ae3d_shaders_lit_ray_shadow_factor(vec3 normal, vec3 frag_pos, float mapped) {
    vec3 surface = normalize(normal);
    vec3 to_light = normalize(-world.shadow_direction);
    if (dot(surface, to_light) <= 0.0 || mapped <= min(1.0, shading.shadow_intensity)) {
        return shading.shadow_intensity;
    }
    vec3 origin = frag_pos + surface * clamp(length(frag_pos) * 0.000002, 0.004, 0.02);
    if (world.sun_angle <= 0.0) {
        if (ae3d_shaders_lit_ray_blocked(origin, to_light)) {
            return shading.shadow_intensity;
        }
        return 1.0;
    }
    vec3 side = normalize(cross(to_light, abs(to_light.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
    vec3 up = cross(side, to_light);
    float spread = tan(world.sun_angle);
    vec2 pixel = gl_FragCoord.xy;
    float grain = fract(52.9829189 * fract(0.06711056 * pixel.x + 0.00583715 * pixel.y));
    float turn = 6.2831853 * fract(grain + float(eye.ray_frame) * 0.6180339887);
    float ring = fract(52.9829189 * fract(0.00583715 * pixel.x + 0.06711056 * pixel.y) + float(eye.ray_frame) * 0.7548776662);
    if (ae3d_shaders_lit_guides_wanted()) {
        vec3 white = ae3d_shaders_lit_white_noise(3);
        turn = 6.2831853 * white.x;
        ring = white.y;
    }
    int taps = clamp(world.sun_rays, 1, 4);
    float share = 1.0 / float(taps);
    float blocked = 0.0;
    for (int i = 0; i < taps; i += 1) {
        float radius = spread * sqrt((float(i) + ring) * share);
        float angle = float(i) * 2.3999632 + turn;
        vec3 direction = normalize(to_light + side * (radius * cos(angle)) + up * (radius * sin(angle)));
        if (ae3d_shaders_lit_ray_blocked(origin, direction)) {
            blocked = blocked + 1.0;
        }
    }
    return mix(1.0, shading.shadow_intensity, blocked * share);
}

float ae3d_shaders_lit_parallax_shadow(int layered, vec4 w, Parallax at, vec2 dx, vec2 dy, vec3 normal, vec3 to_light, vec3 dpx, vec3 dpy) {
    float rise = dot(to_light, normal);
    if (rise <= 0.02 || (ae_held1 ? 0.0 : material.parallax.x) <= 0.0) {
        return 1.0;
    }
    vec3 perp_y = cross(dpy, normal);
    vec3 perp_x = cross(normal, dpx);
    float det = dot(dpx, perp_y);
    if (abs(det) < 0.0000000001) {
        return 1.0;
    }
    vec3 grad_u = (perp_y * dx.x + perp_x * dy.x) / det;
    vec3 grad_v = (perp_y * dx.y + perp_x * dy.y) / det;
    vec2 span = vec2(dot(grad_u, to_light), dot(grad_v, to_light)) / rise * (ae_held1 ? 0.0 : material.parallax.x);
    int n = int((material.parallax_steps.z + 0.5));
    float climb = (1.0 - at.height) / max(float(n), 1.0);
    float lit = 1.0;
    for (int k = 1; k < 33; k += 1) {
        if (k > n) {
            break;
        }
        float up = climb * float(k);
        float h = ae3d_shaders_lit_height_at(layered, w, at.uv + span * up, dx, dy);
        float over = h - (at.height + up);
        lit = min(lit, 1.0 - clamp(over * 8.0, 0.0, 1.0));
    }
    return lit;
}

vec3 ae3d_shaders_lit_calculate_clearcoat(vec3 n, vec3 v, vec3 l, vec3 h, float rough) {
    float wide = max(rough, 0.08);
    vec3 f = ae3d_shaders_lit_fresnel_schlick(max(dot(h, v), 0.0), vec3(0.04), 1.0);
    return f * (ae3d_shaders_lit_distribution_ggx(n, h, wide) * ae3d_shaders_lit_visibility_smith(max(dot(n, v), 0.0), max(dot(n, l), 0.0), wide));
}

float ae3d_shaders_lit_coat_fresnel(float c) {
    return 0.04 + 0.96 * pow(1.0 - clamp(c, 0.0, 1.0), 5.0);
}

vec3 ae3d_shaders_lit_calculate_sheen(vec3 n, vec3 v, vec3 l, vec3 h) {
    if ((ae_held2 ? 0 : shading.sheen) == 0) {
        return vec3(0.0);
    }
    float ndoth = max(dot(n, h), 0.0);
    float d = (2.0 + shading.sheen_roughness) * pow(ndoth, shading.sheen_roughness) / (2.0 * 3.14159265359);
    return shading.sheen_colour * d * 0.25;
}

vec3 ae3d_shaders_lit_calculate_transmission(vec3 n, vec3 v, vec3 l, vec3 base_colour) {
    if ((ae_held2 ? 0 : shading.transmission) == 0) {
        return vec3(0.0);
    }
    float ndotv = max(dot(n, v), 0.0);
    float ndotl = max(dot(n, l), 0.0);
    float f0 = 0.04;
    float fresnel = f0 + (1.0 - f0) * pow(1.0 - ndotv, 5.0);
    float transmission = (1.0 - fresnel) * shading.transmission_factor;
    vec3 transmitted = base_colour * transmission * ndotl;
    vec3 scattering = base_colour * transmission * 0.1;
    return transmitted + scattering;
}

vec3 ae3d_shaders_lit_apply_energy_conservation(vec3 diffuse, vec3 specular, vec3 clearcoat, vec3 sheen) {
    if ((ae_held2 ? 0 : shading.energy_conservation) == 0) {
        return diffuse + specular + clearcoat + sheen;
    }
    vec3 total = diffuse + specular + clearcoat + sheen;
    float most = max(max(total.x, total.y), total.z);
    if (most > 1.0) {
        return total / most;
    }
    return total;
}

DirectLight ae3d_shaders_lit_direct_light(WorldLight l, vec3 norm, vec3 view_dir, vec3 albedo, vec3 f0, float f90, float ndotv, float adjusted_roughness, float metallic, vec3 again, float coat, float coat_rough, vec3 coat_n, vec2 lobe, vec3 grain) {
    vec3 adjusted_colour = l.colour * ae3d_shaders_lit_kelvin_to_rgb(l.temperature);
    vec3 light_dir = vec3(0.0);
    float attenuation = 1.0;
    if (l.kind == 1) {
        light_dir = normalize(l.direction);
    } else {
        vec3 light_vec = l.position - FragPos;
        float dist = length(light_vec);
        light_dir = light_vec / dist;
        attenuation = 1.0 / (l.constant + l.linear * dist + l.quadratic * dist * dist);
        if (l.kind == 2) {
            float on_axis = dot(-light_dir, normalize(l.direction));
            attenuation = attenuation * smoothstep(l.cos_outer, l.cos_inner, on_axis);
        }
    }
    vec3 halfway = normalize(light_dir + view_dir);
    vec3 radiance = adjusted_colour * l.intensity * attenuation;
    float ndotl_raw = dot(norm, light_dir);
    float hdotv = clamp(dot(halfway, view_dir), 0.001, 1.0);
    float ndotl = max(ndotl_raw, 0.0);
    float ndf = ae3d_shaders_lit_distribution_ggx(norm, halfway, adjusted_roughness);
    float clear = ae3d_shaders_lit_visibility_smith(ndotv, ndotl, adjusted_roughness);
    if (dot(grain, grain) > 0.5) {
        vec3 across = cross(norm, grain);
        float ax = lobe.x;
        float ay = lobe.y;
        float ht = dot(halfway, grain) / ax;
        float hb = dot(halfway, across) / ay;
        float hn = max(dot(halfway, norm), 0.0);
        float d = ht * ht + hb * hb + hn * hn;
        ndf = 1.0 / max(3.14159265 * ax * ay * d * d, 0.00000001);
        float lv = length(vec3(ax * dot(grain, view_dir), ay * dot(across, view_dir), ndotv));
        float ll = length(vec3(ax * dot(grain, light_dir), ay * dot(across, light_dir), ndotl));
        clear = 0.5 / max(ndotl * lv + ndotv * ll, 0.0000001);
    }
    vec3 f = ae3d_shaders_lit_fresnel_schlick(hdotv, f0, f90);
    vec3 ks = f;
    vec3 kd0 = vec3(1.0) - ks;
    vec3 kd = kd0 * (1.0 - metallic);
    vec3 specular0 = f * (ndf * clear);
    vec3 clearcoat = vec3(0.0);
    float under = 1.0;
    if (coat > 0.0) {
        float coat_l = max(dot(coat_n, light_dir), 0.0);
        clearcoat = ae3d_shaders_lit_calculate_clearcoat(coat_n, view_dir, light_dir, halfway, coat_rough) * (coat * coat_l);
        under = 1.0 - coat * ae3d_shaders_lit_coat_fresnel(hdotv);
    }
    vec3 sheen = ae3d_shaders_lit_calculate_sheen(norm, view_dir, light_dir, halfway);
    vec3 transmission = ae3d_shaders_lit_calculate_transmission(norm, view_dir, light_dir, albedo);
    vec3 specular = specular0 * again;
    float hemisphere = max(ndotl_raw, 0.0);
    float kept = 1.0 - (ae_held2 ? vec4(0.0) : material.diffuse_transmission).w;
    float behind = max(-ndotl_raw, 0.0);
    vec3 through = kd * albedo * (ae_held2 ? vec4(0.0) : material.diffuse_transmission).xyz * ((ae_held2 ? vec4(0.0) : material.diffuse_transmission).w * behind / 3.14159265359) * radiance * under;
    vec3 lit = ae3d_shaders_lit_apply_energy_conservation(kd * albedo / 3.14159265359 * radiance * (hemisphere * under * kept), specular * radiance * (hemisphere * under), clearcoat * radiance, sheen * radiance * (hemisphere * under)) + transmission * under;
    return DirectLight(lit, through);
}

float ae3d_shaders_lit_facet_flash(vec3 n, vec3 halfway, vec3 grid, float scale) {
    vec3 h = ae3d_shaders_lit_cell_random(floor(grid / scale));
    float area = scale * scale;
    if (h.x > (ae_held1 ? 0.0 : material.glitter) * area) {
        return 0.0;
    }
    vec3 k = fract(h * 13.731 + h.yzx * 7.17);
    vec3 facet = normalize(n * 0.6 + (k * 2.0 - vec3(1.0)));
    return pow(max(dot(facet, halfway), 0.0), 900.0) / area;
}

vec3 ae3d_shaders_lit_glitter(vec3 n, vec3 v, WorldLight l_in) {
    vec3 grid = FragPos * material.glitter_grains;
    float footprint = length(fwidth(grid));
    vec3 l = normalize(l_in.direction);
    float lit = dot(n, l);
    if (lit <= 0.0 || footprint >= 256.0) {
        return vec3(0.0);
    }
    vec3 halfway = normalize(l + v);
    float level = floor(log2(max(footprint, 1.0)));
    float scale = exp2(level);
    float flash = ae3d_shaders_lit_facet_flash(n, halfway, grid, scale);
    if (footprint > scale) {
        float next_flash = 0.0;
        if (level < 7.0) {
            next_flash = ae3d_shaders_lit_facet_flash(n, halfway, grid, scale * 2.0);
        }
        flash = mix(flash, next_flash, smoothstep(scale, scale * 2.0, footprint));
    }
    return l_in.colour * ae3d_shaders_lit_kelvin_to_rgb(l_in.temperature) * l_in.intensity * flash * lit * material.glitter_strength;
}

float ae3d_shaders_lit_quad_place() {
    vec2 at = ae3d_shaders_lit_quad_cell();
    vec2 own = floor(at) - floor(at * 0.5) * 2.0;
    return own.x + own.y * 2.0;
}

float ae3d_shaders_lit_ray_lamp_factor(vec3 lamp) {
    vec3 surface = normalize(Normal);
    vec3 to_lamp0 = lamp - FragPos;
    float span = length(to_lamp0);
    if (span < 0.05) {
        return 1.0;
    }
    vec3 to_lamp = to_lamp0 / span;
    if (dot(surface, to_lamp) <= 0.0) {
        return 1.0;
    }
    vec3 side = normalize(cross(to_lamp, abs(to_lamp.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
    vec3 up = cross(side, to_lamp);
    vec2 pixel = gl_FragCoord.xy;
    float grain = fract(52.9829189 * fract(0.06711056 * pixel.x + 0.00583715 * pixel.y) + 0.71);
    float seed = fract(grain + float(eye.ray_frame) * 0.6180339887);
    float turn = 6.2831853 * seed;
    float reach = world.ray_lamp_radius * sqrt(fract(seed * 7.0));
    if (ae3d_shaders_lit_guides_wanted()) {
        vec3 white = ae3d_shaders_lit_white_noise(5 + (int((abs(lamp.x) * 8.0 + abs(lamp.z) * 31.0)) & 1023));
        turn = 6.2831853 * white.x;
        reach = world.ray_lamp_radius * sqrt(white.y);
    }
    vec3 spot = lamp + side * (reach * cos(turn)) + up * (reach * sin(turn));
    vec3 toward = spot - FragPos;
    float far = length(toward);
    vec3 direction = toward / far;
    vec3 origin = FragPos + surface * clamp(length(FragPos) * 0.000002, 0.004, 0.02);
    if (ae3d_shaders_lit_ray_blocked_to(origin, direction, max(far - 0.6, 0.05))) {
        return shading.shadow_intensity;
    }
    return 1.0;
}

float ae3d_shaders_lit_lamp_hidden(ClusterLamp cl) {
    if (cl.skip_ray >= 1.0) {
        return 0.0;
    }
    WorldLight lamp = cl.light;
    vec3 gap = lamp.position - FragPos;
    float far = length(gap);
    if (far >= cl.reach) {
        return 0.0;
    }
    if (lamp.kind == 2 && dot(normalize(-gap), normalize(lamp.direction)) < lamp.cos_outer) {
        return 0.0;
    }
    float falls = lamp.intensity / max(lamp.constant + lamp.linear * far + lamp.quadratic * far * far, 0.0001);
    if (falls * (1.0 - smoothstep(0.75 * cl.reach, cl.reach, far)) <= eye.least_light) {
        return 0.0;
    }
    return 1.0 - ae3d_shaders_lit_ray_lamp_factor(lamp.position);
}

vec4 ae3d_shaders_lit_quad_lanes(int at, float x) {
    float a = at == 0 ? x : 0.0;
    float b = at == 1 ? x : 0.0;
    float c = at == 2 ? x : 0.0;
    float d = at == 3 ? x : 0.0;
    return vec4(vec3(ae3d_shaders_lit_quad_mean(a), ae3d_shaders_lit_quad_mean(b), ae3d_shaders_lit_quad_mean(c)), ae3d_shaders_lit_quad_mean(d)) * 4.0;
}

float ae3d_shaders_lit_ray_occluded() {
    vec3 surface = normalize(Normal);
    vec3 origin = FragPos + surface * clamp(length(FragPos) * 0.000002, 0.004, 0.02);
    vec3 side = normalize(cross(surface, abs(surface.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
    vec3 up = cross(side, surface);
    vec2 corner = floor(gl_FragCoord.xy * 0.5);
    vec2 own = floor(gl_FragCoord.xy) - corner * 2.0;
    float tap = own.x + own.y * 2.0;
    float grain = fract(52.9829189 * fract(0.06711056 * corner.x + 0.00583715 * corner.y) + 0.37);
    float turn = 6.2831853 * fract(grain + float(eye.ray_frame) * 0.6180339887);
    float u = (tap + 0.5) / 4.0;
    if (ae3d_shaders_lit_guides_wanted()) {
        vec3 white = ae3d_shaders_lit_white_noise(4);
        u = white.x;
        turn = 6.2831853 * white.y;
        grain = white.z;
    }
    float sin_theta = sqrt(u);
    float cos_theta = sqrt(1.0 - u);
    float angle = tap * 2.3999632 + turn;
    vec3 direction = side * (cos(angle) * sin_theta) + up * (sin(angle) * sin_theta) + surface * cos_theta;
    float radial = fract(grain * 13.0 + float(eye.ray_frame) * 0.7548776662 + tap * 0.25);
    float limit = world.ray_occlusion - max(world.ray_occlusion - 0.12, 0.0) * (0.25 * radial);
    if (limit > 0.12 && ae3d_shaders_lit_ray_hit(origin, 0.12, direction, limit)) {
        return 1.0;
    }
    return 0.0;
}

vec4 ae3d_shaders_lit_occlusion_read(vec2 uv, float w) {
    vec4 found = texture(occlusion_map, uv);
    return abs(found.y - w) > 0.05 * w ? vec4(0.0) : vec4(vec3(found.x, found.z, found.w), 1.0);
}

vec2 ae3d_shaders_lit_screen_occlusion(bool apart) {
    vec4 clip_prev = eye.history >= 2 ? ClipNow : ClipPrev;
    if (eye.history == 0 || eye.history >= 2 && apart || clip_prev.w <= 0.0) {
        return vec2(1.0);
    }
    vec2 uv = clip_prev.xy / clip_prev.w * 0.5 + vec2(0.5);
    if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
        return vec2(1.0);
    }
    vec2 half_ = vec2(0.5) / vec2(textureSize(occlusion_map, 0));
    vec4 sum = ae3d_shaders_lit_occlusion_read(uv + vec2(half_.x, half_.y), clip_prev.w) + ae3d_shaders_lit_occlusion_read(uv + vec2(-half_.x, half_.y), clip_prev.w) + ae3d_shaders_lit_occlusion_read(uv + vec2(half_.x, -half_.y), clip_prev.w) + ae3d_shaders_lit_occlusion_read(uv - vec2(half_.x, half_.y), clip_prev.w);
    return sum.y > 0.0 ? vec2(sum.x / sum.y, sum.z / sum.w) : vec2(1.0);
}

layout(constant_id = 2) const bool ae_other = false;
bool ae3d_shaders_lit_mirrors_apart() {
    return ae_other;
}

float ae3d_shaders_lit_coat_mirrors(float coat, float coat_rough, vec3 coat_n, vec3 v) {
    if (coat <= 0.0) {
        return 0.0;
    }
    vec2 ab = textureLod(brdf_lut, vec2(clamp(dot(coat_n, v), 0.001, 1.0), coat_rough), 0.0).xy;
    return (0.04 * ab.x + ab.y) * coat;
}

float ae3d_shaders_lit_luminance(vec3 c) {
    return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

vec3 ae3d_shaders_lit_base_mirrors(vec3 f0, float f90, float rough, float ndotv, float coat, vec3 coat_n, vec3 v) {
    vec2 ab = textureLod(brdf_lut, vec2(ndotv, rough), 0.0).xy;
    vec3 share = f0 * ab.x + vec3(f90 * ab.y);
    if (coat <= 0.0) {
        return share;
    }
    return share * (1.0 - coat * ae3d_shaders_lit_coat_fresnel(clamp(dot(coat_n, v), 0.001, 1.0)));
}

bool ae3d_shaders_lit_coat_leads(vec3 f0, float f90, float rough, float ndotv, float coat, float coat_rough, vec3 coat_n, vec3 v) {
    return ae3d_shaders_lit_coat_mirrors(coat, coat_rough, coat_n, v) > ae3d_shaders_lit_luminance(ae3d_shaders_lit_base_mirrors(f0, f90, rough, ndotv, coat, coat_n, v));
}

vec2 ae3d_shaders_lit_wet_lobes(float over, float film, float stones, float limit, float f0, float f90, float ndotv) {
    vec2 by_film = textureLod(brdf_lut, vec2(ndotv, film), 0.0).xy;
    vec2 by_stones = textureLod(brdf_lut, vec2(ndotv, stones), 0.0).xy;
    float films = over * (f0 * by_film.x + f90 * by_film.y);
    float share = films / max(films + (1.0 - over) * (f0 * by_stones.x + f90 * by_stones.y), 0.000001);
    float of_film = share * (1.0 - smoothstep(limit * 0.5, limit, max(material.wet_roughness, 0.08)));
    float of_stones = (1.0 - share) * (1.0 - smoothstep(limit * 0.5, limit, stones));
    float asked = of_film + of_stones;
    if (asked <= 0.0) {
        return vec2(stones, 0.0);
    }
    return vec2(mix(stones, film, of_film / asked), asked);
}

Lobe ae3d_shaders_lit_no_lobe() {
    return Lobe(vec3(0.0), vec3(0.0), 1.0, 0.0, 0.0, 1.0, 0, 0);
}

vec4 ae3d_shaders_lit_lobe_facet(vec3 n, vec3 v, vec3 face, vec3 side, vec3 up, float a, vec3 eye_at, float eye_shut, vec3 at, float f0, float f90) {
    float turn = 6.2831853 * at.x;
    float z = (1.0 - at.y) * (1.0 + eye_at.z) - eye_at.z;
    float ring = sqrt(clamp(1.0 - z * z, 0.0, 1.0));
    vec3 half_way = vec3(ring * cos(turn), ring * sin(turn), z) + eye_at;
    vec3 facet = normalize(side * (a * half_way.x) + up * (a * half_way.y) + n * max(half_way.z, 0.0001));
    vec3 way = reflect(-v, facet);
    if (dot(way, face) <= 0.0) {
        return vec4(way, 0.0);
    }
    float graze = 1.0 - clamp(dot(v, facet), 0.0, 1.0);
    float low = max(dot(way, n), 0.001);
    float shut = sqrt(1.0 + a * a * (1.0 / (low * low) - 1.0));
    return vec4(way, (f0 + (f90 - f0) * graze * graze * graze * graze * graze) * (1.0 + eye_shut) / (shut + eye_shut));
}

vec3 ae3d_shaders_lit_lobe_way(vec3 n, vec3 v, float rough, vec3 face, vec3 white, float f0, float f90) {
    vec3 side = normalize(cross(n, abs(n.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
    vec3 up = cross(side, n);
    float a = rough * rough;
    float nv = max(dot(v, n), 0.001);
    vec3 eye_at = normalize(vec3(a * dot(v, side), a * dot(v, up), nv));
    float eye_shut = sqrt(1.0 + a * a * (1.0 / (nv * nv) - 1.0));
    vec4 own = ae3d_shaders_lit_lobe_facet(n, v, face, side, up, a, eye_at, eye_shut, white, f0, f90);
    float edge = clamp(dot(v, face), 0.0, 1.0);
    float most = 1.0 - sqrt(max(0.5 - 0.5 * sqrt(1.0 - edge * edge), 0.0));
    if (own.w > 0.0 && white.z * (f0 + (f90 - f0) * most * most * most * most * most) < own.w) {
        return own.xyz;
    }
    vec3 taken = own.xyz - face * (2.0 * min(dot(own.xyz, face), 0.0));
    float held = 0.0;
    vec3 whose = vec3(floor(white.x * 16777216.0), floor(white.y * 16777216.0), floor(white.z * 1048576.0) * 8.0);
    float k = 1.0;
    while (k < 8.0) {
        vec3 at = ae3d_shaders_lit_cell_random(whose + vec3(0.0, 0.0, k));
        vec4 one = ae3d_shaders_lit_lobe_facet(n, v, face, side, up, a, eye_at, eye_shut, at, f0, f90);
        if (at.z * held < one.w) {
            taken = one.xyz;
            held = one.w;
        }
        k = k + 1.0;
    }
    if (white.z * held < own.w) {
        return own.xyz;
    }
    return taken;
}

vec3 ae3d_shaders_lit_even_noise(int salt) {
    vec2 at = floor(gl_FragCoord.xy);
    vec3 from = ae3d_shaders_lit_cell_random(vec3(at.x, at.y, float(salt)));
    float turn = float((eye.ray_frame % 1024));
    return vec3(fract(from.x + turn * 0.7548776662), fract(from.y + turn * 0.5698402910), fract(from.z + turn * 0.6180339887));
}

int ae3d_shaders_glows_glows_first() {
    return int(cuts[0].y) - 321;
}

int ae3d_shaders_glows_glows_count(int first) {
    return int(cuts[first].x);
}

Lobe ae3d_shaders_lit_lobe_of(vec3 n, vec3 v, float rough, float f0, float f90, float share) {
    if (rough < 0.05 || share <= 0.0) {
        return ae3d_shaders_lit_no_lobe();
    }
    int first = ae3d_shaders_glows_glows_first();
    return Lobe(n, v, rough, f0, f90, share, first, ae3d_shaders_glows_glows_count(first));
}

int ae3d_shaders_glows_glows_step(int count) {
    return max((count + 8 - 1) / 8, 1);
}

int ae3d_shaders_glows_glow_box(int first, int i) {
    return first + 1 + i * 5;
}

vec3 ae3d_shaders_glows_glow_near(vec3 gap, float far, vec3 mirror) {
    vec3 off = mirror * max(dot(gap, mirror), 0.0) - gap;
    return normalize(gap + off * min(far / max(length(off), 0.00001), 1.0));
}

float ae3d_shaders_glows_glow_share(float dense, float cover) {
    float x = dense * cover;
    return x / (1.0 + x);
}

float ae3d_shaders_glows_glow_shown(vec3 away, vec3 n, float deep) {
    float a = abs(dot(away, n));
    if (a <= abs(deep)) {
        return 0.0;
    }
    return a;
}

vec3 ae3d_shaders_glows_glow_way(int row, vec3 from, vec3 pick) {
    vec3 away = from - cuts[row].xyz;
    vec3 x = cuts[(row + 2)].xyz;
    vec3 y = cuts[(row + 3)].xyz;
    vec3 z = cuts[(row + 4)].xyz;
    vec3 nx = cross(y, z);
    vec3 ny = cross(z, x);
    vec3 nz = cross(x, y);
    float deep = dot(x, nx);
    float sx = ae3d_shaders_glows_glow_shown(away, nx, deep);
    float sy = ae3d_shaders_glows_glow_shown(away, ny, deep);
    float sz = ae3d_shaders_glows_glow_shown(away, nz, deep);
    float at = pick.x * (sx + sy + sz);
    float u = pick.y * 2.0 - 1.0;
    float v = pick.z * 2.0 - 1.0;
    vec3 place = z * (dot(away, nz) * deep < 0.0 ? 0.0 - 1.0 : 1.0) + x * u + y * v;
    if (at < sx) {
        place = x * (dot(away, nx) * deep < 0.0 ? 0.0 - 1.0 : 1.0) + y * u + z * v;
    } else if (at < sx + sy) {
        place = y * (dot(away, ny) * deep < 0.0 ? 0.0 - 1.0 : 1.0) + z * u + x * v;
    }
    return normalize(place - away);
}

vec3 ae3d_shaders_lit_mirror_specular(vec3 n, vec3 v, vec3 l, vec3 f0, float f90, float rough) {
    vec3 h = normalize(v + l);
    vec3 f = ae3d_shaders_lit_fresnel_schlick(clamp(dot(v, h), 0.0, 1.0), f0, f90);
    return f * (ae3d_shaders_lit_distribution_ggx(n, h, rough) * ae3d_shaders_lit_visibility_smith(max(dot(n, v), 0.0), max(dot(n, l), 0.0), rough));
}

float ae3d_shaders_lit_lobe_dense(Lobe lobe, vec3 way) {
    float low = dot(lobe.n, way);
    if (low <= 0.0) {
        return 0.0;
    }
    return ae3d_shaders_lit_mirror_specular(lobe.n, lobe.v, way, vec3(lobe.f0), lobe.f90, lobe.rough).x * low / lobe.share;
}

float ae3d_shaders_glows_glow_safe(float x) {
    if (abs(x) < 0.0000000001) {
        return 0.0000000001;
    }
    return x;
}

BoxSeen ae3d_shaders_glows_glow_cover(int row, vec3 from, vec3 dir) {
    vec3 away = from - cuts[row].xyz;
    vec3 x = cuts[(row + 2)].xyz;
    vec3 y = cuts[(row + 3)].xyz;
    vec3 z = cuts[(row + 4)].xyz;
    vec3 nx = cross(y, z);
    vec3 ny = cross(z, x);
    vec3 nz = cross(x, y);
    float deep = dot(x, nx);
    vec3 here = vec3(dot(away, nx), dot(away, ny), dot(away, nz)) / deep;
    vec3 goes = vec3(ae3d_shaders_glows_glow_safe(dot(dir, nx) / deep), ae3d_shaders_glows_glow_safe(dot(dir, ny) / deep), ae3d_shaders_glows_glow_safe(dot(dir, nz) / deep));
    vec3 middle = vec3(0.0 - here.x / goes.x, 0.0 - here.y / goes.y, 0.0 - here.z / goes.z);
    vec3 half_way = vec3(1.0 / abs(goes.x), 1.0 / abs(goes.y), 1.0 / abs(goes.z));
    vec3 near = middle - half_way;
    vec3 far = middle + half_way;
    float into = max(near.x, max(near.y, near.z));
    float outof = min(far.x, min(far.y, far.z));
    if (into <= 0.0 || outof < into) {
        return BoxSeen(0.0, 0.0, 0.0);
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
        return BoxSeen(0.0, into, outof);
    }
    return BoxSeen(4.0 * leans * abs(deep) * (sx + sy + sz) / (shows * into * into), into, outof);
}

vec2 ae3d_shaders_lit_corner_place(vec4 places, vec2 bary) {
    int a = int(places.x);
    int b = int(places.y);
    int c = int(places.z);
    int d = int(places.w);
    vec2 first = vec2(float((a & 65535)), float(((a >> 16) + ((b & 255) << 8))));
    vec2 second = vec2(float((b >> 8)), float((c & 65535)));
    vec2 third = vec2(float(((c >> 16) + ((d & 255) << 8))), float((d >> 8)));
    return (first * (1.0 - bary.x - bary.y) + second * bary.x + third * bary.y) / 65535.0;
}

vec3 ae3d_shaders_skyprobe_oct_decode(vec2 p) {
    vec3 d = vec3(p.x, 1.0 - abs(p.x) - abs(p.y), p.y);
    if (d.y < 0.0) {
        d = vec3((1.0 - abs(d.z)) * (d.x >= 0.0 ? 1.0 : -1.0), d.y, (1.0 - abs(d.x)) * (d.z >= 0.0 ? 1.0 : -1.0));
    }
    return normalize(d);
}

vec3 ae3d_shaders_lit_packed_normal(int word, int levels) {
    int steps = levels + 1;
    return ae3d_shaders_skyprobe_oct_decode(vec2(float((word % steps)), float((word / steps))) * (2.0 / float(levels)) - vec2(1.0));
}

vec3 ae3d_shaders_lit_picture_texel(int first, int texel) {
    int word = int(cuts[(first + (texel >> 2))][(texel & 3)]);
    vec3 root = vec3(float((word & 255)), float((word >> 8 & 255)), float((word >> 16))) / 255.0;
    return root * root;
}

vec3 ae3d_shaders_lit_small_picture(int start, int size, vec2 uv, float wide) {
    int w = size & 255;
    int h = size >> 8 & 255;
    int first = start;
    int level = clamp(int((log2(max(wide * max(float(w), float(h)), 1.0)) + 0.5)), 0, size >> 16);
    for (int i = 0; i < level; i += 1) {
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
    return mix(mix(ae3d_shaders_lit_picture_texel(first, over + left), ae3d_shaders_lit_picture_texel(first, over + right), fx), mix(ae3d_shaders_lit_picture_texel(first, under + left), ae3d_shaders_lit_picture_texel(first, under + right), fx), fract(y));
}

vec4 ae3d_shaders_lit_glow_met(vec3 origin, vec3 dir, vec2 across, int own) {
    rayQueryEXT q;
    rayQueryInitializeEXT(q, scene, uint(0), uint(4), origin, 0.004, dir, (ae_held5 ? 0.0 : reflections.reach));
    while (rayQueryProceedEXT(q)) {
        if ((rayQueryGetIntersectionTypeEXT(q, false) == gl_RayQueryCandidateIntersectionTriangleEXT)) {
            if (!ae3d_shaders_lit_cut_through(rayQueryGetIntersectionInstanceCustomIndexEXT(q, false), rayQueryGetIntersectionPrimitiveIndexEXT(q, false), rayQueryGetIntersectionBarycentricsEXT(q, false))) {
                rayQueryConfirmIntersectionEXT(q);
            }
        }
    }
    vec4 none_met = vec4(vec3(0.0, 0.0, 0.0), -1.0);
    if (!(rayQueryGetIntersectionTypeEXT(q, true) != gl_RayQueryCommittedIntersectionNoneEXT)) {
        return none_met;
    }
    vec4 entry = cuts[rayQueryGetIntersectionInstanceCustomIndexEXT(q, true)];
    if (entry.z <= 0.0) {
        return none_met;
    }
    int each = entry.w < 0.0 ? 2 : 1;
    int row = int(abs(entry.w)) + rayQueryGetIntersectionPrimitiveIndexEXT(q, true) * each;
    int tail = int(cuts[row].w);
    if (int(entry.z) + (tail & 63) * 2 * each != own) {
        return none_met;
    }
    vec3 glow = cuts[(own + 1)].xyz;
    float t = rayQueryGetIntersectionTEXT(q, true);
    if (each == 2) {
        vec4 worn = cuts[(own + 2)];
        if (worn.w > 0.0) {
            vec4 over = cuts[(own + 3)];
            vec2 at = ae3d_shaders_lit_corner_place(cuts[(row + 1)], rayQueryGetIntersectionBarycentricsEXT(q, true)) * over.xy;
            vec3 facet = normalize(ae3d_shaders_lit_packed_normal(tail >> 6, 511) * mat3(rayQueryGetIntersectionWorldToObjectEXT(q, true)));
            float wide = (across.x + across.y * t) * over.z / sqrt(max(abs(dot(facet, dir)), 0.05));
            glow = glow * ae3d_shaders_lit_small_picture(int((entry.y + worn.z)), int(worn.w), at, wide);
        }
    }
    return vec4(glow, t);
}

float ae3d_shaders_lit_fog_beyond(vec3 dir, float far) {
    if (weather.fog == 0) {
        return 0.0;
    }
    float eyes = distance(FragPos, eye.position);
    float rays = far;
    if (weather.fog_height.y > 0.0) {
        eyes = eyes * ae3d_shaders_lit_fog_height_share(eye.position, FragPos);
        rays = rays * ae3d_shaders_lit_fog_height_share(FragPos, FragPos + dir * far);
    }
    float h1 = smoothstep(weather.fog_start, weather.fog_end, eyes) * weather.fog_intensity;
    float h12 = smoothstep(weather.fog_start, weather.fog_end, eyes + rays) * weather.fog_intensity;
    return clamp((h12 - h1) / max(1.0 - h1, 0.0001), 0.0, 1.0);
}

vec4 ae3d_shaders_lit_air_column(int row, float fx, float fz) {
    return mix(mix(cluster_lights[row], cluster_lights[(row + 1)], fx), mix(cluster_lights[(row + 48)], cluster_lights[(row + 49)], fx), fz);
}

float ae3d_shaders_lit_air_layer(vec4 air, float from, float to) {
    if (air.x <= 0.0) {
        return 0.0;
    }
    float middle = air.y / air.x;
    float half_deep = sqrt(max((air.z / air.x - middle * middle) * 5.0, 0.0625));
    float under = clamp((from - middle) / half_deep * 0.5 + 0.5, 0.0, 1.0);
    float over = clamp((to - middle) / half_deep * 0.5 + 0.5, 0.0, 1.0);
    return air.x * (over * over * (3.0 - 2.0 * over) - under * under * (3.0 - 2.0 * under)) / (to - from);
}

AirSeen ae3d_shaders_lit_air_between(vec3 dir, float far) {
    float rise = abs(dir.y) < 0.000001 ? 0.000001 : dir.y;
    float t0 = (reflections.air_low.y + reflections.air_cell.z - FragPos.y) / rise;
    float t1 = (reflections.air_low.y + reflections.air_cell.y - FragPos.y) / rise;
    float goes_in = max(min(t0, t1), 0.0);
    float comes_out = min(max(t0, t1), far);
    if (comes_out <= goes_in) {
        return AirSeen(1.0, 0.0);
    }
    vec2 level = vec2(abs(dir.x) < 0.000001 ? 0.000001 : dir.x, abs(dir.z) < 0.000001 ? 0.000001 : dir.z);
    vec2 aside = vec2(FragPos.x - reflections.air_low.x, FragPos.z - reflections.air_low.z) - vec2(reflections.air_cell.x * 96.0);
    float level_run = length(level);
    vec2 here = abs(aside + level * goes_in);
    vec2 there = abs(aside + level * comes_out);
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
    vec2 s0 = (vec2(0.0 - side * 23.5) - aside) / level;
    vec2 s1 = (vec2(side * 23.5) - aside) / level;
    goes_in = max(goes_in, max(min(s0.x, s1.x), min(s0.y, s1.y)));
    comes_out = min(comes_out, min(max(s0.x, s1.x), max(s0.y, s1.y)));
    if (comes_out <= goes_in) {
        return AirSeen(1.0, 0.0);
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
        vec2 ground = (aside + level * along) / side + vec2(23.5);
        float gx = clamp(ground.x, 0.0, 46.999);
        float gz = clamp(ground.y, 0.0, 46.999);
        int row = first + int(floor(gz)) * 48 + int(floor(gx));
        float high = FragPos.y + dir.y * along - reflections.air_low.y;
        vec4 air = ae3d_shaders_lit_air_column(row, fract(gx), fract(gz));
        float depth = ae3d_shaders_lit_air_layer(air, high - half_tall, high + half_tall);
        if (reflections.air_cell.w > 1.5 && air.w > 0.0) {
            depth = depth + ae3d_shaders_lit_air_layer(ae3d_shaders_lit_air_column(row + 6912, fract(gx), fract(gz)), high - half_tall, high + half_tall);
        }
        float was = left;
        left = left * exp(0.0 - depth * pace);
        stands = stands + (was - left) * along;
    }
    return AirSeen(left, stands / max(1.0 - left, 0.000001));
}

Mirrored ae3d_shaders_lit_glow_light(Lobe lobe, vec3 n, float spread, float cone, float seen) {
    Mirrored nothing = Mirrored(vec4(0.0), 65504.0);
    vec3 origin = FragPos + n * 0.004;
    vec3 mirror = reflect(-lobe.v, lobe.n);
    float a = lobe.rough * lobe.rough;
    float nv = max(dot(lobe.n, lobe.v), 0.001);
    float alike = 0.5 / (nv + sqrt(a * a + (1.0 - a * a) * nv * nv));
    float all = 0.0;
    float gives = 0.0;
    int taken = -1;
    vec3 white = ae3d_shaders_lit_even_noise(3);
    float pick = white.x;
    int step_by = ae3d_shaders_glows_glows_step(lobe.count);
    float parts = float(step_by);
    for (int k = 0; k < 8; k += 1) {
        int i = int((white.z * parts)) + k * step_by;
        if (i >= lobe.count) {
            break;
        }
        int row = ae3d_shaders_glows_glow_box(lobe.first, i);
        vec4 ball = cuts[row];
        vec3 gap = ball.xyz - origin;
        if (dot(gap, lobe.n) <= -ball.w) {
            continue;
        }
        vec3 way = ae3d_shaders_glows_glow_near(gap, ball.w, mirror);
        float dense = alike * ae3d_shaders_lit_distribution_ggx(lobe.n, normalize(lobe.v + way), lobe.rough);
        vec4 told = cuts[(row + 1)];
        float one = told.y * ae3d_shaders_glows_glow_share(dense, parts * told.x / max(dot(gap, gap), ball.w * ball.w));
        if (one <= 0.0) {
            continue;
        }
        all = all + one;
        float chance = one / all;
        if (pick < chance) {
            taken = row;
            gives = one;
            pick = pick / chance;
        } else {
            pick = (pick - chance) / (1.0 - chance);
        }
    }
    if (taken < 0) {
        return nothing;
    }
    float often = min(all * seen, 1.0);
    if (white.y >= often) {
        return nothing;
    }
    vec3 dir = ae3d_shaders_glows_glow_way(taken, origin, ae3d_shaders_lit_even_noise(4));
    if (dot(dir, n) <= 0.0) {
        return nothing;
    }
    float dense_there = ae3d_shaders_lit_lobe_dense(lobe, dir);
    BoxSeen box = ae3d_shaders_glows_glow_cover(taken, origin, dir);
    if (dense_there <= 0.0 || box.cover <= 0.0) {
        return nothing;
    }
    vec4 met = ae3d_shaders_lit_glow_met(origin, dir, vec2(distance(FragPos, eye.position) * cone, cone + spread * spread), int(cuts[(taken + 1)].z));
    if (met.w < 0.0) {
        return nothing;
    }
    float there = (1.0 - smoothstep((ae_held5 ? 0.0 : reflections.reach) * 0.85, (ae_held5 ? 0.0 : reflections.reach), met.w)) * (1.0 - ae3d_shaders_lit_fog_beyond(dir, met.w));
    if (reflections.air_cell.w > 0.0) {
        there = there * ae3d_shaders_lit_air_between(dir, met.w).left;
    }
    return Mirrored(vec4(met.xyz * (ae3d_shaders_glows_glow_share(dense_there, box.cover * parts) * all / (gives * often) * there), there), met.w);
}

float ae3d_shaders_lit_glow_left(Lobe lobe, int own, vec3 from, vec3 dir, float t) {
    for (int i = 0; i < lobe.count; i += 1) {
        int row = ae3d_shaders_glows_glow_box(lobe.first, i);
        if (int(cuts[(row + 1)].z) != own) {
            continue;
        }
        BoxSeen box = ae3d_shaders_glows_glow_cover(row, from, dir);
        float slack = cuts[row].w * 0.01;
        if (box.cover > 0.0 && t > box.into - slack && t < box.outof + slack) {
            return ae3d_shaders_glows_glow_share(ae3d_shaders_lit_lobe_dense(lobe, dir), box.cover * float(ae3d_shaders_glows_glows_step(lobe.count)));
        }
    }
    return 1.0;
}

vec4 ae3d_shaders_lit_probes_reflection(vec3 p, vec3 r, float rough) {
    float level = clamp(rough, 0.0, 1.0) * (6.0 - 1.0);
    vec3 found = vec3(0.0);
    float left = 1.0;
    for (int k = 0; k < 8; k += 1) {
        if (k < reflections.count && left > 0.001) {
            vec3 lo = reflections.low[k].xyz;
            vec3 hi = reflections.high[k].xyz;
            float inside = min(min(min(p.x - lo.x, hi.x - p.x), min(p.y - lo.y, hi.y - p.y)), min(p.z - lo.z, hi.z - p.z));
            if (inside > 0.0) {
                float w = clamp(inside / max(reflections.at[k].w, 0.0001), 0.0, 1.0);
                vec3 safe = vec3(ae3d_shaders_lit_sign_or_one(r.x) * max(abs(r.x), 0.00001), ae3d_shaders_lit_sign_or_one(r.y) * max(abs(r.y), 0.00001), ae3d_shaders_lit_sign_or_one(r.z) * max(abs(r.z), 0.00001));
                vec3 far = max((hi - p) / safe, (lo - p) / safe);
                float reach = min(min(far.x, far.y), far.z);
                vec3 d = normalize(p + r * reach - reflections.at[k].xyz);
                vec3 c = textureLod(reflection_maps, vec3(ae3d_shaders_lit_oct_uv(d, 256.0), reflections.low[k].w), level).rgb;
                found = found + c * (w * left);
                left = left * (1.0 - w);
            }
        }
    }
    return vec4(found, left);
}

vec3 ae3d_shaders_lit_scene_reflection(vec3 p, vec3 r, float rough) {
    vec3 sky = ae3d_shaders_lit_sky_reflection(r, rough);
    if (reflections.count <= 0) {
        return sky;
    }
    vec4 probed = ae3d_shaders_lit_probes_reflection(p, r, rough);
    return probed.xyz + sky * probed.w;
}

vec4 ae3d_shaders_lit_mirror_hit(vec3 n, vec3 dir, Lobe lobe, float spread, vec2 across) {
    vec3 origin = FragPos + n * 0.004;
    rayQueryEXT q;
    rayQueryInitializeEXT(q, scene, uint(0), uint(4), origin, 0.004, dir, (ae_held5 ? 0.0 : reflections.reach));
    while (rayQueryProceedEXT(q)) {
        if ((rayQueryGetIntersectionTypeEXT(q, false) == gl_RayQueryCandidateIntersectionTriangleEXT)) {
            if (!ae3d_shaders_lit_cut_through(rayQueryGetIntersectionInstanceCustomIndexEXT(q, false), rayQueryGetIntersectionPrimitiveIndexEXT(q, false), rayQueryGetIntersectionBarycentricsEXT(q, false))) {
                rayQueryConfirmIntersectionEXT(q);
            }
        }
    }
    if (!(rayQueryGetIntersectionTypeEXT(q, true) != gl_RayQueryCommittedIntersectionNoneEXT)) {
        return vec4(vec3(0.0, 0.0, 0.0), -1.0);
    }
    vec4 entry = cuts[rayQueryGetIntersectionInstanceCustomIndexEXT(q, true)];
    if (entry.z <= 0.0) {
        return vec4(vec3(0.0, 0.0, 0.0), -1.0);
    }
    int each = entry.w < 0.0 ? 2 : 1;
    int row = int(abs(entry.w)) + rayQueryGetIntersectionPrimitiveIndexEXT(q, true) * each;
    vec4 corners = cuts[row];
    int tail = int(corners.w);
    int own = int(entry.z) + (tail & 63) * 2 * each;
    vec4 surface = cuts[own];
    vec4 glow = cuts[(own + 1)];
    vec3 facet = normalize(ae3d_shaders_lit_packed_normal(tail >> 6, 511) * mat3(rayQueryGetIntersectionWorldToObjectEXT(q, true)));
    vec2 bary = rayQueryGetIntersectionBarycentricsEXT(q, true);
    vec3 local_n = ae3d_shaders_lit_packed_normal(int(corners.x), 4095) * (1.0 - bary.x - bary.y) + ae3d_shaders_lit_packed_normal(int(corners.y), 4095) * bary.x + ae3d_shaders_lit_packed_normal(int(corners.z), 4095) * bary.y;
    vec3 normal = normalize(local_n * mat3(rayQueryGetIntersectionWorldToObjectEXT(q, true)));
    if (dot(facet, dir) > 0.0) {
        facet = -facet;
        normal = -normal;
    }
    if (dot(normal, dir) >= 0.0) {
        normal = facet;
    }
    float t = rayQueryGetIntersectionTEXT(q, true);
    if (each == 2) {
        vec4 worn = cuts[(own + 2)];
        if (worn.y + worn.w > 0.0) {
            vec4 over = cuts[(own + 3)];
            vec2 at = ae3d_shaders_lit_corner_place(cuts[(row + 1)], bary) * over.xy;
            float wide = (across.x + across.y * t) * over.z / sqrt(max(abs(dot(facet, dir)), 0.05));
            if (worn.y > 0.0) {
                surface = vec4(surface.xyz * ae3d_shaders_lit_small_picture(int((entry.y + worn.x)), int(worn.y), at, wide), surface.w);
            }
            if (worn.w > 0.0) {
                glow = vec4(glow.xyz * ae3d_shaders_lit_small_picture(int((entry.y + worn.z)), int(worn.w), at, wide), glow.w);
            }
        }
    }
    vec3 hit = origin + dir * t + facet * 0.004;
    vec3 light = textureLod(sky_irradiance, ae3d_shaders_lit_oct_uv(normal, 16.0), 0.0).rgb;
    int gloss = int(glow.w);
    float rough = float((gloss & 255)) / 255.0;
    float head_on = float((gloss >> 8 & 255)) / 255.0;
    vec3 f0 = mix(vec3(head_on * head_on), surface.xyz, surface.w);
    float f90 = 1.0 - float((gloss >> 16)) / 255.0 * (1.0 - surface.w);
    float width = clamp(sqrt(rough * rough + spread * spread), 0.08, 1.0);
    vec3 spec = vec3(0.0);
    if (world.light_count > 0 && world.lights[0].kind == 1 && world.lights[0].intensity > 0.0) {
        vec3 toward = normalize(world.lights[0].direction);
        float facing = dot(normal, toward);
        if (facing > 0.0 && (dot(facet, toward) <= 0.0 || !ae3d_shaders_lit_ray_hit(hit, 0.004, toward, 10000.0))) {
            vec3 sun = world.lights[0].colour * ae3d_shaders_lit_kelvin_to_rgb(world.lights[0].temperature) * (world.lights[0].intensity * facing);
            light = light + sun;
            spec = spec + sun * ae3d_shaders_lit_mirror_specular(normal, -dir, toward, f0, f90, width);
        }
    }
    for (int i = 0; i < reflections.lamp_limit; i += 1) {
        ClusterLamp cl = ae3d_shaders_lit_clustered_light(i);
        WorldLight lamp = cl.light;
        vec3 gap = lamp.position - hit;
        float dist = length(gap);
        if (dist <= 0.008 || dist >= cl.reach) {
            continue;
        }
        vec3 toward_lamp = gap / dist;
        float cosine = dot(normal, toward_lamp);
        if (cosine <= 0.0) {
            continue;
        }
        float power = lamp.intensity * cosine / max(lamp.constant + lamp.linear * dist + lamp.quadratic * dist * dist, 0.0001);
        if (lamp.kind == 2) {
            power = power * smoothstep(lamp.cos_outer, lamp.cos_inner, dot(-toward_lamp, normalize(lamp.direction)));
        }
        if (power > 0.0 && (dot(facet, toward_lamp) <= 0.0 || !ae3d_shaders_lit_ray_hit(hit, 0.004, toward_lamp, dist - 0.004))) {
            vec3 incoming = lamp.colour * ae3d_shaders_lit_kelvin_to_rgb(lamp.temperature) * power;
            light = light + incoming;
            spec = spec + incoming * ae3d_shaders_lit_mirror_specular(normal, -dir, toward_lamp, f0, f90, width);
        }
    }
    vec3 shines = glow.xyz;
    if (lobe.count > 0 && glow.x + glow.y + glow.z > 0.0) {
        shines = shines * ae3d_shaders_lit_glow_left(lobe, own, origin, dir, t);
    }
    vec3 radiance = spec + shines + surface.xyz * light * ((1.0 - surface.w) / 3.14159265);
    if (surface.w > 0.0) {
        vec3 env = ae3d_shaders_lit_scene_reflection(hit, reflect(dir, normal), width);
        radiance = radiance + env * surface.xyz * surface.w;
    }
    return vec4(radiance, t);
}

vec3 ae3d_shaders_lit_air_lit(vec3 q, vec3 dir, float left) {
    float whole = -log(max(left, 0.02));
    vec3 light = ae3d_shaders_lit_sky_all_round();
    if (probes.on != 0) {
        light = ae3d_shaders_lit_probed_in_air(false, q, -dir, light);
    }
    light = light / 3.14159265;
    if (world.light_count > 0 && world.lights[0].intensity > 0.0) {
        vec3 toward = world.lights[0].direction;
        float far = 10000.0;
        if (world.lights[0].kind != 1) {
            toward = world.lights[0].position - q;
            far = max(length(toward) - 0.6, 0.05);
        }
        if (!ae3d_shaders_lit_ray_hit(q, 0.01, normalize(toward), far)) {
            light = light + ae3d_shaders_lit_scattered_light(world.lights[0], q) * ae3d_shaders_lit_smoke_sent(0.5 * whole, whole, dot(dir, normalize(toward)));
        }
    }
    float most = 0.0;
    vec3 brightest = vec3(0.0);
    vec3 place = q;
    for (int i = 0; i < reflections.lamp_limit; i += 1) {
        ClusterLamp cl = ae3d_shaders_lit_clustered_light(i);
        float dist = distance(cl.light.position, q);
        if (dist >= cl.reach) {
            continue;
        }
        vec3 lamp = ae3d_shaders_lit_scattered_light(cl.light, q) * (1.0 - smoothstep(0.75 * cl.reach, cl.reach, dist));
        lamp = lamp * ae3d_shaders_lit_smoke_sent(0.5 * whole, whole, dot(dir, (cl.light.position - q) / max(dist, 0.0001)));
        light = light + lamp;
        float gives = dot(lamp, vec3(0.333));
        if (gives > most) {
            most = gives;
            brightest = lamp;
            place = cl.light.position;
        }
    }
    if (most > eye.least_light) {
        vec3 gap = place - q;
        float dist = length(gap);
        if (dist > 0.05 && ae3d_shaders_lit_ray_hit(q, 0.01, gap / dist, max(dist - 0.6, 0.05))) {
            light = light - brightest;
        }
    }
    return max(light, vec3(0.0));
}

Mirrored ae3d_shaders_lit_mirror_light(vec3 n, vec3 dir, Lobe lobe, float spread, float cone) {
    vec4 met = ae3d_shaders_lit_mirror_hit(n, dir, lobe, spread, vec2(distance(FragPos, eye.position) * cone, cone + spread * spread));
    float far = met.w;
    float there = 1.0 - smoothstep((ae_held5 ? 0.0 : reflections.reach) * 0.85, (ae_held5 ? 0.0 : reflections.reach), far);
    if (far < 0.0) {
        far = (ae_held5 ? 0.0 : reflections.reach);
        there = 0.0;
    }
    vec3 light = met.xyz;
    float stands = 65504.0;
    if (there > 0.0) {
        stands = far;
    }
    if (weather.fog != 0 && there > 0.0) {
        light = mix(light, ae3d_shaders_lit_fog_light(dir), ae3d_shaders_lit_fog_beyond(dir, far));
    }
    if (reflections.air_cell.w > 0.0) {
        AirSeen seen = ae3d_shaders_lit_air_between(dir, far);
        float through = seen.left;
        if (through < 0.998) {
            vec3 cloud = ae3d_shaders_lit_air_lit(FragPos + dir * seen.at, dir, through);
            float hidden = 1.0 - through;
            if (hidden > 0.5) {
                stands = seen.at;
            }
            float left = through * there;
            there = hidden + left;
            light = (cloud * reflections.air_colour.xyz * hidden + light * left) / there;
        }
    }
    return Mirrored(vec4(light, there), stands);
}

vec4 ae3d_shaders_lit_drop_way(OnGlass drop, vec3 view_dir, vec2 shift) {
    vec2 at = drop.off + shift * drop.pixel;
    float r = max(length(at), 0.0001);
    float lean = min(min(r, 1.0) * drop.steep, 0.98);
    float cosi = clamp(dot(drop.face, view_dir), 0.0, 1.0);
    vec3 water = drop.face * (cosi / 1.333 - sqrt(1.0 - (1.0 - cosi * cosi) / 1.776889)) - view_dir / 1.333;
    vec3 cap = normalize((drop.u_way * at.x + drop.v_way * at.y) * (lean / r) - drop.face * sqrt(1.0 - lean * lean));
    float c = dot(water, cap);
    float leaves = 1.0 - 1.776889 * (1.0 - c * c);
    if (c <= 0.0 || leaves <= 0.0) {
        return vec4(normalize(water - cap * c), 0.0);
    }
    float cosine = sqrt(leaves);
    return vec4(normalize(water * 1.333 + cap * (cosine - 1.333 * c)), 0.98 * (1.0 - pow(1.0 - cosine, 5.0)));
}

vec3 ae3d_shaders_lit_sky_irradiance(vec3 n) {
    return texture(sky_irradiance, ae3d_shaders_lit_oct_uv(n, 16.0)).rgb;
}

vec3 ae3d_shaders_lit_sky_seen_reflection(vec3 r, float rough, float ndotv, vec3 around, vec3 open_r, float over, float open_up) {
    float seen_r = ae3d_shaders_lit_luminance(around) / max(ae3d_shaders_lit_luminance(open_r), 0.0001);
    float seen_up = over / max(open_up, 0.0001);
    float seen = clamp(max(seen_r, seen_up), 0.0, 1.0);
    float kept = clamp(pow(ndotv + seen, exp2(-16.0 * rough - 1.0)) - 1.0 + seen, 0.0, 1.0);
    vec3 sky = ae3d_shaders_lit_sky_reflection(r, rough);
    if (reflections.count <= 0) {
        return mix(around / 3.14159265, sky, kept);
    }
    vec4 probed = ae3d_shaders_lit_probes_reflection(FragPos, r, rough);
    return probed.xyz + mix(around / 3.14159265, sky, kept) * probed.w;
}

SkyProbed ae3d_shaders_lit_sky_lit_probed(int coated, vec4 bounce, vec3 n, vec3 v, vec3 about, vec3 albedo, vec3 f0, float f90, float rough, float metal, float ndotv, vec3 again) {
    if (world.gi_off != 0) {
        return SkyProbed(vec3(0.0), vec3(0.0), 0.0, 0.0, vec3(0.0));
    }
    vec3 f = f0 + (max(vec3((1.0 - rough) * f90), f0) - f0) * pow(1.0 - ndotv, 5.0);
    vec3 kd = (vec3(1.0) - f) * (1.0 - metal);
    vec3 r = reflect(-v, about);
    vec3 irradiance = ae3d_shaders_lit_sky_irradiance(n);
    vec3 open_r = ae3d_shaders_lit_sky_irradiance(r);
    float open_up = ae3d_shaders_lit_luminance(ae3d_shaders_lit_sky_irradiance(vec3(0.0, 1.0, 0.0)));
    vec3 around = open_r;
    float over = open_up;
    if (probes.on != 0) {
        int mirrors = coated != 0 || shading.ibl != 0 && bounce.w < 1.0 ? 1 : 0;
        Probed found = ae3d_shaders_lit_ddgi_irradiance(FragPos, n, v, r, 1, mirrors, irradiance, open_r, open_up);
        irradiance = found.irradiance;
        around = found.reflected;
        over = found.overhead;
    }
    if ((ae_held2 ? vec4(0.0) : material.diffuse_transmission).w > 0.0) {
        vec3 behind = ae3d_shaders_lit_sky_irradiance(-n);
        if (probes.on != 0) {
            Probed back = ae3d_shaders_lit_ddgi_irradiance(FragPos, -n, v, r, 1, 0, behind, open_r, open_up);
            behind = back.irradiance;
        }
        irradiance = irradiance * (1.0 - (ae_held2 ? vec4(0.0) : material.diffuse_transmission).w) + behind * (ae_held2 ? vec4(0.0) : material.diffuse_transmission).xyz * (ae_held2 ? vec4(0.0) : material.diffuse_transmission).w;
    }
    vec3 diffuse = kd * albedo * irradiance / 3.14159265;
    if (shading.ibl == 0) {
        return SkyProbed(diffuse, around, over, ae3d_shaders_lit_luminance(diffuse), vec3(0.0));
    }
    vec2 ab = texture(brdf_lut, vec2(ndotv, rough)).xy;
    vec3 reflected = bounce.xyz;
    if (bounce.w < 1.0) {
        vec3 sky = ae3d_shaders_lit_sky_seen_reflection(r, rough, ndotv, around, open_r, over, open_up);
        reflected = mix(sky, bounce.xyz, bounce.w);
    }
    vec3 specular = reflected * (f0 * ab.x + vec3(f90 * ab.y));
    return SkyProbed(diffuse + specular * again * shading.ibl_intensity, around, over, ae3d_shaders_lit_luminance(diffuse), reflected);
}

vec3 ae3d_shaders_lit_coat_sky(vec4 bounce, vec3 base, vec3 v, vec3 coat_n, float coat, float coat_rough) {
    if (coat <= 0.0 || world.gi_off != 0) {
        return base;
    }
    float nv = clamp(dot(coat_n, v), 0.001, 1.0);
    vec3 covered = base * (1.0 - coat * ae3d_shaders_lit_coat_fresnel(nv));
    if (shading.ibl == 0) {
        return covered;
    }
    vec2 ab = texture(brdf_lut, vec2(nv, coat_rough)).xy;
    vec3 seen = mix(ae3d_shaders_lit_scene_reflection(FragPos, reflect(-v, coat_n), coat_rough), bounce.xyz, bounce.w);
    return covered + seen * ((0.04 * ab.x + ab.y) * coat * shading.ibl_intensity);
}

vec3 ae3d_shaders_lit_coat_sky_probed(vec4 bounce, SkyProbed under, int same_face, vec3 v, vec3 coat_n, float coat, float coat_rough) {
    if (probes.on == 0 || coat <= 0.0 || world.gi_off != 0 || shading.ibl == 0) {
        return ae3d_shaders_lit_coat_sky(bounce, under.light, v, coat_n, coat, coat_rough);
    }
    float nv = clamp(dot(coat_n, v), 0.001, 1.0);
    vec3 covered = under.light * (1.0 - coat * ae3d_shaders_lit_coat_fresnel(nv));
    vec2 ab = texture(brdf_lut, vec2(nv, coat_rough)).xy;
    vec3 reflected = bounce.xyz;
    if (bounce.w < 1.0) {
        vec3 r = reflect(-v, coat_n);
        vec3 open_r = ae3d_shaders_lit_sky_irradiance(r);
        float open_up = ae3d_shaders_lit_luminance(ae3d_shaders_lit_sky_irradiance(vec3(0.0, 1.0, 0.0)));
        vec3 around = under.around;
        float over = under.over;
        if (same_face == 0) {
            Probed found = ae3d_shaders_lit_ddgi_irradiance(FragPos, coat_n, v, r, 0, 1, open_r, open_r, open_up);
            around = found.reflected;
            over = found.overhead;
        }
        vec3 sky = ae3d_shaders_lit_sky_seen_reflection(r, coat_rough, nv, around, open_r, over, open_up);
        reflected = mix(sky, bounce.xyz, bounce.w);
    }
    return covered + reflected * ((0.04 * ab.x + ab.y) * coat * shading.ibl_intensity);
}

float ae3d_shaders_lit_caustic_web(vec2 uv, float t) {
    vec2 drift = vec2(0.7, 0.3) * shading.caustics_speed * t;
    float a = ae3d_shaders_lit_perlin_noise3d(vec3(uv + drift, t * shading.caustics_speed * 0.5));
    float b = ae3d_shaders_lit_perlin_noise3d(vec3(uv * 1.7 - drift * 0.8, t * shading.caustics_speed * 0.4 + 5.3));
    return pow(clamp(1.0 - abs(a - b) * 3.0, 0.0, 1.0), 8.0);
}

vec3 ae3d_shaders_lit_caustic_light(vec3 world_pos, vec3 norm) {
    if ((ae_held2 ? 0 : shading.caustics) == 0) {
        return vec3(0.0);
    }
    float depth = shading.caustics_water_level - world_pos.y;
    if (depth <= 0.0) {
        return vec3(0.0);
    }
    vec2 uv = world_pos.xz * shading.caustics_scale;
    float t = world.time;
    vec2 fringe = vec2(0.006, 0.004);
    float red = ae3d_shaders_lit_caustic_web(uv + fringe, t) + 0.5 * ae3d_shaders_lit_caustic_web(uv * 2.3 + fringe * 2.0 + vec2(11.0), t);
    float green = ae3d_shaders_lit_caustic_web(uv, t) + 0.5 * ae3d_shaders_lit_caustic_web(uv * 2.3 + vec2(11.0), t);
    float blue = ae3d_shaders_lit_caustic_web(uv - fringe, t) + 0.5 * ae3d_shaders_lit_caustic_web(uv * 2.3 - fringe * 2.0 + vec2(11.0), t);
    vec3 web = vec3(red, green, blue);
    float facing = clamp(norm.y, 0.0, 1.0);
    float attenuation = exp(-depth / max(shading.caustics_depth, 0.001));
    vec3 key = world.lights[0].colour * ae3d_shaders_lit_kelvin_to_rgb(world.lights[0].temperature);
    return key * world.lights[0].intensity * web * facing * attenuation * shading.caustics_intensity;
}

float ae3d_shaders_lit_ember_hash(vec3 c) {
    return ae3d_shaders_lit_cloud_hash(c);
}

float ae3d_shaders_lit_ember_noise(vec3 p) {
    vec3 i = floor(p);
    vec3 f0 = p - i;
    vec3 f = f0 * f0 * (vec3(3.0) - f0 * 2.0);
    float a = mix(mix(ae3d_shaders_lit_ember_hash(i), ae3d_shaders_lit_ember_hash(i + vec3(1.0, 0.0, 0.0)), f.x), mix(ae3d_shaders_lit_ember_hash(i + vec3(0.0, 1.0, 0.0)), ae3d_shaders_lit_ember_hash(i + vec3(1.0, 1.0, 0.0)), f.x), f.y);
    float b = mix(mix(ae3d_shaders_lit_ember_hash(i + vec3(0.0, 0.0, 1.0)), ae3d_shaders_lit_ember_hash(i + vec3(1.0, 0.0, 1.0)), f.x), mix(ae3d_shaders_lit_ember_hash(i + vec3(0.0, 1.0, 1.0)), ae3d_shaders_lit_ember_hash(i + vec3(1.0, 1.0, 1.0)), f.x), f.y);
    return mix(a, b, f.z);
}

vec3 ae3d_shaders_lit_ember_light() {
    vec3 p = FragPos * 20.0;
    vec3 i = floor(p);
    vec3 f = p - i;
    float f1 = 8.0;
    float f2 = 8.0;
    vec3 nearest = i;
    for (int z = -1; z <= 1; z += 1) {
        for (int y = -1; y <= 1; y += 1) {
            for (int x = -1; x <= 1; x += 1) {
                vec3 o = vec3(float(x), float(y), float(z));
                vec3 c = i + o;
                vec3 delta = o + ae3d_shaders_lit_cell_random(c) - f;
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
    return ae3d_shaders_lit_black_body(heat * (ae_held1 ? 0.0 : material.embers)) * (h2 * h2) * material.ember_glow;
}

vec4 ae3d_shaders_lit_glass_wears(OnGlass drop, vec3 through, vec3 around, vec3 sun, float cosine) {
    float phase = 0.0286479 / pow(max(1.64 - 1.6 * cosine, 0.0001), 1.5);
    vec3 water = around * (drop.veil * (1.0 - drop.cover)) + through;
    vec3 dirt = (around * 0.3 + sun * phase) * drop.dust;
    return vec4(water * (1.0 - drop.dirt) + dirt * drop.dirt, (1.0 - drop.veil) * (1.0 - drop.cover) * (1.0 - drop.dirt));
}

float ae3d_shaders_film_film_pack(float holds, float share) {
    float level = floor(clamp(holds, 0.0, 1.0) * 15.0 + 0.5);
    if (level < 1.0) {
        return 0.0;
    }
    return exp2(level) * (1.002 + 0.996 * clamp(share, 0.0, 1.0));
}

vec3 ae3d_shaders_lit_guide_mirror(vec3 f0, float f90, float rough, float ndotv, float coat, float coat_rough, vec3 coat_n, vec3 v) {
    return ae3d_shaders_lit_base_mirrors(f0, f90, rough, ndotv, coat, coat_n, v) + vec3(ae3d_shaders_lit_coat_mirrors(coat, coat_rough, coat_n, v));
}

vec4 ae3d_shaders_lit_guide_facing(vec3 n, float rough, vec3 f0, float f90, float ndotv, float coat, float coat_rough, vec3 coat_n, vec3 v) {
    if (ae3d_shaders_lit_coat_leads(f0, f90, rough, ndotv, coat, coat_rough, coat_n, v)) {
        return vec4(coat_n, coat_rough);
    }
    return vec4(n, rough);
}

float ae3d_shaders_lit_guide_reach(float own, float coats, vec3 f0, float f90, float rough, float ndotv, float coat, float coat_rough, vec3 coat_n, vec3 v) {
    if (ae3d_shaders_lit_coat_leads(f0, f90, rough, ndotv, coat, coat_rough, coat_n, v)) {
        return coats;
    }
    return own;
}
layout(location = 0) out vec4 out_colour;
layout(location = 1) out vec4 out_velocity;
layout(location = 2) out vec4 out_diffuse_of;
layout(location = 3) out vec4 out_mirror_of;
layout(location = 4) out vec4 out_facing;
layout(location = 5) out float out_reach;

void main() {
    float wound_at = (ae_held0 ? 0 : wounds.count) > 0 ? ae3d_shaders_lit_wound_depth(BindPos) : 2.0;
    bool gone = ae3d_shaders_lit_left_out(ae3d_shaders_lit_clipped_away(BindPos) || ae3d_shaders_lit_faded_out(gl_FragCoord.xy) || ae3d_shaders_lit_sectioned_away() || wound_at < (ae_held0 ? 0.0 : wounds.core));
    vec2 moved = ae3d_shaders_lit_velocity(ClipNow, ClipPrev, eye.jitter);
    int blend_kind = ae3d_shaders_lit_blended() ? material.blend : 0;
    if (blend_kind != 0 && material.soft != 0.0 && (ae_held1 ? 0.0 : material.fire) <= 0.0 && material.exposure <= 10.0) {
        vec4 mist_tex = texture(colour_map, fragTexCoord);
        if (FlipNext.z >= 0.0) {
            mist_tex = mix(mist_tex, texture(colour_map, FlipNext.xy), FlipNext.z);
        }
        vec3 mist_up = vec3(0.0, 1.0, 0.0);
        HookSurface mist = ae3d_shaders_lit_surface_hook(HookSurface(material.diffuse * mist_tex.rgb * InstanceColor, mist_up, 1.0, 0.0, 1.0, vec3(0.0), mist_tex.w, FragPos, fragTexCoord, InstanceColor, eye.position, world.wind_clock.x, HookData));
        float mist_cover = mist.alpha * material.alpha * ParticleAlpha;
        if (ae3d_shaders_lit_quad_mean(mist_cover) < 0.00049) {
            discard;
        }
        float mist_dense = mist_cover;
        mist_cover = mist_cover * ae3d_shaders_lit_soft_fade();
        if (eye.capture == 1) {
            out_colour = vec4(mist.albedo, mist_cover);
            out_velocity = ae3d_shaders_lit_of_most(moved, mist_cover);
            out_diffuse_of = vec4(0.0);
            out_mirror_of = vec4(0.0);
            out_facing = vec4(0.0);
            out_reach = float(0.0);
            if (ae_gone) { discard; }
            return;
        }
        if (eye.capture == 2) {
            out_colour = vec4(mist_up * 0.5 + vec3(0.5), 1.0);
            out_velocity = ae3d_shaders_lit_of_most(moved, 1.0);
            out_diffuse_of = vec4(0.0);
            out_mirror_of = vec4(0.0);
            out_facing = vec4(0.0);
            out_reach = float(0.0);
            if (ae_gone) { discard; }
            return;
        }
        if (eye.capture == 3) {
            vec2 mist_shown = moved * eye.screen_size / 200.0 + vec2(0.5);
            out_colour = vec4(vec3(mist_shown.x, mist_shown.y, 0.0), 1.0);
            out_velocity = ae3d_shaders_lit_of_most(moved, 1.0);
            out_diffuse_of = vec4(0.0);
            out_mirror_of = vec4(0.0);
            out_facing = vec4(0.0);
            out_reach = float(0.0);
            if (ae_gone) { discard; }
            return;
        }
        float mist_open = 1.0;
        if (cascades.on != 0 && shading.shadows != 0) {
            mist_open = ae3d_shaders_lit_shadow_factor(-world.shadow_direction, FragPos);
        }
        if (grid.key_lamp >= 0 && grid.lamp_base >= 0 && shading.shadows != 0) {
            mist_open = ae3d_shaders_lit_lamp_shadow(grid.key_lamp, mist_up, FragPos);
        }
        bool mist_rays = (ae_held4 ? 0 : world.rays) == 1 && shading.shadows != 0;
        bool mist_near = eye.ray_reach <= 0.0 || distance(FragPos, eye.position) < eye.ray_reach;
        bool mist_traces = mist_rays && mist_near && ae3d_shaders_lit_quad_first();
        if (mist_rays && world.light_count > 0 && world.lights[0].kind == 1 && world.lights[0].intensity > 0.0) {
            float mist_hit = 0.0;
            if (mist_traces && ae3d_shaders_lit_ray_blocked(FragPos, normalize(-world.shadow_direction))) {
                mist_hit = 1.0;
            }
            mist_open = min(mist_open, mix(1.0, shading.shadow_intensity, clamp(ae3d_shaders_lit_quad_mean(mist_hit) * 4.0, 0.0, 1.0)));
        }
        float mist_sunlit = world.cloud_shadow.x > 0.0 ? ae3d_shaders_lit_ground_cloud_shadow(FragPos, vec2(world.cloud_drift.x, world.cloud_drift.y)) : ae3d_shaders_lit_cloud_shadow(FragPos, vec2(world.cloud_drift.z, world.cloud_drift.w));
        float mist_lit = 1.0;
        float mist_rise = 0.0;
        vec4 mist_ball = smoke.across.w > 0.1 && (ae_held0 ? 0 : draw.points) != 0 && (draw.billboard == 1 || draw.billboard == 2) ? Splat : vec4(0.0);
        SmokePuff mist_puff = ae3d_shaders_lit_smoke_puff(mist_ball, mist_dense);
        if (smoke.across.w > 0.5 && world.light_count > 0 && world.lights[0].kind == 1) {
            mist_rise = ae3d_shaders_lit_smoke_rise(mist_ball, mist_dense);
            mist_lit = ae3d_shaders_lit_smoke_lit(mist_ball, mist_puff, normalize(world.lights[0].direction));
            if (mist_ball.w > 0.0 && material.soft < 0.0) {
                mist_lit = mist_lit * 2.0;
            }
        }
        bool mist_by_lamps = mist_ball.w > 0.0 && material.soft > 0.0;
        vec3 mist_lo = vec3(0.0);
        for (int mist_gi = 0; mist_gi < 16; mist_gi += 1) {
            if (mist_gi >= world.light_count) {
                break;
            }
            vec3 mist_one = ae3d_shaders_lit_scattered_light(world.lights[mist_gi], FragPos);
            if (mist_by_lamps && (mist_gi > 0 || world.lights[0].kind != 1)) {
                mist_one = mist_one * ae3d_shaders_lit_smoke_by_lamp(mist_puff, world.lights[mist_gi]);
            }
            mist_lo = mist_lo + (mist_gi == 0 ? mist_one * (mist_open * mist_sunlit * mist_lit) : mist_one);
        }
        if (grid.dims.w > 0.5) {
            vec3 mist_lamps = vec3(0.0);
            vec3 mist_lost = vec3(0.0);
            int mist_cell = ae3d_shaders_lit_cluster_of(FragPos);
            int mist_from = int((cluster_words[(mist_cell * 2)] + 0.5));
            int mist_count = int((cluster_words[(mist_cell * 2 + 1)] + 0.5));
            for (int mist_gk = 0; mist_gk < mist_count; mist_gk += 1) {
                ClusterLamp mist_cl = ae3d_shaders_lit_clustered_light(int((cluster_words[(mist_from + mist_gk)] + 0.5)));
                vec3 mist_gap = mist_cl.light.position - FragPos;
                float mist_far = length(mist_gap);
                if (mist_far >= mist_cl.reach) {
                    continue;
                }
                vec3 mist_lamp = ae3d_shaders_lit_scattered_light(mist_cl.light, FragPos) * (1.0 - smoothstep(0.75 * mist_cl.reach, mist_cl.reach, mist_far));
                if (mist_by_lamps) {
                    mist_lamp = mist_lamp * ae3d_shaders_lit_smoke_by_lamp(mist_puff, mist_cl.light);
                }
                if (shading.shadows != 0 && dot(mist_lamp, vec3(0.333)) > eye.least_light) {
                    float mist_by_ray = mist_rays && mist_near ? 1.0 - mist_cl.skip_ray : 0.0;
                    if (mist_by_ray < 1.0 && mist_cl.slot >= 0 && grid.lamp_base >= 0) {
                        mist_lamp = mist_lamp * mix(ae3d_shaders_lit_lamp_shadow(mist_cl.slot, mist_up, FragPos), 1.0, mist_by_ray);
                    }
                    if (mist_by_ray > 0.0 && mist_traces && mist_far > 0.05 && ae3d_shaders_lit_ray_blocked_to(FragPos, mist_gap / mist_far, max(mist_far - 0.6, 0.05))) {
                        mist_lost = mist_lost + mist_lamp * ((1.0 - shading.shadow_intensity) * mist_by_ray);
                    }
                }
                mist_lamps = mist_lamps + mist_lamp;
            }
            if (mist_rays) {
                vec3 mist_share = mist_lost / max(mist_lamps, vec3(0.00001));
                mist_lamps = mist_lamps * vec3(clamp(1.0 - ae3d_shaders_lit_quad_mean(mist_share.x) * 4.0, 0.0, 1.0), clamp(1.0 - ae3d_shaders_lit_quad_mean(mist_share.y) * 4.0, 0.0, 1.0), clamp(1.0 - ae3d_shaders_lit_quad_mean(mist_share.z) * 4.0, 0.0, 1.0));
            }
            mist_lo = mist_lo + mist_lamps;
        }
        vec3 mist_sky = vec3(0.0);
        if (world.gi_off == 0) {
            mist_sky = material.soft < 0.0 ? textureLod(sky_irradiance, ae3d_shaders_lit_oct_uv(mist_up, 16.0), 0.0).rgb : ae3d_shaders_lit_sky_all_round();
            if (probes.on != 0) {
                mist_sky = ae3d_shaders_lit_probed_in_air(material.soft < 0.0, FragPos, normalize(eye.position - FragPos), mist_sky);
            }
        }
        if (world.gi_off == 0) {
            mist_sky = ae3d_shaders_lit_smoke_sky(mist_sky, mist_rise);
        }
        vec3 mist_glow = material.emissive;
        if (material.emissive_map > 1) {
            mist_glow = HookData.xyz;
        }
        if (material.emissive_map == 1 || material.emissive_map == 3) {
            mist_glow = mist_glow * texture(emissive_map, fragTexCoord).rgb;
        }
        vec3 mist_colour = mist.albedo * (mist_lo + mist_sky * mist.occlusion / 3.14159265) * material.exposure + mist_glow + mist.emissive;
        if (weather.fog != 0) {
            float mist_reach = length(FragPos - eye.position);
            if (weather.fog_height.y > 0.0) {
                mist_reach = mist_reach * ae3d_shaders_lit_fog_height_share(eye.position, FragPos);
            }
            float mist_haze = smoothstep(weather.fog_start, weather.fog_end, mist_reach) * weather.fog_intensity;
            mist_colour = mix(mist_colour, ae3d_shaders_lit_fog_light(FragPos - eye.position), clamp(mist_haze, 0.0, 1.0));
        }
        out_colour = vec4(mist_colour, mist_cover);
        out_velocity = ae3d_shaders_lit_of_most(moved, mist_cover);
        out_diffuse_of = vec4(0.0);
        out_mirror_of = vec4(0.0);
        out_facing = vec4(0.0);
        out_reach = float(0.0);
        if (ae_gone) { discard; }
        return;
    }
    if ((ae_held0 ? 0 : draw.meadow) != 0) {
        vec3 blade_n = normalize(Normal);
        vec3 blade_view = normalize(eye.position - FragPos);
        vec3 blade_albedo = material.diffuse * texture(colour_map, fragTexCoord).rgb * InstanceColor;
        if (eye.capture == 1) {
            out_colour = vec4(blade_albedo, 1.0);
            out_velocity = ae3d_shaders_lit_of_most(moved, 1.0);
            out_diffuse_of = vec4(0.0);
            out_mirror_of = vec4(0.0);
            out_facing = vec4(0.0);
            out_reach = float(0.0);
            if (ae_gone) { discard; }
            return;
        }
        if (eye.capture == 2) {
            out_colour = vec4(blade_n * 0.5 + vec3(0.5), 1.0);
            out_velocity = ae3d_shaders_lit_of_most(moved, 1.0);
            out_diffuse_of = vec4(0.0);
            out_mirror_of = vec4(0.0);
            out_facing = vec4(0.0);
            out_reach = float(0.0);
            if (ae_gone) { discard; }
            return;
        }
        float blade_water = 0.0;
        vec3 blade_shine = vec3(0.0);
        if (world.wetness > 0.001) {
            float blade_film_share = world.wetness * (1.0 - material.porosity);
            float blade_up = clamp(blade_n.y, 0.0, 1.0);
            blade_water = blade_film_share * blade_up * blade_up;
            blade_albedo = ae3d_shaders_lit_rained_on(blade_albedo, world.wetness * material.porosity, blade_film_share);
        }
        float blade_shaded = 1.0;
        if (cascades.on != 0 && shading.shadows != 0) {
            blade_shaded = ae3d_shaders_lit_shadow_factor(vec3(0.0, 1.0, 0.0), FragPos);
        }
        if (grid.key_lamp >= 0 && grid.lamp_base >= 0 && shading.shadows != 0) {
            blade_shaded = ae3d_shaders_lit_lamp_shadow(grid.key_lamp, vec3(0.0, 1.0, 0.0), FragPos);
        }
        float blade_sunlit = ae3d_shaders_lit_cloud_shadow(FragPos, vec2(world.cloud_drift.z, world.cloud_drift.w));
        if (smoke.across.w > 0.5 && world.light_count > 0 && world.lights[0].kind == 1) {
            blade_sunlit = blade_sunlit * exp(-0.7 * ae3d_shaders_lit_smoke_over(FragPos, 0.0, 0.0).x);
        }
        vec3 blade_lo = vec3(0.0);
        for (int blade_gi = 0; blade_gi < 16; blade_gi += 1) {
            if (blade_gi >= world.light_count) {
                break;
            }
            if (world.lights[blade_gi].kind != 1) {
                vec3 blade_gap = world.lights[blade_gi].position - FragPos;
                if (dot(blade_gap, blade_gap) * world.lights[blade_gi].quadratic > 64.0) {
                    continue;
                }
            }
            vec3 blade_one = ae3d_shaders_lit_blade_light(world.lights[blade_gi], blade_n, blade_view);
            blade_lo = blade_lo + (blade_gi == 0 ? blade_one * (blade_shaded * blade_sunlit) : blade_one);
            if (blade_water > 0.001) {
                float blade_kept = blade_gi == 0 ? blade_shaded * blade_sunlit : 1.0;
                blade_shine = blade_shine + ae3d_shaders_lit_blade_glint(world.lights[blade_gi], blade_n, blade_view) * blade_kept;
            }
        }
        if (grid.dims.w > 0.5) {
            int blade_cell = ae3d_shaders_lit_cluster_of(FragPos);
            int blade_first = int((cluster_words[(blade_cell * 2)] + 0.5));
            int blade_count = int((cluster_words[(blade_cell * 2 + 1)] + 0.5));
            for (int blade_gk = 0; blade_gk < blade_count; blade_gk += 1) {
                ClusterLamp blade_cl = ae3d_shaders_lit_clustered_light(int((cluster_words[(blade_first + blade_gk)] + 0.5)));
                vec3 blade_lgap = blade_cl.light.position - FragPos;
                float blade_far2 = dot(blade_lgap, blade_lgap);
                if (blade_far2 >= blade_cl.reach * blade_cl.reach) {
                    continue;
                }
                vec3 blade_lamp = ae3d_shaders_lit_blade_light(blade_cl.light, blade_n, blade_view) * (1.0 - smoothstep(0.75 * blade_cl.reach, blade_cl.reach, sqrt(blade_far2)));
                float blade_dim = 1.0;
                if (blade_cl.slot >= 0 && grid.lamp_base >= 0 && shading.shadows != 0 && dot(blade_lamp, vec3(0.333)) > eye.least_light) {
                    blade_dim = ae3d_shaders_lit_lamp_shadow(blade_cl.slot, vec3(0.0, 1.0, 0.0), FragPos);
                    blade_lamp = blade_lamp * blade_dim;
                }
                blade_lo = blade_lo + blade_lamp;
                if (blade_water > 0.001) {
                    blade_shine = blade_shine + ae3d_shaders_lit_blade_glint(blade_cl.light, blade_n, blade_view) * (blade_dim * (1.0 - smoothstep(0.75 * blade_cl.reach, blade_cl.reach, sqrt(blade_far2))));
                }
            }
        }
        vec3 blade_sky = world.gi_off != 0 ? vec3(0.0) : texture(sky_irradiance, ae3d_shaders_lit_oct_uv(normalize(blade_n + vec3(0.0, 1.0, 0.0)), 16.0)).rgb;
        vec3 blade_colour = blade_albedo / 3.14159265 * (blade_lo + blade_sky) * material.exposure;
        if (blade_water > 0.001) {
            if (world.gi_off == 0) {
                vec2 blade_lobe = textureLod(brdf_lut, vec2(clamp(dot(blade_n, blade_view), 0.001, 1.0), material.wet_roughness), 0.0).xy;
                blade_shine = blade_shine + ae3d_shaders_lit_sky_reflection(reflect(-blade_view, blade_n), material.wet_roughness) * (0.02 * blade_lobe.x + blade_lobe.y);
            }
            blade_colour = blade_colour + blade_shine * (blade_water * material.exposure);
        }
        if (weather.fog != 0) {
            float blade_reach = length(FragPos - eye.position);
            if (weather.fog_height.y > 0.0) {
                blade_reach = blade_reach * ae3d_shaders_lit_fog_height_share(eye.position, FragPos);
            }
            float blade_haze = smoothstep(weather.fog_start, weather.fog_end, blade_reach) * weather.fog_intensity;
            blade_colour = mix(blade_colour, ae3d_shaders_lit_fog_light(FragPos - eye.position), clamp(blade_haze, 0.0, 1.0));
        }
        float blade_film = eye.film != 0 ? 0.0 : 1.0;
        out_colour = vec4(blade_colour, blade_film);
        out_velocity = ae3d_shaders_lit_of_most(moved, 1.0);
        out_diffuse_of = vec4(blade_albedo, 1.0);
        out_mirror_of = vec4(0.0);
        out_facing = vec4(blade_n, 1.0);
        out_reach = 65504.0;
        if (ae_gone) { discard; }
        return;
    }
    vec2 uv_dx = dFdx(fragTexCoord);
    vec2 uv_dy = dFdy(fragTexCoord);
    vec3 pos_dx = dFdx(FragPos);
    vec3 pos_dy = dFdy(FragPos);
    Parallax px = Parallax(fragTexCoord, 1.0, vec2(0.0));
    int px_layered = (ae_held1 ? 0 : material.layers) > 0 ? 1 : 0;
    vec4 px_w = vec4(vec3(1.0, 0.0, 0.0), 0.0);
    bool px_on = (ae_held1 ? 0.0 : material.parallax.x) > 0.0 && (ae_held1 ? 0.0 : material.triplanar) <= 0.0 && ((ae_held1 ? 0 : material.layers) == 0 || (ae_held1 ? 0.0 : material.tile_breakup) <= 0.0);
    if (px_on) {
        if ((ae_held1 ? 0 : material.layers) > 0) {
            float px_total = Splat.x + Splat.y + Splat.z + Splat.w;
            if (px_total > 0.0001) {
                px_w = Splat / px_total;
            }
        }
        px = ae3d_shaders_lit_parallax_uv(px_layered, px_w, uv_dx, uv_dy, normalize(Normal), pos_dx, pos_dy);
    }
    vec2 uv = px.uv;
    int tri_on = 0;
    int hex_on = 0;
    Tri tri = Tri(vec3(0.0, 1.0, 0.0), vec2(0.0), vec2(0.0), vec2(0.0));
    Hex hx = Hex(vec2(0.0), vec2(0.0), vec2(0.0), mat2(1.0, 0.0, 0.0, 1.0), mat2(1.0, 0.0, 0.0, 1.0), mat2(1.0, 0.0, 0.0, 1.0), vec2(0.0), vec2(0.0), vec3(1.0, 0.0, 0.0));
    vec3 hex_weights = vec3(1.0, 0.0, 0.0);
    vec4 tex_colour = vec4(0.0);
    Ground gr = Ground(vec4(1.0), vec3(0.0, 0.0, 1.0), 1.0, 0.0, 1.0, vec4(0.0));
    if ((ae_held1 ? 0 : material.layers) > 0) {
        int ground_mode = (ae_held1 ? 0.0 : material.triplanar) > 0.0 ? 2 : ((ae_held1 ? 0.0 : material.tile_breakup) > 0.0 ? 1 : 0);
        gr = ae3d_shaders_lit_ground(ground_mode, normalize(Normal), world.normal_strength * material.normal_strength, uv);
        tex_colour = gr.colour;
    } else if ((ae_held1 ? 0.0 : material.triplanar) > 0.0) {
        tri = ae3d_shaders_lit_tri_setup(normalize(Normal), FragPos, (ae_held1 ? 0.0 : material.triplanar));
        tri_on = 1;
        tex_colour = ae3d_shaders_lit_tri_texture(colour_map, tri);
    } else if ((ae_held1 ? 0.0 : material.tile_breakup) > 0.0) {
        hx = ae3d_shaders_lit_hex_setup(uv, material.tile_rotation);
        hex_on = 1;
        HexColour hc = ae3d_shaders_lit_hex_texture(colour_map, hx);
        tex_colour = hc.colour;
        hex_weights = hc.weights;
    } else {
        tex_colour = texture(colour_map, uv);
        if (FlipNext.z >= 0.0) {
            tex_colour = mix(tex_colour, texture(colour_map, FlipNext.xy), FlipNext.z);
        }
    }
    if ((ae_held0 ? 0.0 : material.cutout) > 0.0) {
        gone = ae3d_shaders_lit_left_out(ae3d_shaders_lit_cut_away(tex_colour.w, blend_kind, uv, vec2(textureSize(colour_map, 0)), gl_FragCoord.xy) || gone);
    }
    float detail_weight = 0.0;
    if ((ae_held1 ? 0.0 : material.detail_scale) > 0.0 && tri_on == 0 && ((ae_held1 ? 0 : material.layers) == 0 || (ae_held1 ? 0.0 : material.triplanar) <= 0.0)) {
        float away = length(FragPos - eye.position);
        detail_weight = material.detail_strength * (1.0 - smoothstep(material.detail_fade * 0.5, material.detail_fade, away));
    }
    if ((ae_held1 ? 0.0 : material.fire) > 0.0) {
        float heat = clamp(tex_colour.x * InstanceColor.x, 0.0, 1.0);
        vec3 glowing = ae3d_shaders_lit_black_body(heat * (ae_held1 ? 0.0 : material.fire)) * (heat * heat * heat * heat) * max(material.exposure * 0.1, 1.0);
        out_colour = vec4(glowing * material.diffuse, tex_colour.w * material.alpha * ParticleAlpha * ae3d_shaders_lit_soft_fade());
        out_velocity = ae3d_shaders_lit_of_most(moved, 1.0);
        out_diffuse_of = vec4(vec3(0.5), 1.0);
        out_mirror_of = vec4(0.0);
        out_facing = vec4(0.0);
        out_reach = 65504.0;
        if (ae_gone) { discard; }
        return;
    }
    if (material.exposure > 10.0) {
        float glow_alpha = blend_kind != 0 ? tex_colour.w * material.alpha * ParticleAlpha * ae3d_shaders_lit_soft_fade() : 1.0;
        out_colour = vec4(material.diffuse * tex_colour.rgb * InstanceColor * (material.exposure * 0.1), glow_alpha);
        out_velocity = ae3d_shaders_lit_of_most(moved, 1.0);
        out_diffuse_of = vec4(vec3(0.5), 1.0);
        out_mirror_of = vec4(0.0);
        out_facing = vec4(0.0);
        out_reach = 65504.0;
        if (ae_gone) { discard; }
        return;
    }
    vec3 norm = normalize(Normal);
    vec3 coat_n = norm;
    float coat = (ae_held2 ? 0.0 : material.clearcoat);
    float coat_rough = material.clearcoat_roughness;
    if (coat <= 0.0 && (ae_held2 ? 0 : shading.clearcoat) != 0) {
        coat = shading.clearcoat_intensity;
        coat_rough = shading.clearcoat_roughness;
    }
    coat_rough = clamp(coat_rough, 0.03, 1.0);
    float normal_variance = 0.0;
    if ((ae_held0 ? 0 : draw.impostor) != 0) {
        gone = ae3d_shaders_lit_left_out(gone || tex_colour.w < 0.5);
        vec3 facing = normalize(Normal);
        vec3 baked = texture(normal_map, uv).xyz * 2.0 - vec3(1.0);
        norm = normalize(facing * baked.x + vec3(0.0, baked.y, 0.0) + vec3(-facing.z, 0.0, facing.x) * baked.z);
    } else if ((ae_held1 ? 0 : material.layers) > 0) {
        if ((ae_held1 ? 0.0 : material.triplanar) > 0.0) {
            norm = normalize(gr.normal);
        } else {
            Frame gf = ae3d_shaders_lit_cotangent_frame(norm, FragPos, fragTexCoord);
            vec3 bumps = gr.normal;
            if (detail_weight > 0.0) {
                float grain_at = material.layer_scale.x * (ae_held1 ? 0.0 : material.detail_scale);
                vec3 bump = textureGrad(layer_maps, vec3((uv * grain_at), 4.0), (uv_dx * grain_at), (uv_dy * grain_at)).xyz * 2.0 - vec3(1.0);
                bumps = vec3(bumps.xy + bump.xy * (detail_weight * world.normal_strength * material.normal_strength), bumps.z);
            }
            norm = normalize((mat3(gf.tangent, gf.bitangent, gf.normal) * bumps));
        }
        normal_variance = gr.variance;
    } else if (material.normal_map != 0) {
        MappedNormal mn = ae3d_shaders_lit_mapped_normal(norm, FragPos, uv, tri_on, tri, hex_on, hx, hex_weights, detail_weight);
        norm = mn.normal;
        normal_variance = mn.variance;
    }
    Laid second = Laid(0.0, vec3(0.0), norm, 1.0, 0.0, 0.0);
    if ((ae_held3 ? 0 : damage.on) == 3) {
        vec2 some_at = damage.rect.xy + clamp(MaskUV, vec2(damage.clamp), vec2(1.0 - damage.clamp)) * vec2(damage.rect.z, damage.rect.w);
        vec3 some = texture(damage_mask, some_at).rgb + damage.colours[0].rgb + vec3((1.0 - ParticleAlpha) * damage.colours[0].w, 0.0, 0.0);
        int laid_mode = (ae_held1 ? 0.0 : material.triplanar) > 0.0 ? 2 : ((ae_held1 ? 0.0 : material.tile_breakup) > 0.0 ? 1 : 0);
        second = ae3d_shaders_lit_topcoat(clamp(some, vec3(0.0), vec3(1.0)), laid_mode, normalize(Normal), world.normal_strength * material.normal_strength, uv, uv_dx, uv_dy);
        if (second.share > 0.0) {
            norm = normalize(mix(norm, second.normal, second.share));
            normal_variance = mix(normal_variance, second.variance, second.share);
            detail_weight = detail_weight * (1.0 - second.share);
        }
    }
    if (eye.capture == 1) {
        out_colour = vec4(mix(material.diffuse * tex_colour.rgb * InstanceColor, second.colour, second.share), tex_colour.w);
        out_velocity = ae3d_shaders_lit_of_most(moved, 1.0);
        out_diffuse_of = vec4(0.0);
        out_mirror_of = vec4(0.0);
        out_facing = vec4(0.0);
        out_reach = float(0.0);
        if (ae_gone) { discard; }
        return;
    }
    if (eye.capture == 2) {
        out_colour = vec4(norm * 0.5 + vec3(0.5), 1.0);
        out_velocity = ae3d_shaders_lit_of_most(moved, 1.0);
        out_diffuse_of = vec4(0.0);
        out_mirror_of = vec4(0.0);
        out_facing = vec4(0.0);
        out_reach = float(0.0);
        if (ae_gone) { discard; }
        return;
    }
    if (eye.capture == 3) {
        vec2 shown = moved * eye.screen_size / 200.0 + vec2(0.5);
        out_colour = vec4(vec3(shown.x, shown.y, 0.0), 1.0);
        out_velocity = ae3d_shaders_lit_of_most(moved, 1.0);
        out_diffuse_of = vec4(0.0);
        out_mirror_of = vec4(0.0);
        out_facing = vec4(0.0);
        out_reach = float(0.0);
        if (ae_gone) { discard; }
        return;
    }
    vec3 view_dir = normalize(eye.position - FragPos);
    vec3 albedo0 = mix(material.diffuse * tex_colour.rgb * InstanceColor, second.colour, second.share);
    vec3 albedo1 = albedo0;
    if ((ae_held0 ? 0 : wounds.count) > 0) {
        albedo1 = mix(albedo0, wounds.layers[0].rgb, ae3d_shaders_lit_splat_cover(BindPos));
    }
    vec2 mask_at = damage.rect.xy + clamp(MaskUV, vec2(damage.clamp), vec2(1.0 - damage.clamp)) * vec2(damage.rect.z, damage.rect.w);
    vec4 damaged = texture(damage_mask, mask_at);
    vec3 albedo2 = albedo1;
    if ((ae_held3 ? 0 : damage.on) == 2) {
        vec3 pigment = mix(damage.colours[0].rgb, damage.colours[1].rgb, damaged.w);
        albedo2 = mix(albedo1, pigment, damaged.z);
    }
    if ((ae_held3 ? 0 : damage.on) == 1) {
        for (int k = 0; k < 4; k += 1) {
            albedo2 = mix(albedo2, damage.colours[k].rgb, clamp(damaged[k] * damage.colours[k].w, 0.0, 1.0));
        }
    }
    vec3 albedo3 = albedo2;
    if (wound_at < 1.0) {
        vec3 layer = wounds.layers[0].rgb;
        for (int j = 1; j < 4; j += 1) {
            if (wound_at < wounds.layers[j].w) {
                layer = wounds.layers[j].rgb;
            }
        }
        albedo3 = mix(albedo2, layer, smoothstep(1.0, 0.94, wound_at));
    }
    vec3 albedo4 = albedo3;
    if (detail_weight > 0.0) {
        vec3 fine = vec3(1.0);
        vec3 mean = vec3(1.0);
        if ((ae_held1 ? 0 : material.layers) > 0) {
            float fine_at = material.layer_scale.x * (ae_held1 ? 0.0 : material.detail_scale);
            fine = textureGrad(layer_maps, vec3((uv * fine_at), 0.0), (uv_dx * fine_at), (uv_dy * fine_at)).rgb;
            mean = max(textureLod(layer_maps, vec3(uv, 0.0), 16.0).rgb, vec3(0.02));
        } else {
            fine = texture(colour_map, uv * (ae_held1 ? 0.0 : material.detail_scale)).rgb;
            mean = max(textureLod(colour_map, uv, 16.0).rgb, vec3(0.02));
        }
        albedo4 = albedo3 * mix(vec3(1.0), clamp(fine / mean, vec3(0.0), vec3(2.0)), detail_weight);
    }
    vec3 albedo5 = albedo4;
    if ((ae_held1 ? 0.0 : material.variation) > 0.0) {
        vec3 cell = FragPos / max(material.variation_scale, 0.01);
        float v0 = ae3d_shaders_lit_clip_value_noise(cell) * 0.65 + ae3d_shaders_lit_clip_value_noise(cell * 2.7 + vec3(13.1, 7.3, 2.9)) * 0.35;
        float v1 = smoothstep(0.25, 0.75, v0);
        albedo5 = albedo4 * (1.0 + (v1 * 2.0 - 1.0) * (ae_held1 ? 0.0 : material.variation));
    }
    vec3 albedo6 = albedo5;
    if ((ae_held2 ? 0 : shading.perlin) != 0) {
        vec3 noise_coord = FragPos * shading.noise_scale;
        float noise_value = ae3d_shaders_lit_turbulence(noise_coord, shading.noise_octaves);
        albedo6 = mix(albedo5, albedo5 * (1.0 + noise_value * 0.3), shading.noise_intensity);
    }
    float metal = material.metallic;
    float rough = material.roughness;
    if (material.rough_metal_map != 0) {
        vec4 rm = texture(surface_map, uv);
        rough = material.roughness * rm.y;
        metal = material.metallic * rm.z;
        if ((ae_held1 ? 0.0 : material.parallax.x) <= 0.0 || (ae_held1 ? 0 : material.layers) > 0) {
            coat = coat * rm.w;
        }
    }
    if ((ae_held1 ? 0 : material.layers) > 0) {
        rough = rough * gr.rough;
    }
    if (second.share > 0.0) {
        rough = mix(rough, second.rough, second.share);
        metal = mix(metal, second.metal, second.share);
        coat = coat * (1.0 - second.share);
    }
    vec3 decal_dpdx = dFdx(FragPos);
    vec3 decal_dpdy = dFdy(FragPos);
    if (grid.decals > 0 && grid.dims.w > 0.5) {
        int decal_cell = ae3d_shaders_lit_cluster_of(FragPos);
        DecalSurface laid = ae3d_shaders_lit_lay_decals(decal_dpdx, decal_dpdy, normalize(Normal), albedo6, norm, rough, grid.decal_words + int((cluster_words[(grid.decal_words + decal_cell * 2)] + 0.5)), int((cluster_words[(grid.decal_words + decal_cell * 2 + 1)] + 0.5)));
        albedo6 = laid.albedo;
        norm = laid.normal;
        rough = laid.rough;
    }
    int inside = 0;
    if ((ae_held0 ? 0 : cut.section_on) != 0 && dot(Normal, eye.position - FragPos) < 0.0) {
        inside = 1;
        albedo6 = cut.section_cap.xyz;
        norm = cut.section_plane.xyz;
        rough = 1.0;
        metal = 0.0;
        coat = 0.0;
        normal_variance = 0.0;
    }
    float baked = mix(1.0, Occlusion, world.occlusion_strength);
    if (material.occlusion_map != 0) {
        baked = baked * (1.0 + material.occlusion_strength * (texture(surface_map, uv).x - 1.0));
    }
    HookSurface own = ae3d_shaders_lit_surface_hook(HookSurface(albedo6, norm, rough, metal, baked, vec3(0.0), tex_colour.w, FragPos, uv, InstanceColor, eye.position, world.wind_clock.x, HookData));
    float own_alpha = tex_colour.w;
    vec3 own_light = vec3(0.0);
    HookShadow looked_up = ae3d_shaders_lit_shadow_hook(HookShadow(FragPos, Normal, own.position, own.normal, own.data));
    vec3 shadow_at = FragPos;
    vec3 shadow_face = Normal;
    if (inside == 0) {
        albedo6 = own.albedo;
        norm = own.normal;
        rough = own.rough;
        metal = own.metal;
        baked = own.occlusion;
        own_alpha = own.alpha;
        own_light = own.emissive;
        shadow_at = looked_up.position;
        shadow_face = looked_up.face;
    }
    if ((ae_held0 ? 0 : draw.points) != 0 && blend_kind == 1) {
        gone = ae3d_shaders_lit_left_out(gone || own_alpha * material.alpha * ParticleAlpha < 0.00196);
    }
    vec4 told = vec4(vec3(1.0), 1.0);
    float own_layer = (ae_held1 ? 0.0 : material.anisotropy.w) > 7.5 ? 8.0 : 0.0;
    if ((ae_held1 ? 0.0 : material.anisotropy.w) - own_layer > 1.5) {
        told = textureGrad(layer_maps, vec3(uv, ((ae_held1 ? 0.0 : material.anisotropy.w) - 2.0)), dFdx(uv), dFdy(uv));
    }
    vec3 f0a = mix(vec3(ae3d_shaders_lit_head_on_of()) * material.specular * told.rgb * told.w, vec3(0.04), second.share);
    vec3 f0 = mix(f0a, albedo6, metal);
    if (coat > 0.0) {
        f0 = mix(f0, ae3d_shaders_lit_f0_under_coat(f0), coat);
    }
    OnGlass drop = ae3d_shaders_lit_dry_glass(norm);
    if ((ae_held1 ? 0.0 : material.glass_ior) > 1.0) {
        norm = ae3d_shaders_lit_pane_normal(norm);
        if (dot(norm, view_dir) < 0.0) {
            norm = -norm;
        }
        if (blend_kind == 3 && material.sheet.x > 0.0) {
            drop = ae3d_shaders_lit_drop_on_glass(uv, uv_dx, uv_dy, pos_dx, pos_dy, norm, view_dir);
            norm = normalize(mix(norm, drop.normal, drop.cover));
        }
        float reflectance = ((ae_held1 ? 0.0 : material.glass_ior) - 1.0) / ((ae_held1 ? 0.0 : material.glass_ior) + 1.0);
        f0 = vec3(reflectance * reflectance);
    }
    float ndotv = clamp(dot(norm, view_dir), 0.001, 1.0);
    vec3 way = vec3(0.0);
    if (ae3d_shaders_lit_ways_told((ae_held1 ? 0.0 : material.anisotropy.w))) {
        way = textureGrad(layer_maps, vec3(uv, own_layer), dFdx(uv), dFdy(uv)).rgb;
    }
    float brush = (ae_held1 ? 0.0 : material.brush) * (1.0 - second.share);
    vec4 aniso = vec4(vec3((ae_held1 ? 0.0 : material.anisotropy.x) * (1.0 - second.share), material.anisotropy.y, material.anisotropy.z), (ae_held1 ? 0.0 : material.anisotropy.w));
    Grain grain = ae3d_shaders_lit_grain_of(norm, uv, brush, aniso, way);
    float adjusted0 = max(sqrt(rough * rough + normal_variance), 0.08);
    float adjusted = adjusted0;
    float over = 0.0;
    float filmy = adjusted0;
    float stones = adjusted0;
    float level = clamp(norm.y, 0.0, 1.0);
    float wet = world.wetness * level * level;
    if ((ae_held0 ? 0 : draw.points) != 0 && blend_kind != 0) {
        wet = 0.0;
    }
    if ((ae_held3 ? 0 : damage.on) == 2) {
        wet = damaged.x;
    }
    float wet_mirror = 0.0;
    vec3 albedo = albedo6;
    vec2 rain_dx = vec2(0.0);
    vec2 rain_dy = vec2(0.0);
    if (world.rain_rate > 0.0) {
        rain_dx = dFdx(FragPos).xz;
        rain_dy = dFdy(FragPos).xz;
    }
    if (wet > 0.001) {
        float soak = wet * material.porosity * (1.0 - metal);
        float film = wet * (1.0 - material.porosity);
        albedo = ae3d_shaders_lit_rained_on(albedo6, soak, film);
        float soaked = adjusted0 * mix(1.0, 0.6, soak);
        over = film;
        filmy = max(ae3d_shaders_lit_film_rough(normal_variance), 0.08);
        stones = soaked;
        adjusted = max(mix(soaked, ae3d_shaders_lit_film_rough(normal_variance), film), 0.08);
        if (world.rain_rate > 0.0 && film > 0.05 && ae3d_shaders_lit_in_the_open()) {
            vec3 rings = ae3d_shaders_lit_rain_rings(FragPos.xz, rain_dx, rain_dy) * film;
            float standing = ae3d_shaders_lit_water_depth_hook(HookWater(material.water_depth, uv, own_alpha, own.data));
            if (standing > 0.0) {
                rings = rings + ae3d_shaders_lit_pool_waves(FragPos.xz, rain_dx, rain_dy, standing) * film;
            }
            norm = normalize(norm - vec3(rings.x, 0.0, rings.y));
            ndotv = clamp(dot(norm, view_dir), 0.001, 1.0);
            adjusted = sqrt(sqrt(adjusted * adjusted * adjusted * adjusted + 2.0 * rings.z * film));
            filmy = sqrt(sqrt(filmy * filmy * filmy * filmy + 2.0 * rings.z));
        }
        wet_mirror = film * 0.7;
    } else {
        wet_mirror = 0.0;
    }
    if ((ae_held3 ? 0 : damage.on) == 2) {
        float sheen = max(damaged.y, damaged.z * (1.0 - damaged.w));
        adjusted = mix(adjusted, min(adjusted, 0.12), sheen);
        stones = mix(stones, min(stones, 0.12), sheen);
        wet_mirror = max(wet_mirror, sheen * 0.45);
    }
    float f90 = 1.0 - (material.grazing_loss + (1.0 - material.grazing_loss) * (1.0 - told.w)) * (1.0 - metal) * (1.0 - wet_mirror);
    vec3 again = ae3d_shaders_lit_sent_on(f0, ndotv, adjusted);
    float by_lights = adjusted;
    float coat_by_lights = coat_rough;
    vec3 again_by_lights = again;
    if (eye.wide_lights != 0) {
        by_lights = 1.0;
        coat_by_lights = 1.0;
        again_by_lights = ae3d_shaders_lit_sent_on(f0, ndotv, 1.0);
    }
    vec2 lobe = ae3d_shaders_lit_grain_lobe(by_lights, brush, aniso.x, grain.strength);
    vec3 about = ae3d_shaders_lit_grain_normal(norm, view_dir, grain, adjusted);
    float shaded0 = 1.0;
    if (cascades.on != 0 && shading.shadows != 0) {
        shaded0 = ae3d_shaders_lit_shadow_factor(shadow_face, shadow_at);
    }
    float shaded = shaded0;
    if (grid.key_lamp >= 0 && grid.lamp_base >= 0 && shading.shadows != 0) {
        shaded = ae3d_shaders_lit_lamp_shadow(grid.key_lamp, normalize(shadow_face), shadow_at);
    }
    float shaded_back = shaded;
    if ((ae_held2 ? vec4(0.0) : material.diffuse_transmission).w > 0.0 && shading.shadows != 0) {
        shaded_back = 1.0;
        if (cascades.on != 0) {
            shaded_back = ae3d_shaders_lit_shadow_factor(-shadow_face, shadow_at);
        }
        if (grid.key_lamp >= 0 && grid.lamp_base >= 0) {
            shaded_back = ae3d_shaders_lit_lamp_shadow(grid.key_lamp, normalize(-shadow_face), shadow_at);
        }
    }
    bool traced = (ae_held4 ? 0 : world.rays) != 0 && (eye.ray_reach <= 0.0 || distance(FragPos, eye.position) < eye.ray_reach);
    if (traced && (ae_held4 ? 0 : world.rays) == 1 && shading.shadows != 0 && world.light_count > 0 && world.lights[0].kind == 1 && world.lights[0].intensity > 0.0) {
        shaded = min(shaded, ae3d_shaders_lit_ray_shadow_factor(shadow_face, shadow_at, shaded));
        if ((ae_held2 ? vec4(0.0) : material.diffuse_transmission).w > 0.0) {
            shaded_back = min(shaded_back, ae3d_shaders_lit_ray_shadow_factor(-shadow_face, shadow_at, shaded_back));
        }
    }
    float sunlit = world.cloud_shadow.x > 0.0 ? ae3d_shaders_lit_ground_cloud_shadow(FragPos, vec2(world.cloud_drift.x, world.cloud_drift.y)) : ae3d_shaders_lit_cloud_shadow(FragPos, vec2(world.cloud_drift.z, world.cloud_drift.w));
    if (smoke.across.w > 0.5 && world.light_count > 0 && world.lights[0].kind == 1) {
        sunlit = sunlit * exp(-0.7 * ae3d_shaders_lit_smoke_over(FragPos, 0.0, 0.0).x);
    }
    if (px_on && material.parallax_steps.z > 0.5 && world.light_count > 0 && world.lights[0].kind == 1) {
        shaded = shaded * ae3d_shaders_lit_parallax_shadow(px_layered, px_w, px, uv_dx, uv_dy, normalize(Normal), normalize(world.lights[0].direction), pos_dx, pos_dy);
    }
    vec3 lo = vec3(0.0);
    for (int i = 0; i < 16; i += 1) {
        if (i >= world.light_count) {
            break;
        }
        if (world.lights[i].kind != 1) {
            vec3 gap = world.lights[i].position - FragPos;
            if (dot(gap, gap) * world.lights[i].quadratic > 64.0) {
                continue;
            }
            if (world.lights[i].kind == 2 && dot(normalize(-gap), normalize(world.lights[i].direction)) < world.lights[i].cos_outer) {
                continue;
            }
        }
        DirectLight dl = ae3d_shaders_lit_direct_light(world.lights[i], norm, view_dir, albedo, f0, f90, ndotv, by_lights, metal, again_by_lights, coat, coat_by_lights, coat_n, lobe, grain.along);
        lo = lo + (i == 0 ? (dl.lit * shaded + dl.through * shaded_back) * sunlit : dl.lit + dl.through);
    }
    if ((ae_held1 ? 0.0 : material.glitter) > 0.0 && eye.wide_lights == 0 && world.light_count > 0 && world.lights[0].kind == 1) {
        lo = lo + ae3d_shaders_lit_glitter(norm, view_dir, world.lights[0]) * sunlit * shaded;
    }
    if (grid.dims.w > 0.5) {
        vec3 place = FragPos;
        bool lamp_rays = (ae_held4 ? 0 : world.rays) == 1 && shading.shadows != 0;
        if (ae3d_shaders_lit_guides_wanted()) {
            lamp_rays = false;
        }
        if (lamp_rays) {
            place = vec3(ae3d_shaders_lit_quad_mean(place.x), ae3d_shaders_lit_quad_mean(place.y), ae3d_shaders_lit_quad_mean(place.z));
        }
        int cell_at = ae3d_shaders_lit_cluster_of(place);
        int first = int((cluster_words[(cell_at * 2)] + 0.5));
        int count = int((cluster_words[(cell_at * 2 + 1)] + 0.5));
        vec4 shut_one = vec4(0.0);
        vec4 shut_two = vec4(0.0);
        if (lamp_rays && count > 0) {
            int tap = int(ae3d_shaders_lit_quad_place());
            float hid_one = 0.0;
            float hid_two = 0.0;
            if (traced && tap < count) {
                hid_one = ae3d_shaders_lit_lamp_hidden(ae3d_shaders_lit_clustered_light(int((cluster_words[(first + tap)] + 0.5))));
            }
            if (traced && tap + 4 < count) {
                hid_two = ae3d_shaders_lit_lamp_hidden(ae3d_shaders_lit_clustered_light(int((cluster_words[(first + tap + 4)] + 0.5))));
            }
            shut_one = ae3d_shaders_lit_quad_lanes(tap, hid_one);
            if (count > 4) {
                shut_two = ae3d_shaders_lit_quad_lanes(tap, hid_two);
            }
        }
        for (int k2 = 0; k2 < count; k2 += 1) {
            ClusterLamp cl = ae3d_shaders_lit_clustered_light(int((cluster_words[(first + k2)] + 0.5)));
            WorldLight lamp = cl.light;
            vec3 lgap = lamp.position - FragPos;
            float far2 = dot(lgap, lgap);
            if (far2 >= cl.reach * cl.reach) {
                continue;
            }
            if (lamp.kind == 2 && dot(normalize(-lgap), normalize(lamp.direction)) < lamp.cos_outer) {
                continue;
            }
            float fade_out = 1.0 - smoothstep(0.75 * cl.reach, cl.reach, sqrt(far2));
            DirectLight ldl = ae3d_shaders_lit_direct_light(lamp, norm, view_dir, albedo, f0, f90, ndotv, by_lights, metal, again_by_lights, coat, coat_by_lights, coat_n, lobe, grain.along);
            vec3 lit = (ldl.lit + ldl.through) * fade_out;
            float shade = 1.0;
            if (shading.shadows != 0 && dot(lit, vec3(0.333)) > eye.least_light) {
                float by_ray = traced && (ae_held4 ? 0 : world.rays) == 1 ? 1.0 - cl.skip_ray : 0.0;
                if (by_ray < 1.0 && cl.slot >= 0 && grid.lamp_base >= 0) {
                    shade = ae3d_shaders_lit_lamp_shadow(cl.slot, normalize(Normal), FragPos);
                }
                if (by_ray > 0.0) {
                    float seen_of_it = 1.0;
                    if (lamp_rays && k2 < 4) {
                        seen_of_it = 1.0 - shut_one[k2];
                    } else if (lamp_rays && k2 < 8) {
                        seen_of_it = 1.0 - shut_two[(k2 - 4)];
                    } else {
                        seen_of_it = ae3d_shaders_lit_ray_lamp_factor(lamp.position);
                    }
                    shade = mix(shade, seen_of_it, by_ray);
                }
            }
            lo = lo + lit * shade;
        }
    }
    if (world.ray_occlusion > 0.0 && (eye.history < 3 || blend_kind != 0 || draw.apart == 1)) {
        float hidden = 0.0;
        if (traced && ((ae_held0 ? 0 : draw.points) == 0 || blend_kind == 0)) {
            hidden = ae3d_shaders_lit_ray_occluded();
        }
        float shut_in = ae3d_shaders_lit_quad_mean(hidden);
        if (ae3d_shaders_lit_guides_wanted()) {
            shut_in = hidden;
        }
        baked = min(baked, clamp(1.0 - world.ray_occlusion_strength * shut_in, 0.0, 1.0));
    }
    vec2 by_screen = ae3d_shaders_lit_screen_occlusion(blend_kind != 0 || draw.apart != 0);
    float shut = eye.history == 3 ? min(baked, min(by_screen.x, by_screen.y)) : baked * by_screen.x;
    vec4 bounce = vec4(0.0);
    float bounce_reach = 65504.0;
    float coat_reach = 65504.0;
    Mirrored glowing = Mirrored(vec4(0.0), 65504.0);
    float pixel_cone = max(length(dFdx(view_dir)), length(dFdy(view_dir)));
    float rough_limit = reflections.rough_limit;
    if (material.reflection_limit > 0.0) {
        rough_limit = material.reflection_limit;
    }
    int coat_first = 0;
    if (ae3d_shaders_lit_mirrors_apart()) {
        if (ae3d_shaders_lit_coat_leads(f0, f90, adjusted, ndotv, coat, coat_rough, coat_n, view_dir)) {
            coat_first = 1;
        }
    }
    vec2 own_ray = vec2(adjusted, 1.0 - smoothstep(rough_limit * 0.5, rough_limit, min(adjusted, max(mix(stones, material.wet_roughness, over), 0.08))));
    if (ae3d_shaders_lit_mirrors_apart()) {
        if (over > 0.0 && coat_first == 0) {
            own_ray = ae3d_shaders_lit_wet_lobes(over, filmy, stones, rough_limit, ae3d_shaders_lit_luminance(f0), f90, ndotv);
        }
    }
    vec3 lead_way = vec3(0.0);
    Lobe lead_lobe = ae3d_shaders_lit_no_lobe();
    if (ae3d_shaders_lit_mirrors_apart()) {
        float lead_rough = coat_first == 1 ? coat_rough : own_ray.x;
        float lead_part = coat_first == 1 ? 1.0 - smoothstep(rough_limit * 0.5, rough_limit, coat_rough) : own_ray.y;
        if ((ae_held5 ? 0.0 : reflections.reach) > 0.01 && lead_part > 0.0 && world.gi_off == 0 && shading.ibl != 0 && drop.cover <= 0.0) {
            vec3 lead_n = coat_first == 1 ? coat_n : about;
            float lead_f0 = coat_first == 1 ? 0.04 : ae3d_shaders_lit_luminance(f0);
            float lead_f90 = coat_first == 1 ? 1.0 : f90;
            vec3 lead_face = normalize(Normal);
            if (dot(lead_face, view_dir) < 0.0) {
                lead_face = -lead_face;
            }
            lead_way = ae3d_shaders_lit_lobe_way(lead_n, view_dir, lead_rough, lead_face, ae3d_shaders_lit_even_noise(1), lead_f0, lead_f90);
            if ((ae_held6 ? 0.0 : reflections.air_colour.w) > 0.0) {
                float lead_share = 0.0;
                float lead_shows = 0.0;
                if (coat_first == 1) {
                    lead_share = ae3d_shaders_lit_coat_mirrors(1.0, coat_rough, coat_n, view_dir);
                    lead_shows = lead_share * coat;
                } else {
                    lead_share = ae3d_shaders_lit_luminance(ae3d_shaders_lit_base_mirrors(f0, f90, lead_rough, ndotv, 0.0, coat_n, view_dir));
                    lead_shows = lead_share;
                    if (coat > 0.0) {
                        lead_shows = lead_share * (1.0 - coat * ae3d_shaders_lit_coat_fresnel(clamp(dot(coat_n, view_dir), 0.001, 1.0)));
                    }
                }
                lead_lobe = ae3d_shaders_lit_lobe_of(lead_n, view_dir, lead_rough, lead_f0, lead_f90, lead_share);
                if (lead_lobe.count > 0) {
                    float given = lead_part * shading.ibl_intensity * material.exposure;
                    Mirrored sent = ae3d_shaders_lit_glow_light(lead_lobe, lead_face, lead_rough, pixel_cone, lead_shows * given / max(eye.least_light, 0.0000001));
                    glowing = Mirrored(vec4(sent.light.xyz * given, 1.0), sent.far);
                }
            }
        }
    }
    if ((ae_held5 ? 0.0 : reflections.reach) > 0.01 && own_ray.y > 0.0 && world.gi_off == 0 && shading.ibl != 0) {
        vec3 reflected_dir = reflect(-view_dir, about);
        vec3 face = normalize(Normal);
        if (dot(face, view_dir) < 0.0) {
            face = -face;
        }
        if (ae3d_shaders_lit_guides_wanted()) {
            reflected_dir = ae3d_shaders_lit_lobe_way(about, view_dir, adjusted, face, ae3d_shaders_lit_white_noise(1), ae3d_shaders_lit_luminance(f0), f90);
        }
        Lobe own_lobe = ae3d_shaders_lit_no_lobe();
        if (ae3d_shaders_lit_mirrors_apart()) {
            if (coat_first == 0 && drop.cover <= 0.0) {
                reflected_dir = lead_way;
                own_lobe = lead_lobe;
            }
        }
        if (dot(face, reflected_dir) > 0.0) {
            Mirrored hit_light = ae3d_shaders_lit_mirror_light(face, reflected_dir, own_lobe, own_ray.x, pixel_cone);
            bounce = vec4(hit_light.light.xyz, hit_light.light.w * own_ray.y);
            if (bounce.w > 0.0) {
                bounce_reach = hit_light.far;
            }
        }
    }
    vec4 coat_bounce = vec4(0.0);
    vec3 through_drop = vec3(0.0);
    int rays = 0;
    if (coat > 0.0 && (ae_held5 ? 0.0 : reflections.reach) > 0.01 && coat_rough < rough_limit && world.gi_off == 0 && shading.ibl != 0) {
        rays = 1;
    }
    if (drop.cover > 0.0) {
        rays = drop.pixel > 0.15 && (ae_held5 ? 0.0 : reflections.reach) > 0.01 ? 4 : 1;
    }
    int ray = 0;
    while (ray < 4) {
        if (ray >= rays) {
            break;
        }
        vec3 coat_face = normalize(Normal);
        float coat_fade = 1.0 - smoothstep(rough_limit * 0.5, rough_limit, coat_rough);
        Lobe coat_lobe = ae3d_shaders_lit_no_lobe();
        vec3 coat_dir = reflect(-view_dir, coat_n);
        float satin = coat_rough;
        vec3 around = vec3(0.0);
        float lets = 1.0;
        if (drop.cover > 0.0) {
            vec2 shift = rays == 1 ? vec2(0.0, 0.0) : vec2(float((ray & 1)) * 0.5 - 0.25, float((ray >> 1)) * 0.5 - 0.25);
            vec4 through = ae3d_shaders_lit_drop_way(drop, view_dir, shift);
            coat_dir = through.xyz;
            lets = through.w;
            if (dot(coat_face, coat_dir) < 0.0) {
                coat_face = -coat_face;
            }
            satin = 0.1;
            around = ae3d_shaders_lit_scene_reflection(FragPos, coat_dir, 0.1);
        } else {
            if (dot(coat_face, view_dir) < 0.0) {
                coat_face = -coat_face;
            }
            if (ae3d_shaders_lit_guides_wanted()) {
                coat_dir = ae3d_shaders_lit_lobe_way(coat_n, view_dir, coat_rough, coat_face, ae3d_shaders_lit_white_noise(2), 0.04, 1.0);
            }
            if (ae3d_shaders_lit_mirrors_apart()) {
                if (coat_first == 1) {
                    coat_dir = lead_way;
                    coat_lobe = lead_lobe;
                }
            }
        }
        vec4 coat_seen = vec4(0.0);
        if ((ae_held5 ? 0.0 : reflections.reach) > 0.01 && dot(coat_face, coat_dir) > 0.0) {
            Mirrored coat_light = ae3d_shaders_lit_mirror_light(coat_face, coat_dir, coat_lobe, satin, pixel_cone);
            coat_seen = coat_light.light;
            if (drop.cover <= 0.0) {
                coat_bounce = vec4(coat_seen.xyz, coat_seen.w * coat_fade);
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
    vec3 apart = abs(norm - coat_n) + abs(about - coat_n);
    int same_face = apart.x + apart.y + apart.z == 0.0 ? 1 : 0;
    int coated = coat > 0.0 && coat_bounce.w < 1.0 ? same_face : 0;
    SkyProbed under = ae3d_shaders_lit_sky_lit_probed(coated, bounce, norm, view_dir, about, albedo, f0, f90, adjusted, metal, ndotv, again);
    vec3 around_seen = ae3d_shaders_lit_coat_sky_probed(coat_bounce, under, same_face, view_dir, coat_n, coat, coat_rough);
    vec3 around_lit = around_seen * shut;
    vec3 colour0 = around_lit + lo;
    float distance_to_camera = length(FragPos - eye.position);
    vec3 colour2 = colour0 + ae3d_shaders_lit_caustic_light(FragPos, norm) * albedo;
    vec3 colour3 = colour2 * material.exposure;
    vec3 colour4 = colour3;
    if ((ae_held1 ? 0.0 : material.embers) > 0.0) {
        colour4 = colour3 + ae3d_shaders_lit_ember_light();
    }
    vec3 glow = material.emissive;
    if (material.emissive_map > 1) {
        glow = HookData.xyz;
    }
    if (inside == 0 && (material.emissive_map == 1 || material.emissive_map == 3)) {
        colour4 = colour4 + glow * texture(emissive_map, uv).rgb;
    } else if (inside == 0) {
        colour4 = colour4 + glow;
    }
    colour4 = colour4 + own_light;
    float opacity = material.alpha;
    if (blend_kind == 3) {
        vec3 reflected = ae3d_shaders_lit_fresnel_schlick(ndotv, f0, f90);
        opacity = max(0.0001, 1.0 - (1.0 - material.alpha) * (1.0 - reflected.x));
        if (drop.cover + drop.veil + drop.dirt > 0.0) {
            through_drop = through_drop * drop.cover;
            vec3 mean = vec3(0.0);
            if (drop.veil + drop.dirt > 0.0) {
                mean = ae3d_shaders_lit_scene_reflection(FragPos, -view_dir, 0.7);
            }
            vec3 glare = vec3(0.0);
            float toward = -1.0;
            if (drop.dirt > 0.0 && world.light_count > 0 && world.lights[0].kind == 1) {
                glare = world.lights[0].colour * ae3d_shaders_lit_kelvin_to_rgb(world.lights[0].temperature) * (world.lights[0].intensity * shaded);
                toward = -dot(view_dir, normalize(world.lights[0].direction));
            }
            vec4 wears = ae3d_shaders_lit_glass_wears(drop, through_drop, mean, glare, toward);
            colour4 = colour4 + wears.xyz * (1.0 - reflected.x);
            opacity = 1.0 - (1.0 - opacity) * wears.w;
        }
        colour4 = colour4 / opacity;
    } else if ((ae_held1 ? 0.0 : material.glass_ior) > 1.0) {
        float eta = 1.0 / (ae_held1 ? 0.0 : material.glass_ior);
        float cosine = ndotv;
        float bend = eta * cosine - sqrt(1.0 - eta * eta * (1.0 - cosine * cosine));
        vec3 through_dir = norm * bend - view_dir * eta;
        vec3 through_sky = ae3d_shaders_lit_scene_reflection(FragPos, through_dir, adjusted);
        vec3 fresnel = ae3d_shaders_lit_fresnel_schlick(cosine, f0, 1.0);
        colour4 = colour4 * fresnel + through_sky * albedo * (vec3(1.0) - fresnel);
    }
    vec3 colour = colour4;
    float haze = 0.0;
    if (weather.fog != 0) {
        float fog_reach = distance_to_camera;
        if (weather.fog_height.y > 0.0) {
            fog_reach = distance_to_camera * ae3d_shaders_lit_fog_height_share(eye.position, FragPos);
        }
        haze = clamp(smoothstep(weather.fog_start, weather.fog_end, fog_reach) * weather.fog_intensity, 0.0, 1.0);
        colour = mix(colour4, ae3d_shaders_lit_fog_light(FragPos - eye.position), haze);
    }
    float final0 = own_alpha * material.alpha;
    float final1 = final0;
    if (material.alpha >= 0.99) {
        final1 = 1.0;
    }
    float final_alpha = final1;
    if (blend_kind != 0) {
        final_alpha = own_alpha * opacity * ParticleAlpha * ae3d_shaders_lit_soft_fade();
    } else if (eye.film != 0) {
        level = clamp(normalize(Normal).y, 0.0, 1.0);
        float mirrored = max(ae3d_shaders_lit_luminance(around_lit) - under.laid * shut, 0.0) * material.exposure * (1.0 - haze);
        final_alpha = ae3d_shaders_film_film_pack((1.0 - material.porosity) * level * level * (1.0 - bounce.w), mirrored / max(ae3d_shaders_lit_luminance(colour), 0.000001));
    }
    if (ae3d_shaders_lit_mirrors_apart()) {
        float mirror_rough = coat_first == 1 ? coat_rough : own_ray.x;
        bool asked = coat_first == 1 ? coat_rough < rough_limit : own_ray.y > 0.0;
        vec3 shows = vec3(0.0);
        vec3 weight = vec3(0.0);
        if ((ae_held5 ? 0.0 : reflections.reach) > 0.01 && asked && world.gi_off == 0 && shading.ibl != 0 && (ae_held1 ? 0.0 : material.glass_ior) <= 1.0) {
            if (coat_first == 1) {
                float share = ae3d_shaders_lit_coat_mirrors(coat, coat_rough, coat_n, view_dir);
                vec3 below = under.light * (1.0 - coat * ae3d_shaders_lit_coat_fresnel(clamp(dot(coat_n, view_dir), 0.001, 1.0)));
                shows = max(around_seen - below, vec3(0.0)) * (material.exposure / max(share, 0.0001));
                weight = vec3(share);
            } else {
                shows = under.reflected * again * (shading.ibl_intensity * material.exposure);
                weight = ae3d_shaders_lit_base_mirrors(f0, f90, adjusted, ndotv, coat, coat_n, view_dir);
            }
            weight = min(weight * (shut * (1.0 - haze)), vec3(1.0));
        }
        vec3 left = max(colour - shows * weight, vec3(0.0));
        float told_reach = coat_first == 1 ? coat_reach : bounce_reach;
        vec3 sent_light = coat_first == 1 ? glowing.light.xyz : glowing.light.xyz * again;
        if (ae3d_shaders_lit_luminance(sent_light) > ae3d_shaders_lit_luminance(shows)) {
            told_reach = glowing.far;
        }
        if (ae3d_shaders_lit_luminance(weight) > 0.0) {
            shows = shows + sent_light;
        }
        vec2 told_way = ae3d_shaders_lit_oct_encode(coat_first == 1 ? coat_n : norm) * 0.5 + vec2(0.5);
        out_colour = vec4(min(left, vec3(65504.0)), final_alpha);
        out_velocity = ae3d_shaders_lit_of_most(moved, final_alpha);
        out_diffuse_of = vec4(vec3(told_way.x, told_way.y, mirror_rough), 1.0);
        out_mirror_of = vec4(vec3(sqrt(weight.x), sqrt(weight.y), sqrt(weight.z)), 1.0);
        out_facing = vec4(min(shows, vec3(65504.0)), ClipNow.w);
        out_reach = told_reach;
        if (ae_gone) { discard; }
        return;
    }
    out_colour = vec4(min(colour, vec3(65504.0)), final_alpha);
    out_velocity = ae3d_shaders_lit_of_most(moved, final_alpha);
    out_diffuse_of = vec4(albedo * (1.0 - metal), 1.0);
    out_mirror_of = vec4(ae3d_shaders_lit_guide_mirror(f0, f90, adjusted, ndotv, coat, coat_rough, coat_n, view_dir), 1.0);
    out_facing = ae3d_shaders_lit_guide_facing(norm, adjusted, f0, f90, ndotv, coat, coat_rough, coat_n, view_dir);
    out_reach = ae3d_shaders_lit_guide_reach(bounce_reach, coat_reach, f0, f90, adjusted, ndotv, coat, coat_rough, coat_n, view_dir);
    if (ae_gone) { discard; }
}
