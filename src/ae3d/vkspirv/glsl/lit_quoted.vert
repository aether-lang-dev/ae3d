#version 450
// lit_vertex: written by ae3d.gpu from its quote.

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
struct Overhead {
    vec4 rows[16];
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
struct Skin {
    int base;
    int prev_base;
};
struct Presses {
    vec4 at[32];
    vec4 motion[32];
    int count;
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
layout(std140, set = 0, binding = 0) uniform DrawBlock {
    Draw draw;
    DrawMaterial material;
    vec4 shading_unread[7];
    Cut cut;
    vec4 wounds_unread[102];
    vec4 damage_unread[7];
    Skin skin;
};
layout(std140, set = 1, binding = 0) uniform CameraBlock {
    Eye eye;
};
layout(std140, set = 2, binding = 0) uniform WorldBlock {
    WorldState world;
    vec4 weather_unread[3];
    Presses presses;
    Overhead overhead;
};
layout(set = 1, binding = 10) uniform sampler2D shelter_map;
layout(set = 0, binding = 4) uniform sampler2D field_map;
layout(std430, set = 0, binding = 10) readonly buffer skin_rows_buffer { vec4 skin_rows[]; };
layout(location = 0) in vec3 inPosition;
layout(location = 1) in vec2 inTexCoord;
layout(location = 2) in vec3 inNormal;
layout(location = 3) in mat4 instanceModel;
layout(location = 7) in vec3 instanceColor;
layout(location = 8) in vec4 inJoints;
layout(location = 9) in vec4 inWeights;
layout(location = 10) in float inOcclusion;
layout(location = 12) in vec2 inMaskUV;
layout(location = 13) in vec4 instanceExtras;
layout(location = 14) in vec4 inColour;
layout(location = 15) in vec4 inSplat;
layout(location = 11) in vec4 instanceData;

layout(location = 0) out vec2 fragTexCoord;
layout(location = 1) out vec3 Normal;
layout(location = 2) out vec3 FragPos;
layout(location = 3) out vec3 InstanceColor;
layout(location = 4) out vec4 FragPosLightSpace;
layout(location = 5) out float Occlusion;
layout(location = 6) out vec4 ClipNow;
layout(location = 7) out vec4 ClipPrev;
layout(location = 8) out vec3 BindPos;
layout(location = 9) out float ClipLimb;
layout(location = 10) out vec2 MaskUV;
layout(location = 11) out float ParticleAlpha;
layout(location = 12) out vec3 FlipNext;
layout(location = 13) out vec4 Splat;
layout(location = 14) out vec4 HookData;

struct StreakPlace {
    mat4 frame;
    float alpha;
};

struct Blade {
    vec3 at;
    vec3 root;
    float height;
    vec3 normal;
    vec2 uv;
    vec3 tint;
};

struct HookVertex {
    vec3 position;
    vec3 normal;
    vec2 uv;
    vec3 colour;
    vec4 paint;
    vec3 local;
    vec3 origin;
    vec4 extras;
    vec3 eye;
    float time;
    vec4 wind;
    vec4 data;
};

float ae3d_shaders_lit_clip_joint_on(float joint) {
    int j = int((joint + 0.5));
    int w = j >> 5;
    int word = w < 4 ? (w < 2 ? (w == 0 ? cut.joints0 : cut.joints1) : (w == 2 ? cut.joints2 : cut.joints3)) : (w < 6 ? (w == 4 ? cut.joints4 : cut.joints5) : (w == 6 ? cut.joints6 : cut.joints7));
    return float((word >> (j & 31) & 1));
}

float ae3d_shaders_lit_clip_limb_of(vec4 joints, vec4 weights) {
    if (draw.skinned == 0 || (cut.joints0 | cut.joints1 | cut.joints2 | cut.joints3 | cut.joints4 | cut.joints5 | cut.joints6 | cut.joints7) == 0) {
        return 1.0;
    }
    return weights.x * ae3d_shaders_lit_clip_joint_on(joints.x) + weights.y * ae3d_shaders_lit_clip_joint_on(joints.y) + weights.z * ae3d_shaders_lit_clip_joint_on(joints.z) + weights.w * ae3d_shaders_lit_clip_joint_on(joints.w);
}

float ae3d_shaders_lit_instance_opacity(float held, float along) {
    if (held < 2.0) {
        return held;
    }
    float both = held - 2.0;
    float first = floor(both / 2048.0);
    return mix(first, both - first * 2048.0, clamp(along, 0.0, 1.0)) / 2047.0;
}

vec4 ae3d_shaders_lit_drift_place(vec4 point) {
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
    vec3 share = vec3(fract(point.x + draw.drift_way.x + a + sx), fract(down), fract(point.z + draw.drift_way.z + b + sz));
    return vec4(draw.drift_low.xyz + share * draw.drift_size.xyz, point.w);
}

float ae3d_shaders_lit_shelter_left(vec3 p, int tile) {
    int k = (tile - 1) * 4;
    vec4 r0 = overhead.rows[k];
    vec4 r1 = overhead.rows[k + 1];
    vec4 r2 = overhead.rows[k + 2];
    vec4 r3 = overhead.rows[k + 3];
    float x = dot(r0.xyz, p) + r0.w;
    float y = dot(r1.xyz, p) + r1.w;
    if (x < 0.0 || y < 0.0 || x >= r3.z || y >= r3.z) {
        return 1000000.0;
    }
    vec4 d = texelFetch(shelter_map, ivec2((int(r3.x) + int(x)), (int(r3.y) + int(y))), 0);
    if (d.x >= 1.0) {
        return 1000000.0;
    }
    return d.x * r3.w - dot(r2.xyz, p) - r2.w;
}

float ae3d_shaders_lit_shelter_lands(vec3 p, int tile) {
    if (tile <= 0) {
        return 2.0;
    }
    return 0.5 + ae3d_shaders_lit_shelter_left(p, tile) / max(draw.shelter_fall, 0.0001);
}

vec2 ae3d_shaders_lit_dry_kept(vec3 a, vec3 b) {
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
        vec3 from = a - r0.xyz;
        vec3 way = b - a;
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

float ae3d_shaders_lit_point_least() {
    return draw.point_pixel > 0.0 ? draw.point_pixel * 2.34 : 0.0025;
}

StreakPlace ae3d_shaders_lit_streak_place(int which, vec3 point, float widest, float own, vec2 lens, float lands) {
    vec3 whole = draw.streak.xyz;
    vec3 a = point - whole * 0.5;
    vec2 open_air = ae3d_shaders_lit_dry_kept(a, point + whole * 0.5);
    vec2 kept = vec2(open_air.x, min(open_air.y, lands));
    vec3 from = a + whole * kept.x;
    vec3 along = whole * max(kept.y - kept.x, 0.0);
    vec3 middle = from + along * 0.5;
    float t = clamp(dot(eye.position - from, along) / max(dot(along, along), 0.000001), 0.0, 1.0);
    vec3 near_end = from + along * t;
    float nearest = length(eye.position - near_end);
    vec3 to_eye = eye.position - middle;
    vec3 forward = to_eye / max(length(to_eye), 0.0001);
    vec3 across = whole - forward * dot(whole, forward);
    float seen_long = length(across);
    vec3 side = cross(vec3(0.0, 1.0, 0.0), forward);
    vec3 upright = dot(side, side) > 0.000001 ? normalize(cross(forward, side)) : vec3(0.0, 0.0, 1.0);
    vec3 up = seen_long > 0.0001 ? across / seen_long : upright;
    vec3 right = cross(up, forward);
    float least = ae3d_shaders_lit_point_least();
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
    return StreakPlace(mat4(vec4(right * (wide * shown), 0.0), vec4((along + up * wide) * shown, 0.0), vec4(forward * (wide * shown), 0.0), vec4(middle, 1.0)), seen);
}

float ae3d_shaders_lit_splash_left(vec3 p, int tile) {
    int k = (tile - 1) * 4;
    vec4 r0 = overhead.rows[k];
    vec4 r1 = overhead.rows[k + 1];
    vec4 r2 = overhead.rows[k + 2];
    vec4 r3 = overhead.rows[k + 3];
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
    float d00 = texelFetch(shelter_map, ivec2(x0, y0), 0).x;
    float d10 = texelFetch(shelter_map, ivec2(x1, y0), 0).x;
    float d01 = texelFetch(shelter_map, ivec2(x0, y1), 0).x;
    float d11 = texelFetch(shelter_map, ivec2(x1, y1), 0).x;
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

float ae3d_shaders_lit_splash_step(float a, float b) {
    return abs(a) < abs(b) ? a : b;
}

vec3 ae3d_shaders_lit_splash_faces(vec3 p, int tile) {
    int k = (tile - 1) * 4;
    vec4 r0 = overhead.rows[k];
    vec4 r1 = overhead.rows[k + 1];
    vec4 r3 = overhead.rows[k + 3];
    int last = int(r3.z) - 1;
    int x = clamp(int((dot(r0.xyz, p) + r0.w)), 0, last);
    int y = clamp(int((dot(r1.xyz, p) + r1.w)), 0, last);
    int x0 = int(r3.x);
    int y0 = int(r3.y);
    float own = texelFetch(shelter_map, ivec2((x0 + x), (y0 + y)), 0).x;
    float along = ae3d_shaders_lit_splash_step(texelFetch(shelter_map, ivec2((x0 + min(x + 1, last)), (y0 + y)), 0).x - own, own - texelFetch(shelter_map, ivec2((x0 + clamp(x - 1, 0, last)), (y0 + y)), 0).x);
    float over = ae3d_shaders_lit_splash_step(texelFetch(shelter_map, ivec2((x0 + x), (y0 + min(y + 1, last))), 0).x - own, own - texelFetch(shelter_map, ivec2((x0 + x), (y0 + clamp(y - 1, 0, last))), 0).x);
    return normalize((r0.xyz * along + r1.xyz * over) * r3.w - overhead.rows[k + 2].xyz);
}

uint ae3d_shaders_lit_splash_turn(int which) {
    return uint(which) * uint(-1640531527);
}

float ae3d_shaders_lit_splash_kind(int which) {
    uint h = ae3d_shaders_lit_splash_turn(which) * uint(-1028477379);
    h = h ^ h >> 15u;
    return float((h * uint(-2048144777) >> 8u)) / 16777216.0;
}

bool ae3d_shaders_lit_splash_is_ring(int which) {
    return fract(ae3d_shaders_lit_splash_kind(which) * 256.0) < draw.streak.w;
}

StreakPlace ae3d_shaders_lit_splash_place(int which, vec3 point, float across, float tall) {
    StreakPlace nowhere = StreakPlace(mat4(vec4(0.0), vec4(0.0), vec4(0.0), vec4(eye.position, 1.0)), 0.0);
    if (draw.shelter <= 0) {
        return nowhere;
    }
    int sheds = draw.shelter / 16;
    int tile = draw.shelter - sheds * 16;
    vec3 way = overhead.rows[(tile - 1) * 4 + 2].xyz;
    if (way.y > -0.05) {
        return nowhere;
    }
    vec2 lean = vec2(way.x / way.y, way.z / way.y);
    vec2 corner = vec2(draw.drift_low.x - lean.x * eye.position.y, draw.drift_low.z - lean.y * eye.position.y);
    vec2 at = vec2(corner.x + draw.drift_size.x * fract((point.x - corner.x) / draw.drift_size.x), corner.y + draw.drift_size.z * fract((point.z - corner.y) / draw.drift_size.z));
    vec3 over = vec3(at.x + lean.x * eye.position.y, eye.position.y, at.y + lean.y * eye.position.y);
    float left = ae3d_shaders_lit_splash_left(over, tile);
    if (left > 900000.0) {
        return nowhere;
    }
    if (sheds > 0) {
        if (ae3d_shaders_lit_shelter_left(over, sheds) - ae3d_shaders_lit_shelter_left(over, tile) > 0.01) {
            return nowhere;
        }
    }
    vec3 land = over + way * left;
    vec2 kept = ae3d_shaders_lit_dry_kept(land, land + vec3(0.0, 0.02, 0.0));
    if (kept.y <= kept.x) {
        return nowhere;
    }
    vec3 faces = ae3d_shaders_lit_splash_faces(over, tile);
    float breaks = smoothstep(0.3, 0.7, -dot(faces, way));
    if (breaks <= 0.0 || ae3d_shaders_lit_splash_is_ring(which) && faces.y < 0.97) {
        return nowhere;
    }
    float age = clamp(1.0 - (point.y - draw.drift_low.y) / draw.drift_size.y, 0.0, 1.0);
    vec3 to_eye = eye.position - land;
    float off = max(length(to_eye), 0.0001);
    vec3 forward = to_eye / off;
    vec3 side = cross(faces, forward);
    vec3 right = dot(side, side) > 0.000001 ? normalize(side) : normalize(cross(faces, vec3(0.0, 0.0, 1.0)));
    float above = dot(faces, forward);
    vec3 up = normalize(mix(faces, cross(forward, right), above * above));
    float grown = max(off * ae3d_shaders_lit_point_least() / max(across, 0.0001), 1.0);
    float reach = min(draw.drift_size.x, draw.drift_size.z) * 0.5;
    float inside = clamp((reach - length(land - draw.drift_low.xyz - draw.drift_size.xyz * 0.5)) / (reach * 0.3), 0.0, 1.0);
    float many = inside * breaks / (grown * grown);
    float place = float((ae3d_shaders_lit_splash_turn(which) >> 8u)) / 16777216.0;
    float drawn = clamp((many * 1.15 - place) / max(many * 0.15, 0.000001), 0.0, 1.0);
    float own = 0.35 - 0.32 * log(1.0 - 0.96 * fract(place * 64.0));
    bool ring = ae3d_shaders_lit_splash_is_ring(which);
    float wide0 = across * grown * own * (0.35 + 0.65 * sqrt(age));
    float high0 = tall * grown * own * (0.75 + 0.5 * fract(place * 4096.0)) * (0.2 + 3.2 * age * (1.0 - age));
    float wide = ring ? across * grown * own * (0.2 + 1.8 * age) : wide0;
    float high = ring ? wide : high0;
    vec3 stands = ring ? cross(right, faces) : up;
    vec3 foot = ring ? faces * (0.005 + 0.001 * off) : up * (high0 * 0.5);
    vec3 past = draw.streak.xyz - forward * dot(draw.streak.xyz, forward);
    float gone = length(past);
    vec3 dir = gone > 0.0001 ? past / gone : vec3(0.0);
    float r_along = dot(right, dir);
    float u_along = dot(stands, dir);
    float extent = max(abs(r_along) * wide + abs(u_along) * high, 0.0001);
    float drawn_out = gone > 0.0001 ? gone / extent : 0.0;
    float spread = 1.0 / (1.0 + drawn_out);
    float seen = drawn * (1.0 - age * age) * spread * clamp((spread - 0.06) / 0.09, 0.0, 1.0);
    float shown = seen > 0.002 ? 1.0 : 0.0;
    return StreakPlace(mat4(vec4((right + dir * (r_along * drawn_out)) * (wide * shown), 0.0), vec4((stands + dir * (u_along * drawn_out)) * (high * shown), 0.0), vec4(forward * (wide * shown), 0.0), vec4(land + foot, 1.0)), seen);
}

vec2 ae3d_shaders_lit_splash_uv(int which) {
    if (draw.flip_columns <= 0 || draw.flip_rows <= 0) {
        return inTexCoord;
    }
    float kind = ae3d_shaders_lit_splash_kind(which);
    int last = draw.flip_columns * draw.flip_rows - 1;
    int any = min(int((kind * float(last))), last - 1);
    int frame = ae3d_shaders_lit_splash_is_ring(which) ? last : any;
    float u = fract(kind * 4096.0) < 0.5 ? inTexCoord.x : 1.0 - inTexCoord.x;
    int row = frame / draw.flip_columns;
    return vec2((float((frame - row * draw.flip_columns)) + u) / float(draw.flip_columns), 1.0 - (float(row) + 1.0 - inTexCoord.y) / float(draw.flip_rows));
}

float ae3d_shaders_lit_row_float(int f) {
    return skin_rows[(f / 4)][(f - f / 4 * 4)];
}

vec4 ae3d_shaders_lit_last_place(int i) {
    if (draw.last_places > 0) {
        return skin_rows[(draw.last_places - 1 + i)];
    }
    int at = (0 - draw.last_places - 1) * 4 + i * 9;
    return vec4(vec3(ae3d_shaders_lit_row_float(at), ae3d_shaders_lit_row_float(at + 1), ae3d_shaders_lit_row_float(at + 2)), 1.0);
}

mat4 ae3d_shaders_lit_skin_bone(float joint) {
    int j = skin.base + int((joint + 0.5)) * 4;
    return mat4(skin_rows[j], skin_rows[(j + 1)], skin_rows[(j + 2)], skin_rows[(j + 3)]);
}

mat4 ae3d_shaders_lit_skin_now_of() {
    return ((((inWeights.x * ae3d_shaders_lit_skin_bone(inJoints.x)) + (inWeights.y * ae3d_shaders_lit_skin_bone(inJoints.y))) + (inWeights.z * ae3d_shaders_lit_skin_bone(inJoints.z))) + (inWeights.w * ae3d_shaders_lit_skin_bone(inJoints.w)));
}

mat4 ae3d_shaders_lit_prev_bone(float joint) {
    int j = skin.prev_base + int((joint + 0.5)) * 3;
    return transpose(mat4(skin_rows[j], skin_rows[(j + 1)], skin_rows[(j + 2)], vec4(vec3(0.0, 0.0, 0.0), 1.0)));
}

mat4 ae3d_shaders_lit_skin_prev_of() {
    return ((((inWeights.x * ae3d_shaders_lit_prev_bone(inJoints.x)) + (inWeights.y * ae3d_shaders_lit_prev_bone(inJoints.y))) + (inWeights.z * ae3d_shaders_lit_prev_bone(inJoints.z))) + (inWeights.w * ae3d_shaders_lit_prev_bone(inJoints.w)));
}

vec4 ae3d_shaders_lit_hook_extras(vec3 tint, float along) {
    if (draw.instanced != 0 && draw.points != 0) {
        return instanceExtras;
    }
    float opacity = 1.0;
    if (draw.instanced != 0 && draw.instance_colour > 1) {
        opacity = ae3d_shaders_lit_instance_opacity(instanceExtras.w, along);
    }
    return vec4(tint, opacity);
}

vec4 ae3d_shaders_lit_hook_data() {
    if (draw.instanced != 0 && draw.points == 0) {
        return instanceData;
    }
    return vec4(0.0);
}

HookVertex ae3d_shaders_lit_vertex_hook(HookVertex v) {
    return v;
}

vec2 ae3d_shaders_lit_pushed_lean(vec3 foot, int then) {
    vec2 lean = vec2(0.0, 0.0);
    float most = 0.0;
    int i = 0;
    while (i < 32) {
        if (i >= presses.count) {
            break;
        }
        vec4 a = presses.at[i];
        vec4 m = presses.motion[i];
        float cx = a.x;
        float cz = a.z;
        float strength = m.x;
        if (then != 0) {
            cx = m.z;
            cz = m.w;
            strength = m.y;
        }
        vec2 d = vec2(foot.x - cx, foot.z - cz);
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

vec3 ae3d_shaders_lit_pushed_bend(vec3 p, vec3 foot, float height, vec2 lean) {
    float size = length(lean);
    if (size <= 0.0) {
        return vec3(0.0);
    }
    float reach = max(height, 0.01);
    float rise = max(p.y - foot.y, 0.0);
    float h = min(rise / reach, 1.5);
    float angle = min(size, 1.0) * 1.3;
    vec2 way = lean / size;
    float over = reach * h * h * sin(angle);
    float drop = rise * h * (1.0 - cos(angle));
    return vec3(way.x * over, 0.0 - drop, way.y * over);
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

float ae3d_shaders_lit_wind_push(vec2 at, vec2 drift) {
    if (world.wind.z <= 0.0) {
        return 0.0;
    }
    float gust = ae3d_shaders_lit_cloud_noise2((at - drift) * (1.0 / 16.0), 6144.0, 91.0);
    return world.wind.z * 0.1 * (1.0 - world.wind.w + world.wind.w * 2.0 * gust);
}

vec3 ae3d_shaders_lit_leaf_shake(float spot, float t) {
    return vec3(sin(t * (6.283185307179586 * 2867.0 / 1024.0) + spot), sin(t * (6.283185307179586 * 3739.0 / 1024.0) + spot * 1.31 + 1.7), cos(t * (6.283185307179586 * 2381.0 / 1024.0) + spot * 0.83));
}

vec3 ae3d_shaders_lit_wind_sway(vec3 p, vec3 origin, int mode, vec4 sway, float cutout, float t, vec2 drift) {
    if (mode == 0 || world.wind.z <= 0.0) {
        return vec3(0.0);
    }
    vec2 dir = vec2(world.wind.x, world.wind.y);
    vec2 across = vec2(0.0 - world.wind.y, world.wind.x);
    float push = ae3d_shaders_lit_wind_push(origin.xz, drift) / max(sway.x, 0.05);
    float phase = ae3d_shaders_lit_cloud_hash(vec3(floor(origin.x * 8.0), floor(origin.z * 8.0), 17.0)) * 6.2831853;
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
        vec3 shake = ae3d_shaders_lit_leaf_shake(phase + p.x * 1.9 + p.y * 2.7 + p.z * 1.3, t) * flutter;
        float drop = (lean * lean + side * side) * 0.5 / max(rise, reach * 0.1);
        return vec3(dir.x * lean + across.x * side, 0.0 - drop, dir.y * lean + across.y * side) + shake;
    } else if (mode == 2) {
        float tip = h * h;
        float lean = min(push * 0.5, 0.9) * reach * tip * (0.75 + 0.25 * sin(t * (6.283185307179586 * 921.0 / 1024.0) + phase + dot(origin.xz, dir) * 0.35));
        float drop = lean * lean * 0.5 / max(rise, reach * 0.1);
        return vec3(dir.x * lean, 0.0 - drop, dir.y * lean);
    }
    float away = length(p - origin);
    float w = min(away / reach, 1.0);
    float stream = 0.15 * push * reach * w;
    float ripple = 0.07 * reach * w * (0.3 + push) * sin(away * (6.2831853 / max(reach * 0.6, 0.05)) - t * (6.283185307179586 * 1638.0 / 1024.0) + phase);
    return vec3(dir.x * stream + across.x * ripple, ripple * 0.3, dir.y * stream + across.y * ripple);
}

Blade ae3d_shaders_lit_meadow_device_blade() {
    float t = inPosition.y;
    float side = inPosition.z;
    vec4 c0 = instanceModel[0];
    vec4 c1 = instanceModel[1];
    vec4 c2 = instanceModel[2];
    vec3 root = c0.xyz;
    float tall = c0.w;
    vec3 way = vec3(c1.x, 0.0, c1.y);
    float lean = c1.w;
    vec3 up = vec3(0.0, 1.0, 0.0);
    vec3 tip = root + up * (tall * sqrt(max(1.0 - lean * lean, 0.0))) + way * (tall * lean);
    vec3 p1 = root + up * (tall * 0.45);
    vec3 p2 = mix(p1, tip, 0.5) + up * (tall * 0.25 * c2.x);
    float u = 1.0 - t;
    vec3 curve = root * (u * u * u) + p1 * (3.0 * u * u * t) + p2 * (3.0 * u * t * t) + tip * (t * t * t);
    vec3 slope = (p1 - root) * (3.0 * u * u) + (p2 - p1) * (6.0 * u * t) + (tip - p2) * (3.0 * t * t);
    vec3 to_eye = normalize(eye.position - root);
    vec3 flat_eye = normalize(vec3(to_eye.x, 0.0, to_eye.z) + vec3(0.0001, 0.0, 0.0));
    vec3 across0 = vec3(0.0 - way.z, 0.0, way.x);
    vec3 eye_side = vec3(0.0 - flat_eye.z, 0.0, flat_eye.x);
    float edge = 1.0 - abs(dot(flat_eye, way));
    vec3 eye_across = eye_side * (step(0.0, dot(across0, eye_side)) * 2.0 - 1.0);
    vec3 across = normalize(mix(across0, eye_across, 0.6 * edge));
    float half_width = c1.z * 0.5 * (1.0 - pow(t, 1.5));
    vec3 at = curve + across * (side * half_width);
    vec3 face0 = normalize(cross(slope, across));
    vec3 face = face0 * (step(0.0, dot(face0, to_eye)) * 2.0 - 1.0);
    vec3 rounded = normalize(face + across * (side * 0.45));
    float far = smoothstep(8.0, 60.0, distance(eye.position, root));
    vec3 normal = normalize(mix(rounded, up, 0.3 + 0.5 * far));
    vec3 tint = mix(draw.meadow_root.xyz, draw.meadow_tip.xyz, t) * instanceColor * (0.7 + 0.3 * t);
    return Blade(at, root, max(tall, 0.01), normal, vec2(c2.y, c2.z), tint);
}

vec4 ae3d_shaders_lit_blade_hash(float cx, float cz, float b) {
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
    return vec4(vec3(float((n & 255u)) + 0.5, float((n >> 8u & 255u)) + 0.5, float((n >> 16u & 255u)) + 0.5), float((n >> 24u)) + 0.5) * (1.0 / 256.0);
}

vec4 ae3d_shaders_lit_field_texel(int x, int y, int w, int h) {
    vec4 c = texelFetch(field_map, ivec2(clamp(x, 0, w - 1), clamp(y, 0, h - 1)), 0);
    return vec4(vec3((c.x * 65280.0 + c.y * 255.0) / 65535.0, c.z, c.w), 0.0);
}

vec4 ae3d_shaders_lit_field_at(vec2 uv, vec2 texels) {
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
    vec4 a = ae3d_shaders_lit_field_texel(ix, iy, w, h);
    vec4 b = ae3d_shaders_lit_field_texel(ix + 1, iy, w, h);
    vec4 c = ae3d_shaders_lit_field_texel(ix, iy + 1, w, h);
    vec4 d = ae3d_shaders_lit_field_texel(ix + 1, iy + 1, w, h);
    return mix(mix(a, b, fx), mix(c, d, fx), fy);
}

Blade ae3d_shaders_lit_meadow_blade() {
    if (draw.meadow == 2) {
        return ae3d_shaders_lit_meadow_device_blade();
    }
    vec4 cell = instanceModel[0];
    float b = floor(inPosition.x + 0.5);
    float t = inPosition.y;
    float side = inPosition.z;
    float cx = floor(cell.x / cell.w + 0.5);
    float cz = floor(cell.z / cell.w + 0.5);
    vec4 r = ae3d_shaders_lit_blade_hash(cx, cz, b);
    float r1 = r.x;
    float r2 = r.y;
    float r3 = r.z;
    float r4 = r.w;
    float r5 = fract(r1 * 7.13 + r4 * 5.31);
    vec2 root_xz = vec2(cell.x + r1 * cell.w, cell.z + r2 * cell.w);
    vec2 uv = vec2((root_xz.x - draw.meadow_field.x) * draw.meadow_field.z, (root_xz.y - draw.meadow_field.y) * draw.meadow_field.w);
    float inside = step(0.0, uv.x) * step(0.0, uv.y) * step(uv.x, 1.0) * step(uv.y, 1.0);
    vec4 ground = ae3d_shaders_lit_field_at(uv, vec2(draw.meadow_heights.z, draw.meadow_heights.w));
    float ground_y = draw.meadow_heights.x + ground.x * draw.meadow_heights.y;
    vec3 root = vec3(root_xz.x, ground_y, root_xz.y);
    float alive = inside * step(r3, ground.y * draw.meadow_lod.z) * (1.0 - step(0.5, ground.z));
    float near = 1.0 - smoothstep(draw.meadow_fade.x, draw.meadow_fade.y, distance(eye.position, root));
    float tall = draw.meadow_blade.x * (0.6 + 0.8 * r4) * near * alive * (1.0 - ground.z);
    float wide = draw.meadow_blade.y * draw.meadow_lod.y * (0.7 + 0.6 * r5) * alive;
    float turn = fract(r1 * 7.13 + r2 * 3.71) * 6.2831853;
    vec2 facing = vec2(cos(turn), sin(turn));
    vec2 across = vec2(0.0 - facing.y, facing.x);
    float lean = tall * (0.1 + 0.3 * r4) * t * t * (1.0 + 1.25 * draw.meadow_lod.w);
    float half_width = wide * 0.5 * (1.0 - t);
    vec3 at = vec3(root.x + across.x * side * half_width + facing.x * lean, ground_y + t * tall, root.z + across.y * side * half_width + facing.y * lean);
    vec3 normal = normalize(vec3(facing.x * 0.6, 1.0, facing.y * 0.6));
    float shade = 1.0 + (r5 - 0.5) * draw.meadow_root.w;
    vec3 tint = mix(draw.meadow_root.xyz, draw.meadow_tip.xyz, t) * shade;
    return Blade(at, root, max(tall, 0.01), normal, uv, tint);
}

void main() {
    float clip_limb = ae3d_shaders_lit_clip_limb_of(inJoints, inWeights);
    vec2 mask_uv = inMaskUV.x < -0.5 ? inTexCoord : inMaskUV;
    mat4 model_matrix0 = draw.instanced != 0 ? (draw.model * instanceModel) : draw.model;
    mat4 model_matrix = model_matrix0;
    float particle_alpha = 1.0;
    if (draw.instanced != 0 && draw.points == 0 && draw.instance_colour > 1) {
        particle_alpha = ae3d_shaders_lit_instance_opacity(instanceExtras.w, inTexCoord.y);
    }
    vec3 flip_next = vec3(0.0, 0.0, -1.0);
    vec2 tex_coord = inTexCoord;
    vec4 splat = inSplat;
    if (draw.instanced != 0 && draw.points != 0) {
        vec4 point = ae3d_shaders_lit_drift_place(instanceModel[0]);
        particle_alpha = instanceExtras.x;
        float lands = ae3d_shaders_lit_shelter_lands(point.xyz, draw.billboard == 4 ? 0 : draw.shelter);
        if (draw.flip_columns > 0 && draw.flip_rows > 0) {
            int frames = draw.flip_columns * draw.flip_rows;
            float at = clamp(instanceExtras.y, 0.0, 1.0) * float((frames - 1));
            int frame = min(int(at), frames - 1);
            int next = min(frame + 1, frames - 1);
            float column = float((frame - frame / draw.flip_columns * draw.flip_columns));
            float row = float((frame / draw.flip_columns));
            tex_coord = vec2((column + inTexCoord.x) / float(draw.flip_columns), 1.0 - (row + 1.0 - inTexCoord.y) / float(draw.flip_rows));
            float next_column = float((next - next / draw.flip_columns * draw.flip_columns));
            float next_row = float((next / draw.flip_columns));
            flip_next = vec3((next_column + inTexCoord.x) / float(draw.flip_columns), 1.0 - (next_row + 1.0 - inTexCoord.y) / float(draw.flip_rows), at - float(frame));
        }
        model_matrix = mat4(draw.model[0] * point.w, draw.model[1] * point.w, draw.model[2] * point.w, vec4(point.xyz, 1.0));
        if (draw.billboard == 3) {
            StreakPlace placed = ae3d_shaders_lit_streak_place(int(gl_InstanceIndex), point.xyz, length(draw.model[0].xyz) * point.w, length(draw.model[1].xyz) * point.w, vec2(draw.lens_spread, draw.lens_focus), lands);
            model_matrix = placed.frame;
            particle_alpha = particle_alpha * placed.alpha;
        } else if (draw.billboard == 4) {
            StreakPlace splash = ae3d_shaders_lit_splash_place(int(gl_InstanceIndex), point.xyz, length(draw.model[0].xyz) * point.w, length(draw.model[1].xyz) * point.w);
            tex_coord = ae3d_shaders_lit_splash_uv(int(gl_InstanceIndex));
            flip_next = vec3(0.0, 0.0, -1.0);
            model_matrix = splash.frame;
            particle_alpha = particle_alpha * splash.alpha;
        } else if (draw.billboard > 0) {
            vec3 to_eye = eye.position - point.xyz;
            vec3 up0 = vec3(0.0, 1.0, 0.0);
            vec3 forward = vec3(0.0);
            if (draw.billboard == 1) {
                forward = normalize(vec3(to_eye.x, 0.0, to_eye.z));
            } else {
                forward = normalize(to_eye);
            }
            vec3 right0 = normalize(cross(up0, forward));
            vec3 up1 = cross(forward, right0);
            float cn = cos(instanceExtras.z);
            float sn = sin(instanceExtras.z);
            vec3 turned = right0 * cn + up1 * sn;
            vec3 up = up1 * cn - right0 * sn;
            vec3 right = turned * max(instanceExtras.w, 1.0);
            float sx = length(draw.model[0].xyz) * point.w;
            float sy = length(draw.model[1].xyz) * point.w;
            float sz = length(draw.model[2].xyz) * point.w;
            model_matrix = mat4(vec4(right * sx, 0.0), vec4(up * sy, 0.0), vec4(forward * sz, 0.0), vec4(point.xyz + up * (sy * draw.lift), 1.0));
            splat = vec4(point.xyz + up * (sy * draw.lift), 0.5 * sy);
        }
        if (lands < 0.5 && draw.billboard != 3) {
            model_matrix = mat4(vec4(0.0), vec4(0.0), vec4(0.0), vec4(point.xyz, 1.0));
            particle_alpha = 0.0;
        }
    }
    vec4 posed0 = vec4(inPosition, 1.0);
    vec4 posed = posed0;
    vec4 posed_prev = posed0;
    if (draw.last_places != 0) {
        posed_prev = ae3d_shaders_lit_last_place(int(gl_VertexIndex));
    }
    vec3 posed_normal = inNormal;
    if (draw.skinned != 0) {
        mat4 skin_now = ae3d_shaders_lit_skin_now_of();
        mat4 skin_prev = ae3d_shaders_lit_skin_prev_of();
        posed_prev = (skin_prev * posed_prev);
        posed = (skin_now * posed0);
        posed_normal = (mat3(skin_now) * inNormal);
    }
    mat4 prev_model_matrix0 = draw.instanced != 0 ? (draw.prev_model * instanceModel) : draw.prev_model;
    mat4 prev_model_matrix = prev_model_matrix0;
    if (draw.instanced > 1) {
        prev_model_matrix = ae3d_shaders_lit_prev_bone(float(int(gl_InstanceIndex)));
    }
    if (draw.instanced != 0 && draw.points != 0) {
        prev_model_matrix = model_matrix;
    }
    vec3 frag_pos0 = (model_matrix * posed).xyz;
    vec3 frag_pos = frag_pos0;
    vec4 clip_now0 = ((eye.view_projection * model_matrix) * posed);
    vec4 clip_now = clip_now0;
    vec4 clip_prev0 = ((eye.prev_view_projection * prev_model_matrix) * posed_prev);
    vec4 clip_prev = clip_prev0;
    vec3 normal0 = normalize((mat3(model_matrix) * posed_normal));
    vec3 tint0 = draw.instanced != 0 && draw.instance_colour > 0 ? instanceColor : vec3(1.0, 1.0, 1.0);
    vec4 hook_extras0 = ae3d_shaders_lit_hook_extras(tint0, inTexCoord.y);
    vec4 hook_data0 = ae3d_shaders_lit_hook_data();
    vec3 tint = tint0;
    vec4 paint = vec4(1.0);
    if (draw.vertex_colour != 0) {
        paint = inColour;
        tint = tint0 * inColour.xyz;
    }
    vec3 was0 = (prev_model_matrix * posed_prev).xyz;
    HookVertex hooked = ae3d_shaders_lit_vertex_hook(HookVertex(frag_pos0, normal0, tex_coord, tint, paint, posed.xyz, model_matrix[3].xyz, hook_extras0, eye.position, world.wind_clock.x, world.wind, hook_data0));
    HookVertex hooked_was = ae3d_shaders_lit_vertex_hook(HookVertex(was0, normal0, tex_coord, tint, paint, posed_prev.xyz, prev_model_matrix[3].xyz, hook_extras0, eye.position, world.wind_clock.y, world.wind, hook_data0));
    vec3 hook_shift = hooked.position - frag_pos0;
    vec3 stood = frag_pos0;
    vec3 stood_was = was0;
    if (dot(hook_shift, hook_shift) > 0.0) {
        stood = hooked.position;
        stood_was = hooked_was.position;
        frag_pos = stood;
        clip_now = (eye.view_projection * vec4(stood, 1.0));
        clip_prev = (eye.prev_view_projection * vec4(stood_was, 1.0));
    }
    tex_coord = hooked.uv;
    if (draw.sway.z > 0.0 && presses.count > 0) {
        vec3 foot = model_matrix[3].xyz;
        vec3 foot_was = prev_model_matrix[3].xyz;
        vec2 lean = ae3d_shaders_lit_pushed_lean(vec3(stood.x, foot.y, stood.z), 0);
        vec2 lean_was = ae3d_shaders_lit_pushed_lean(vec3(stood_was.x, foot_was.y, stood_was.z), 1);
        stood = stood + ae3d_shaders_lit_pushed_bend(stood, foot, draw.sway.w, lean * draw.sway.z);
        stood_was = stood_was + ae3d_shaders_lit_pushed_bend(stood_was, foot_was, draw.sway.w, lean_was * draw.sway.z);
        frag_pos = stood;
        clip_now = (eye.view_projection * vec4(stood, 1.0));
        clip_prev = (eye.prev_view_projection * vec4(stood_was, 1.0));
    }
    if (draw.sway_mode != 0) {
        frag_pos = stood + ae3d_shaders_lit_wind_sway(stood, model_matrix[3].xyz, draw.sway_mode, draw.sway, material.cutout, world.wind_clock.x, world.wind_drift.xy);
        clip_now = (eye.view_projection * vec4(frag_pos, 1.0));
        vec3 was_swayed = stood_was + ae3d_shaders_lit_wind_sway(stood_was, prev_model_matrix[3].xyz, draw.sway_mode, draw.sway, material.cutout, world.wind_clock.y, vec2(world.wind_drift.z, world.wind_drift.w));
        clip_prev = (eye.prev_view_projection * vec4(was_swayed, 1.0));
    }
    vec3 normal_out = hooked.normal;
    vec3 instance_colour = hooked.colour;
    vec4 handed = hooked.data;
    if (draw.instance_colour < 0) {
        handed = vec4(instanceColor, 1.0);
    }
    vec4 light_space = (draw.light_space * vec4(frag_pos, 1.0));
    if (draw.meadow != 0) {
        Blade blade = ae3d_shaders_lit_meadow_blade();
        vec4 bend = vec4(vec3(draw.meadow_blade.z, blade.height, 0.0), 0.0);
        vec3 blade_now = blade.at;
        vec3 blade_was = blade.at;
        if (draw.sway.z > 0.0 && presses.count > 0) {
            blade_now = blade.at + ae3d_shaders_lit_pushed_bend(blade.at, blade.root, blade.height, ae3d_shaders_lit_pushed_lean(blade.root, 0) * draw.sway.z);
            blade_was = blade.at + ae3d_shaders_lit_pushed_bend(blade.at, blade.root, blade.height, ae3d_shaders_lit_pushed_lean(blade.root, 1) * draw.sway.z);
        }
        frag_pos = blade_now + ae3d_shaders_lit_wind_sway(blade_now, blade.root, 2, bend, 0.0, world.wind_clock.x, world.wind_drift.xy);
        vec3 was_at = blade_was + ae3d_shaders_lit_wind_sway(blade_was, blade.root, 2, bend, 0.0, world.wind_clock.y, vec2(world.wind_drift.z, world.wind_drift.w));
        clip_now = (eye.view_projection * vec4(frag_pos, 1.0));
        clip_prev = (eye.prev_view_projection * vec4(was_at, 1.0));
        normal_out = blade.normal;
        tex_coord = blade.uv;
        instance_colour = blade.tint;
        light_space = (draw.light_space * vec4(frag_pos, 1.0));
    }
    gl_Position = clip_now;
    fragTexCoord = tex_coord;
    Normal = normal_out;
    FragPos = frag_pos;
    InstanceColor = instance_colour;
    FragPosLightSpace = light_space;
    Occlusion = inOcclusion;
    ClipNow = clip_now;
    ClipPrev = clip_prev;
    BindPos = inPosition;
    ClipLimb = clip_limb;
    MaskUV = mask_uv;
    ParticleAlpha = particle_alpha;
    FlipNext = flip_next;
    Splat = splat;
    HookData = handed;
}
