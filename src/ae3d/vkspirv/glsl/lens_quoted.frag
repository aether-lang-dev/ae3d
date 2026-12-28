#version 450
// lens: written by ae3d.gpu from its quote.

struct LensDrops {
    vec4 at[255];
    vec4 way[255];
    vec4 cells[240];
};
layout(std140, set = 0, binding = 0) uniform Params {
    vec4 pane;
    LensDrops drops;
    vec4 look;
    vec4 dust;
    vec3 sun_light;
    vec3 sun;
};
layout(set = 0, binding = 1) uniform sampler2D marks;
layout(set = 0, binding = 2) uniform sampler2D near;
layout(set = 0, binding = 3) uniform sampler2D far;
layout(set = 0, binding = 4) uniform sampler2D depth;

struct Bead {
    vec2 out_;
    float radius;
};

float ae3d_shaders_composite_haze_hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

Bead ae3d_shaders_pane_bead_at(sampler2D marks, vec2 p, float cell, float wide, float salt) {
    vec2 id = floor(p / cell);
    float a = ae3d_shaders_composite_haze_hash(id + vec2(salt));
    float b = ae3d_shaders_composite_haze_hash(id + vec2(salt + 31.7));
    float c = ae3d_shaders_composite_haze_hash(id + vec2(salt + 73.1));
    vec2 centre = (id + vec2(0.5) + vec2(a - 0.5, b - 0.5) * 0.35) * cell;
    float water = texture(marks, vec2(centre.x / wide, centre.y)).x;
    float radius = cell * 0.4 * sqrt(clamp((water - c) * 3.0, 0.0, 1.0)) * (0.55 + 0.45 * a);
    vec2 rel = p - centre;
    if (radius <= 0.0 || dot(rel, rel) >= radius * radius) {
        return Bead(vec2(0.0, 0.0), 0.0);
    }
    return Bead(rel / radius, radius);
}

float ae3d_shaders_pane_drop_bend(float lean) {
    return lean * (0.36 + 0.2 * lean * lean);
}

