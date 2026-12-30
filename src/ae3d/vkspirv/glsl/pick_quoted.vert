#version 450
// pick_vertex: written by ae3d.gpu from its quote.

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
struct Skin {
    int base;
    int prev_base;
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
};
layout(std430, set = 0, binding = 10) readonly buffer skin_rows_buffer { vec4 skin_rows[]; };
layout(location = 0) in vec3 inPosition;
layout(location = 1) in vec2 inTexCoord;
layout(location = 2) in vec3 inNormal;
layout(location = 3) in mat4 instanceModel;
layout(location = 7) in vec3 instanceColor;
layout(location = 8) in vec4 inJoints;
layout(location = 9) in vec4 inWeights;
layout(location = 13) in vec4 instanceExtras;
layout(location = 14) in vec4 inColour;
layout(location = 11) in vec4 instanceData;

layout(location = 0) out vec2 fragTexCoord;
layout(location = 1) out vec3 Normal;
layout(location = 2) out vec3 FragPos;
layout(location = 3) out vec3 BindPos;
layout(location = 4) out float ClipLimb;
layout(location = 5) out float Instance;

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

mat4 ae3d_shaders_lit_skin_bone(float joint) {
    int j = skin.base + int((joint + 0.5)) * 4;
    return mat4(skin_rows[j], skin_rows[(j + 1)], skin_rows[(j + 2)], skin_rows[(j + 3)]);
}

mat4 ae3d_shaders_lit_skin_now_of() {
    return ((((inWeights.x * ae3d_shaders_lit_skin_bone(inJoints.x)) + (inWeights.y * ae3d_shaders_lit_skin_bone(inJoints.y))) + (inWeights.z * ae3d_shaders_lit_skin_bone(inJoints.z))) + (inWeights.w * ae3d_shaders_lit_skin_bone(inJoints.w)));
}

