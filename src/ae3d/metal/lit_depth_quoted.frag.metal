// lit_depth: written by ae3d.gpu from its quote.
#include <metal_stdlib>
using namespace metal;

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
    char ae_pad0[480];
    DrawMaterial material;
    char ae_pad1[112];
    Cut cut;
    Wounds wounds;
};
static_assert(sizeof(DrawBlock) == 2688, "DrawBlock: std140");
static_assert(__builtin_offsetof(DrawBlock, material) == 480, "DrawBlock.material: std140");
static_assert(__builtin_offsetof(DrawBlock, cut) == 928, "DrawBlock.cut: std140");
static_assert(__builtin_offsetof(DrawBlock, wounds) == 1056, "DrawBlock.wounds: std140");

struct ae_lit_depth_in {
    float4 ae_frag_coord [[position]];
    float3 BindPos [[user(locn0)]];
    float ClipLimb [[user(locn1)]];
    float2 fragTexCoord [[user(locn2)]];
};

static bool ae3d_shaders_lit_faded_out(float2 pixel, constant Cut& cut) {
    if (cut.fade <= 0.0) {
        return false;
    }
    float grain = fract(52.9829189 * fract(0.06711056 * pixel.x + 0.00583715 * pixel.y));
    return fract(grain + cut.fade_turn) < cut.fade;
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

static bool ae3d_shaders_lit_cut_away(float alpha, int blend, float2 texels, float2 pixel, constant DrawMaterial& material, float2 fragTexCoord, float3 BindPos, constant Cut& cut) {
    float2 across = dfdx(fragTexCoord * texels);
    float2 down = dfdy(fragTexCoord * texels);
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

fragment void ae_lit_depth_fragment(
    ae_lit_depth_in ae_in [[stage_in]],
    constant DrawBlock& ae_set0 [[buffer(0)]],
    texture2d<float> colour_map [[texture(0)]], sampler ae_smp_colour_map [[sampler(0)]]) {
    float4 ae_frag_coord = ae_in.ae_frag_coord;
    float3 BindPos = ae_in.BindPos;
    float ClipLimb = ae_in.ClipLimb;
    float2 fragTexCoord = ae_in.fragTexCoord;
    constant DrawMaterial& material = ae_set0.material;
    constant Cut& cut = ae_set0.cut;
    constant Wounds& wounds = ae_set0.wounds;
    if (ae3d_shaders_lit_faded_out(ae_frag_coord.xy, cut)) {
        discard_fragment();
    }
    if (ae3d_shaders_lit_clipped_away(BindPos, cut, ClipLimb)) {
        discard_fragment();
    }
    if (wounds.count > 0 && ae3d_shaders_lit_wound_depth(BindPos, wounds) < wounds.core) {
        discard_fragment();
    }
    if (material.cutout > 0.0 && ae3d_shaders_lit_cut_away(colour_map.sample(ae_smp_colour_map, fragTexCoord).w, 0, float2(float(colour_map.get_width()), float(colour_map.get_height())), ae_frag_coord.xy, material, fragTexCoord, BindPos, cut)) {
        discard_fragment();
    }
    // kept
}