float ae3d_shaders_composite_haze_noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f0 = fract(p);
    vec2 f = f0 * f0 * (vec2(3.0) - f0 * 2.0);
    return mix(mix(ae3d_shaders_composite_haze_hash(i), ae3d_shaders_composite_haze_hash(i + vec2(1.0, 0.0)), f.x), mix(ae3d_shaders_composite_haze_hash(i + vec2(0.0, 1.0)), ae3d_shaders_composite_haze_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

bool ae3d_shaders_depth_camera_sky(float d) {
    if ((0.0) == 0.0) {
        return d <= 0.0;
    }
    return d >= 0.99999;
}

layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 FragColor;

void main() {
    vec2 p = vec2(uv.x * pane.x, uv.y);
    vec2 out_ = vec2(0.0, 0.0);
    float radius = 0.0;
    float steep = 0.8;
    float top = 0.0;
    float cx = min(floor(uv.x * 40.0), 39.0);
    float cy = min(floor(uv.y * 24.0), 23.0);
    float cell = cy * 40.0 + cx;
    float held = drops.cells[int(floor(cell * 0.25))][int(mod(cell, 4.0))];
    int k = 0;
    while (k < 3) {
        k = k + 1;
        float one = mod(held, 256.0);
        if (one < 0.5) {
            break;
        }
        held = floor(held / 256.0);
        vec4 d = drops.at[int(one) - 1];
        vec4 w = drops.way[int(one) - 1];
        vec2 rel = p - d.xy;
        float along = (rel.x * w.x + rel.y * w.y) / d.w;
        float beside = (rel.y * w.x - rel.x * w.y) / (d.z * (1.0 + 0.35 * along * (1.0 - d.z / d.w)));
        float r2 = along * along + beside * beside;
        if (r2 < 1.0 && (1.0 - r2) * d.z > top) {
            top = (1.0 - r2) * d.z;
            out_ = vec2(along * w.x - beside * w.y, along * w.y + beside * w.x);
            radius = d.z;
            steep = w.z;
        }
    }
    vec4 mark = texture(marks, uv);
    if (radius <= 0.0 && mark.x > 0.0) {
        Bead big = ae3d_shaders_pane_bead_at(marks, p, pane.z, pane.x, 3.0);
        out_ = big.out_;
        radius = big.radius;
        if (radius <= 0.0) {
            Bead small = ae3d_shaders_pane_bead_at(marks, p, pane.w, pane.x, 11.0);
            out_ = small.out_;
            radius = small.radius;
        }
    }
    vec3 light = vec3(0.0, 0.0, 0.0);
    float kept = 1.0;
    if (radius > 0.0) {
        float r = length(out_);
        float lean = r * steep;
        float turn = ae3d_shaders_pane_drop_bend(lean) / max(r, 0.0001);
        vec2 seen = clamp(uv - vec2(out_.x * turn / (2.0 * look.x), out_.y * turn / (2.0 * look.y)), vec2(0.004), vec2(0.996));
        float shrunk = 0.45 / (look.y * radius);
        float down = clamp(log2(shrunk * 0.25) * 0.5, 0.0, 1.0);
        vec3 behind = mix(texture(near, seen).rgb, texture(far, seen).rgb, down);
        float facing = sqrt(max(1.0 - lean * lean, 0.0));
        float through = 0.98 * (1.0 - pow(1.0 - facing, 5.0));
        float cover = 1.0 - smoothstep(max(1.0 - (1.5 * pane.y + dust.w) / radius, 0.0), 1.0, r);
        light = behind * (through * cover);
        kept = 1.0 - cover;
    }
    if (mark.y > 0.0) {
        float grain = ae3d_shaders_composite_haze_noise(p * 70.0) * 0.6 + ae3d_shaders_composite_haze_noise(vec2(p.x * 0.8 - p.y * 0.6, p.x * 0.6 + p.y * 0.8) * 170.0) * 0.4;
        float smear = ae3d_shaders_composite_haze_noise(p * vec2(6.0, 9.0) + vec2(5.3));
        float thick = clamp(mark.y * 0.35 + 0.65 * clamp(2.0 * mark.y - 1.0 + grain * 0.6 + smear * 0.4, 0.0, 1.0), 0.0, 1.0);
        vec3 scattered = texture(far, uv).rgb * 0.3;
        if (sun_light.x + sun_light.y + sun_light.z > 0.0) {
            vec2 at = vec2(look.z, look.w);
            float open = 0.0;
            if (ae3d_shaders_depth_camera_sky(texture(depth, at).x)) {
                open = open + 0.4;
            }
            if (ae3d_shaders_depth_camera_sky(texture(depth, at + vec2(0.006, 0.0)).x)) {
                open = open + 0.15;
            }
            if (ae3d_shaders_depth_camera_sky(texture(depth, at - vec2(0.006, 0.0)).x)) {
                open = open + 0.15;
            }
            if (ae3d_shaders_depth_camera_sky(texture(depth, at + vec2(0.0, 0.01)).x)) {
                open = open + 0.15;
            }
            if (ae3d_shaders_depth_camera_sky(texture(depth, at - vec2(0.0, 0.01)).x)) {
                open = open + 0.15;
            }
            vec3 ray = normalize(vec3((uv.x * 2.0 - 1.0) * look.x, (1.0 - uv.y * 2.0) * look.y, 1.0));
            float phase = 0.0286479 / pow(max(1.64 - 1.6 * dot(ray, sun), 0.0001), 1.5);
            scattered = scattered + sun_light * (phase * open);
        }
        light = light * (1.0 - thick) + scattered * dust.xyz * thick;
        kept = kept * (1.0 - thick);
    }
    FragColor = vec4(light, kept);
}