float ae3d_shaders_lit_instance_opacity(float held, float along) {
    if (held < 2.0) {
        return held;
    }
    float both = held - 2.0;
    float first = floor(both / 2048.0);
    return mix(first, both - first * 2048.0, clamp(along, 0.0, 1.0)) / 2047.0;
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

vec3 ae3d_shaders_lit_pushed_bend(vec3 p, vec3 foot, vec2 lean) {
    float size = length(lean);
    if (size <= 0.0) {
        return vec3(0.0);
    }
    float reach = max(draw.sway.w, 0.01);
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

vec3 ae3d_shaders_lit_leaf_shake(float spot) {
    return vec3(sin(world.wind_clock.x * (6.283185307179586 * 2867.0 / 1024.0) + spot), sin(world.wind_clock.x * (6.283185307179586 * 3739.0 / 1024.0) + spot * 1.31 + 1.7), cos(world.wind_clock.x * (6.283185307179586 * 2381.0 / 1024.0) + spot * 0.83));
}

vec3 ae3d_shaders_lit_wind_sway(vec3 p, vec3 origin, vec2 drift) {
    if (draw.sway_mode == 0 || world.wind.z <= 0.0) {
        return vec3(0.0);
    }
    vec2 dir = vec2(world.wind.x, world.wind.y);
    vec2 across = vec2(0.0 - world.wind.y, world.wind.x);
    float push = ae3d_shaders_lit_wind_push(origin.xz, drift) / max(draw.sway.x, 0.05);
    float phase = ae3d_shaders_lit_cloud_hash(vec3(floor(origin.x * 8.0), floor(origin.z * 8.0), 17.0)) * 6.2831853;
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
        vec3 shake = ae3d_shaders_lit_leaf_shake(phase + p.x * 1.9 + p.y * 2.7 + p.z * 1.3) * flutter;
        float drop = (lean * lean + side * side) * 0.5 / max(rise, reach * 0.1);
        return vec3(dir.x * lean + across.x * side, 0.0 - drop, dir.y * lean + across.y * side) + shake;
    } else if (draw.sway_mode == 2) {
        float tip = h * h;
        float lean = min(push * 0.5, 0.9) * reach * tip * (0.75 + 0.25 * sin(world.wind_clock.x * (6.283185307179586 * 921.0 / 1024.0) + phase + dot(origin.xz, dir) * 0.35));
        float drop = lean * lean * 0.5 / max(rise, reach * 0.1);
        return vec3(dir.x * lean, 0.0 - drop, dir.y * lean);
    }
    float away = length(p - origin);
    float w = min(away / reach, 1.0);
    float stream = 0.15 * push * reach * w;
    float ripple = 0.07 * reach * w * (0.3 + push) * sin(away * (6.2831853 / max(reach * 0.6, 0.05)) - world.wind_clock.x * (6.283185307179586 * 1638.0 / 1024.0) + phase);
    return vec3(dir.x * stream + across.x * ripple, ripple * 0.3, dir.y * stream + across.y * ripple);
}

void main() {
    float clip_limb = ae3d_shaders_lit_clip_limb_of(inJoints, inWeights);
    mat4 model_matrix = draw.instanced != 0 ? (draw.model * instanceModel) : draw.model;
    vec4 posed0 = vec4(inPosition, 1.0);
    vec4 posed = posed0;
    vec3 posed_normal = inNormal;
    if (draw.skinned != 0) {
        mat4 skin_now = ae3d_shaders_lit_skin_now_of();
        posed = (skin_now * posed0);
        posed_normal = (mat3(skin_now) * inNormal);
    }
    vec3 frag_pos0 = (model_matrix * posed).xyz;
    vec3 frag_pos = frag_pos0;
    vec4 clip_now0 = ((eye.view_projection * model_matrix) * posed);
    vec4 clip_now = clip_now0;
    vec3 tint0 = draw.instanced != 0 && draw.instance_colour > 0 ? instanceColor : vec3(1.0, 1.0, 1.0);
    vec4 hook_extras0 = ae3d_shaders_lit_hook_extras(tint0, inTexCoord.y);
    vec4 hook_data0 = ae3d_shaders_lit_hook_data();
    vec3 tint = tint0;
    vec4 paint = vec4(1.0);
    if (draw.vertex_colour != 0) {
        paint = inColour;
        tint = tint0 * inColour.xyz;
    }
    HookVertex hooked = ae3d_shaders_lit_vertex_hook(HookVertex(frag_pos0, normalize((mat3(model_matrix) * posed_normal)), inTexCoord, tint, paint, posed.xyz, model_matrix[3].xyz, hook_extras0, eye.position, world.wind_clock.x, world.wind, hook_data0));
    vec3 hook_shift = hooked.position - frag_pos0;
    vec3 stood = frag_pos0;
    if (dot(hook_shift, hook_shift) > 0.0) {
        stood = hooked.position;
        frag_pos = stood;
        clip_now = (eye.view_projection * vec4(stood, 1.0));
    }
    if (draw.sway.z > 0.0 && presses.count > 0) {
        vec3 foot = model_matrix[3].xyz;
        vec2 lean = ae3d_shaders_lit_pushed_lean(vec3(stood.x, foot.y, stood.z), 0);
        stood = stood + ae3d_shaders_lit_pushed_bend(stood, foot, lean * draw.sway.z);
        frag_pos = stood;
        clip_now = (eye.view_projection * vec4(stood, 1.0));
    }
    if (draw.sway_mode != 0) {
        frag_pos = stood + ae3d_shaders_lit_wind_sway(stood, model_matrix[3].xyz, world.wind_drift.xy);
        clip_now = (eye.view_projection * vec4(frag_pos, 1.0));
    }
    vec3 normal_out = hooked.normal;
    gl_Position = clip_now;
    fragTexCoord = hooked.uv;
    Normal = normal_out;
    FragPos = frag_pos;
    BindPos = inPosition;
    ClipLimb = clip_limb;
    Instance = float(int(gl_InstanceIndex));
}
