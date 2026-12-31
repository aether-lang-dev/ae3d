#version 450
// color_resolve: written by ae3d.gpu from its quote.

layout(std140, set = 0, binding = 0) uniform Params {
    int samples;
    float exposure;
    int film;
};
layout(set = 0, binding = 1) uniform sampler2DMS colour;

float ae3d_shaders_film_film_holds(float alpha) {
    if (alpha < 1.5) {
        return clamp(alpha, 0.0, 1.0);
    }
    return min(floor(log2(alpha)), 15.0) / 15.0;
}

float ae3d_shaders_film_film_share(float alpha) {
    if (alpha < 1.5) {
        return 0.0;
    }
    return clamp((alpha * exp2(0.0 - floor(log2(alpha))) - 1.002) / 0.996, 0.0, 1.0);
}

float ae3d_shaders_film_film_pack(float holds, float share) {
    float level = floor(clamp(holds, 0.0, 1.0) * 15.0 + 0.5);
    if (level < 1.0) {
        return 0.0;
    }
    return exp2(level) * (1.002 + 0.996 * clamp(share, 0.0, 1.0));
}

layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 FragColor;

void main() {
    vec4 sum = vec4(vec3(0.0, 0.0, 0.0), 0.0);
    float weights = 0.0;
    float holds = 0.0;
    float mirrored = 0.0;
    int s = 0;
    while (s < samples) {
        vec4 raw = texelFetch(colour, ivec2(gl_FragCoord.xy), s);
        vec4 c = vec4(max(raw.rgb, vec3(0.0)), raw.w);
        float light = dot(c.rgb, vec3(0.2126, 0.7152, 0.0722));
        float w = 1.0 / (1.0 + light * exposure);
        sum = sum + c * w;
        weights = weights + w;
        if (film != 0) {
            holds = holds + ae3d_shaders_film_film_holds(c.w) * w;
            mirrored = mirrored + ae3d_shaders_film_film_share(c.w) * light * w;
        }
        s = s + 1;
    }
    vec4 mean = sum / max(weights, 0.000001);
    if (film == 0) {
        FragColor = mean;
        return;
    }
    float light_of = dot(sum.rgb, vec3(0.2126, 0.7152, 0.0722));
    FragColor = vec4(mean.rgb, ae3d_shaders_film_film_pack(holds / max(weights, 0.000001), mirrored / max(light_of, 0.000001)));
}
