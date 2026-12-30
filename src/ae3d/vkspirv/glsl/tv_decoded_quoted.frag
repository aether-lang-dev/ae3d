#version 450
// tv_decoded: written by ae3d.gpu from its quote.

struct Taps {
    vec4 w[12];
};
layout(std140, set = 0, binding = 0) uniform Params {
    vec4 size;
    vec4 tear;
    vec4 set;
    vec4 carrier;
    Taps taps;
    vec4 back;
};
layout(set = 0, binding = 1) uniform sampler2D signal_in;

float ae3d_shaders_composite_haze_hash(vec2 p) {
    vec3 a = fract(vec3(p.x, p.y, p.x) * 0.1031);
    vec3 b = a + vec3(dot(a, a.yzx + vec3(33.33)));
    return fract((b.x + b.y) * b.z);
}

vec2 ae3d_shaders_television_tv_at(float x, float line, vec4 size) {
    return vec2((x + 0.5) * size.z, (line + 0.5) * size.w);
}

layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 FragColor;

void main() {
    float x = floor(uv.x * size.x);
    float line = floor(uv.y * size.y);
    if (tear.x > 0.0) {
        float shift = 0.0;
        int b = 0;
        while (b < 2) {
            float band = floor(line / 24.0) - float(b);
            float torn = 1.0 - step(tear.x, ae3d_shaders_composite_haze_hash(vec2(band + 5.0, set.w * 3.0 + 1.0)));
            float far = ae3d_shaders_composite_haze_hash(vec2(band + 47.0, set.w * 7.0 + 2.0)) * 2.0 - 1.0;
            shift = shift + torn * far * tear.y * exp(0.0 - (line - band * 24.0) / tear.z);
            b = b + 1;
        }
        x = x + floor(shift + 0.5);
    }
    if (x < 0.0 || x >= size.x) {
        FragColor = vec4(vec3(0.0, 0.0, 0.0), 1.0);
        return;
    }
    float y = 0.0;
    float a = 0.0;
    float b2 = 0.0;
    if (set.x > 0.5) {
        int r = 0;
        while (r < 2) {
            float here = max(line - float(r), 0.0);
            float turns = fract(carrier.x + here * carrier.y + x * 0.25) * 6.283185307;
            float odd = here - 2.0 * floor(here * 0.5);
            float sign_b = carrier.z * (1.0 - 2.0 * odd * carrier.w);
            float mid = texture(signal_in, ae3d_shaders_television_tv_at(x, here, size)).x;
            float bright = mid * taps.w[0].x;
            float p = mid * taps.w[0].y;
            float q = 0.0;
            float even = taps.w[0].y;
            float ck = 0.0;
            float sk = 1.0;
            int k = 1;
            while (k < 12) {
                float f = float(k);
                float after = texture(signal_in, ae3d_shaders_television_tv_at(x + f, here, size)).x;
                float before = texture(signal_in, ae3d_shaders_television_tv_at(x - f, here, size)).x;
                bright = bright + (after + before) * taps.w[k].x;
                p = p + (after + before) * ck * taps.w[k].y;
                even = even + 2.0 * ck * taps.w[k].y;
                q = q + (after - before) * sk * taps.w[k].y;
                float turned = 0.0 - sk;
                sk = ck;
                ck = turned;
                k = k + 1;
            }
            p = p - bright * even;
            float part = set.y > 0.5 ? 0.5 : 1.0;
            a = a + (sin(turns) * p + cos(turns) * q) * 2.0 * part;
            b2 = b2 + (cos(turns) * p - sin(turns) * q) * 2.0 * sign_b * part;
            if (r == 0) {
                y = bright;
            }
            r = r + 1;
            if (set.y < 0.5) {
                break;
            }
        }
    } else {
        vec3 c = texture(signal_in, ae3d_shaders_television_tv_at(x, line, size)).xyz;
        y = c.x;
        a = c.y;
        b2 = c.z;
    }
    a = a * set.z;
    b2 = b2 * set.z;
    float blue = back.x * a + back.y * b2;
    float red = back.z * a + back.w * b2;
    float green = 0.0 - (0.299 * red + 0.114 * blue) / 0.587;
    vec3 c = vec3(clamp(y + red, 0.0, 1.0), clamp(y + green, 0.0, 1.0), clamp(y + blue, 0.0, 1.0));
    FragColor = vec4(c, 1.0);
}
