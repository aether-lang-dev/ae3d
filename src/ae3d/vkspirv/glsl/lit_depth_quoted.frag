#version 450
// lit_depth: written by ae3d.gpu from its quote.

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
struct Wounds {
    int count;
    vec4 data[96];
    vec4 layers[4];
    float core;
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
    vec4 draw_unread[30];
    DrawMaterial material;
    vec4 shading_unread[7];
    Cut cut;
    Wounds wounds;
};
layout(set = 0, binding = 1) uniform sampler2D colour_map;

layout(location = 0) in vec3 BindPos;
layout(location = 1) in float ClipLimb;
layout(location = 2) in vec2 fragTexCoord;

bool ae3d_shaders_lit_faded_out(vec2 pixel) {
    if (cut.fade <= 0.0) {
        return false;
    }
    float grain = fract(52.9829189 * fract(0.06711056 * pixel.x + 0.00583715 * pixel.y));
    return fract(grain + cut.fade_turn) < cut.fade;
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

vec3 ae3d_shaders_lit_wound_unturn(vec4 q, vec3 v) {
    vec3 u = -q.xyz;
    vec3 t = cross(u, v) * 2.0;
    return v + t * q.w + cross(u, t);
}

float ae3d_shaders_lit_wound_depth(vec3 p) {
    float best = 2.0;
    for (int i = 0; i < 32; i += 1) {
        if (i >= wounds.count) {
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

bool ae3d_shaders_lit_cut_away(float alpha, int blend, vec2 texels, vec2 pixel) {
    vec2 across = dFdx(fragTexCoord * texels);
    vec2 down = dFdy(fragTexCoord * texels);
    float small = clamp(0.5 * log2(max(max(dot(across, across), dot(down, down)), 1.0)), 0.0, 1.0);
    vec3 out_of = cross(dFdx(BindPos), dFdy(BindPos));
    if (small <= 0.0 || blend != 0 || alpha >= 1.0 || alpha <= 0.0) {
        return alpha < material.cutout;
    }
    vec3 way = out_of * inversesqrt(max(dot(out_of, out_of), 1e-30));
    float step_on = dot(way, BindPos * 16.0 + vec3(0.8191725, 0.6710436, 0.5497005));
    float grain = fract(52.9829189 * fract(0.06711056 * pixel.x + 0.00583715 * pixel.y));
    float level = fract(grain + cut.fade_turn + step_on);
    return alpha < mix(material.cutout, level, small);
}

void main() {
    if (ae3d_shaders_lit_faded_out(gl_FragCoord.xy)) {
        discard;
    }
    if (ae3d_shaders_lit_clipped_away(BindPos)) {
        discard;
    }
    if (wounds.count > 0 && ae3d_shaders_lit_wound_depth(BindPos) < wounds.core) {
        discard;
    }
    if (material.cutout > 0.0 && ae3d_shaders_lit_cut_away(texture(colour_map, fragTexCoord).w, 0, vec2(textureSize(colour_map, 0)), gl_FragCoord.xy)) {
        discard;
    }
    // kept
}
