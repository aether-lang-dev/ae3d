#version 450
// lens: written by ae3d.gpu from its quote.

layout(std140, set = 0, binding = 0) uniform Params {
    vec2 pane;
    vec4 look;
    vec4 dust;
    vec3 sun_light;
    vec3 sun;
};
layout(set = 0, binding = 1) uniform sampler2D drops;
layout(set = 0, binding = 2) uniform sampler2D marks;
layout(set = 0, binding = 3) uniform sampler2D far;
layout(set = 0, binding = 4) uniform sampler2D near;
layout(set = 0, binding = 5) uniform sampler2D depth;

struct DropHere {
    vec2 off;
    float radius;
    float steep;
    float share;
};

vec4 ae3d_shaders_pane_drop_word(sampler2D drops, float at) {
    return texelFetch(drops, ivec2(vec2(mod(at, 256.0) + 0.5, floor(at / 256.0) + 0.5)), 0);
}

float ae3d_shaders_pane_word(float low, float high) {
    return floor(low * 255.0 + 0.5) + 256.0 * floor(high * 255.0 + 0.5);
}

DropHere ae3d_shaders_pane_drop_over(sampler2D drops, vec2 uv, float across) {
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
            two = ae3d_shaders_pane_drop_word(drops, cell + k * 0.5);
            one = ae3d_shaders_pane_word(two.x, two.y);
        } else {
            one = ae3d_shaders_pane_word(two.z, two.w);
        }
        if (one < 0.5) {
            break;
        }
        k = k + 1.0;
        float from = (one - 1.0) * 3.0;
        vec4 place = ae3d_shaders_pane_drop_word(drops, from);
        vec4 size = ae3d_shaders_pane_drop_word(drops, from + 1.0);
        float broad = ae3d_shaders_pane_word(size.x, size.y) * (0.5 / 65535.0);
        float reach = ae3d_shaders_pane_word(size.z, size.w) * (0.5 / 65535.0);
        vec2 rel = p - vec2((ae3d_shaders_pane_word(place.x, place.y) * (1.25 / 65535.0) - 0.125) * across, ae3d_shaders_pane_word(place.z, place.w) * (1.25 / 65535.0) - 0.125);
        if (broad <= 0.0 || dot(rel, rel) > reach * reach * 2.09) {
            continue;
        }
        vec4 way = ae3d_shaders_pane_drop_word(drops, from + 2.0);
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

float ae3d_shaders_pane_drop_bend(float lean) {
    return lean * (0.36 + 0.2 * lean * lean);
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

vec4 ae3d_shaders_pane_smooth_read(sampler2D tex, vec2 uv) {
    vec2 size = vec2(textureSize(tex, 0));
    vec2 at = uv * size - vec2(0.5);
    vec2 f = fract(at);
    vec2 base = floor(at);
    vec2 g = vec2(1.0) - f;
    vec2 w0 = g * g * g / 6.0;
    vec2 w3 = f * f * f / 6.0;
    vec2 w1 = vec2(0.6666667) - f * f * (vec2(1.0) - f * 0.5);
    vec2 w2 = vec2(1.0) - w0 - w1 - w3;
    vec2 low = w0 + w1;
    vec2 high = w2 + w3;
    vec2 near = (base - vec2(0.5) + w1 / low) / size;
    vec2 past = (base + vec2(1.5) + w3 / high) / size;
    return (texture(tex, near) * low.x + texture(tex, vec2(past.x, near.y)) * high.x) * low.y + (texture(tex, vec2(near.x, past.y)) * low.x + texture(tex, past) * high.x) * high.y;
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
    DropHere here = ae3d_shaders_pane_drop_over(drops, uv, pane.x);
    vec2 out_ = here.off;
    float radius = here.radius;
    float steep = here.steep;
    float share = here.share;
    vec4 mark = texture(marks, uv);
    vec3 light = vec3(0.0, 0.0, 0.0);
    float kept = 1.0;
    if (mark.x > 0.0) {
        float veil = mark.x * 0.3;
        light = texture(far, uv).rgb * veil;
        kept = 1.0 - veil;
    }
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
        float cover = share * (1.0 - smoothstep(max(1.0 - (1.5 * pane.y + dust.w) / radius, 0.0), 1.0, r));
        light = light * (1.0 - cover) + behind * (through * cover);
        kept = kept * (1.0 - cover);
    }
    if (mark.y > 0.0) {
        float own = floor(mark.z * 255.0 + 0.5);
        vec2 coarse = ae3d_shaders_pane_grit(vec2(p.x * 0.8776 - p.y * 0.4794, p.x * 0.4794 + p.y * 0.8776) * 70.0 + vec2(3.7 + own * 5.31, 11.1 + own * 3.17));
        vec2 fine = ae3d_shaders_pane_grit(vec2(-0.3233 * p.x - 0.9463 * p.y, 0.9463 * p.x - 0.3233 * p.y) * 190.0 + vec2(27.3 + own * 2.73, 8.9 + own * 7.19));
        vec2 patch_ = ae3d_shaders_pane_grit(vec2(p.x * 0.4536 - p.y * 0.8912, p.x * 0.8912 + p.y * 0.4536) * 7.0 + vec2(5.3 + own * 4.57, 2.1 + own * 6.83));
        float seen_coarse = exp(-(dust.w * dust.w * 4900.0));
        float seen_fine = exp(-(dust.w * dust.w * 36100.0));
        float seen_patch = exp(-(dust.w * dust.w * 49.0));
        vec2 ragged = (coarse - vec2(0.5)) * (0.016 * seen_coarse) + (fine - vec2(0.5)) * (0.004 * seen_fine);
        float held_dirt = ae3d_shaders_pane_smooth_read(marks, uv + vec2(ragged.x / pane.x, ragged.y)).y;
        float grains = 2.0 * held_dirt - 0.5 + (coarse.x - 0.5) * (0.35 * seen_coarse) + (fine.x - 0.5) * (0.25 * seen_fine) + (patch_.x - 0.5) * (0.4 * seen_patch);
        float lost = 0.175 * (1.0 - seen_coarse) + 0.125 * (1.0 - seen_fine) + 0.2 * (1.0 - seen_patch);
        float thick = clamp(held_dirt * 0.35 + 0.65 * (ae3d_shaders_pane_ramp(grains, lost) - ae3d_shaders_pane_ramp(grains - 1.0, lost)), 0.0, 1.0);
        vec3 scattered = ae3d_shaders_pane_smooth_read(far, uv).rgb * 0.3;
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
