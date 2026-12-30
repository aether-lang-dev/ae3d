#version 450
// tv_coded: written by ae3d.gpu from its quote.

struct Taps {
    vec4 w[12];
};
layout(std140, set = 0, binding = 0) uniform Params {
    vec4 size;
    vec4 signal;
    Taps taps;
    vec4 noise;
    vec4 carrier;
};
layout(set = 0, binding = 1) uniform sampler2D field_in;

vec2 ae3d_shaders_television_tv_at(float x, float line, vec4 size) {
    return vec2((x + 0.5) * size.z, (line + 0.5) * size.w);
}

float ae3d_shaders_composite_haze_hash(vec2 p) {
    vec3 a = fract(vec3(p.x, p.y, p.x) * 0.1031);
    vec3 b = a + vec3(dot(a, a.yzx + vec3(33.33)));
    return fract((b.x + b.y) * b.z);
}

float ae3d_shaders_television_tv_noise(vec2 p) {
    return (ae3d_shaders_composite_haze_hash(p) + ae3d_shaders_composite_haze_hash(p + vec2(71.7, 13.1)) - 1.0) * 2.449;
}

layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 FragColor;

void main() {
    float x = floor(uv.x * size.x);
    float line = floor(uv.y * size.y);
    vec3 middle = texture(field_in, ae3d_shaders_television_tv_at(x, line, size)).xyz;
    float near = (texture(field_in, ae3d_shaders_television_tv_at(x, line - 1.0, size)).x + texture(field_in, ae3d_shaders_television_tv_at(x, line + 1.0, size)).x) * 0.5;
    float lift = (middle.x - near) * signal.y;
    vec3 sum = middle * taps.w[0].xyz;
    int k = 1;
    while (k < 12) {
        float f = float(k);
        vec3 both = texture(field_in, ae3d_shaders_television_tv_at(x + f, line, size)).xyz + texture(field_in, ae3d_shaders_television_tv_at(x - f, line, size)).xyz;
        sum = sum + both * taps.w[k].xyz;
        k = k + 1;
    }
    float y = clamp(sum.x + lift, 0.0, signal.z);
    vec2 at = vec2(x + signal.w * 17.0, line + signal.w * 31.0);
    float slope = 0.11 * pow((clamp(y, 0.081, 1.0) + 0.099) / 1.099, 0.0 - 1.2222);
    float grain = ae3d_shaders_television_tv_noise(at) * (noise.x * slope + noise.y);
    float cell = floor(x / 6.0);
    float spark = ae3d_shaders_composite_haze_hash(vec2(cell + signal.w * 7.0, line + signal.w * 3.0));
    float hit = 1.0 - step(noise.z, spark);
    float way = step(0.5, ae3d_shaders_composite_haze_hash(vec2(cell + 91.0, line + signal.w * 5.0)));
    vec3 out_ = vec3(y + grain, sum.y, sum.z);
    if (signal.x > 0.5) {
        float turns = fract(carrier.x + line * carrier.y + x * 0.25) * 6.283185307;
        float odd = line - 2.0 * floor(line * 0.5);
        float sign_b = carrier.z * (1.0 - 2.0 * odd * carrier.w);
        out_ = vec3(out_.x + sum.y * sin(turns) + sum.z * sign_b * cos(turns), 0.0, 0.0);
    } else {
        out_ = vec3(out_.x, out_.y + ae3d_shaders_television_tv_noise(at + vec2(311.0, 7.0)) * noise.y, out_.z + ae3d_shaders_television_tv_noise(at + vec2(7.0, 511.0)) * noise.y);
    }
    out_ = vec3(mix(out_.x, way * 1.1 - 0.05, hit), out_.y * (1.0 - hit), out_.z * (1.0 - hit));
    if (noise.w > 0.5) {
        out_ = vec3(0.4 + 0.3 * ae3d_shaders_television_tv_noise(at), 0.0, 0.0);
    }
    FragColor = vec4(out_, 1.0);
}
