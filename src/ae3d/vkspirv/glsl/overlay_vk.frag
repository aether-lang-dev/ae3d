#version 450

#ifdef VULKAN
#define VARYING(n) layout(location = n)
layout(push_constant) uniform OverlayFrame {
    vec4 overlayScreen;
    vec4 overlayStyle;
};
layout(set = 0, binding = 0) uniform sampler2D glyphAtlas;
layout(set = 0, binding = 1) uniform sampler2D imagePage;
#else
#define VARYING(n)
uniform vec4 overlayScreen;
uniform vec4 overlayStyle;
uniform sampler2D glyphAtlas;
uniform sampler2D imagePage;
#endif

VARYING(0) in vec2 atlasCoord;
VARYING(1) in vec4 colour;
VARYING(2) in float edge;
VARYING(3) in vec2 pixel;
VARYING(4) flat in vec4 shapeA;
VARYING(5) flat in vec4 shapeB;
VARYING(6) flat in vec4 colour2;
VARYING(7) flat in vec4 clip;
VARYING(8) flat in float feather;

layout(location = 0) out vec4 FragColor;

const float TURN = 6.28318530718;

// A point on the ring of radius r at `t` turns, clockwise from twelve
// o'clock on a screen whose y is down.
vec2 on_ring(float r, float t) {
    return r * vec2(sin(TURN * t), -cos(TURN * t));
}

// The signed distance from p to the shape, in its own frame's units:
// negative inside.
float shape_distance(vec2 p) {
    float kind = mod(shapeA.x, 4.0);
    if (kind < 0.5) {
        // A box of half-size shapeA.yz, each corner its own radius (top-left,
        // top-right, bottom-right, bottom-left; y down).
        vec2 half_size = shapeA.yz;
        float r = p.x < 0.0 ? (p.y < 0.0 ? shapeB.x : shapeB.w) : (p.y < 0.0 ? shapeB.y : shapeB.z);
        vec2 q = abs(p) - half_size + r;
        return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
    }
    // An arc of the ring of radius shapeA.y, shapeA.z either side of it,
    // from shapeB.x turns through shapeB.y; round ends when shapeB.z is 1.
    float radius = shapeA.y;
    float half_width = shapeA.z;
    float band = abs(length(p) - radius) - half_width;
    float sweep = shapeB.y;
    if (sweep >= 1.0) return band;
    // The wedge the sweep spans: the distance to its nearer side, measured
    // in a frame whose y runs along the middle of the sweep (Quilez's pie).
    float middle = TURN * (shapeB.x + 0.5 * sweep);
    vec2 along = vec2(sin(middle), -cos(middle));
    vec2 across = vec2(cos(middle), sin(middle));
    vec2 q = vec2(abs(dot(p, across)), dot(p, along));
    float aperture = 0.5 * sweep * TURN;
    vec2 c = vec2(sin(aperture), cos(aperture));
    float wedge = length(q - c * max(dot(q, c), 0.0)) * sign(c.y * q.x - c.x * q.y);
    float d = max(band, wedge);
    if (shapeB.z > 0.5) {
        float ends = min(length(p - on_ring(radius, shapeB.x)), length(p - on_ring(radius, shapeB.x + sweep)));
        d = min(d, ends - half_width);
    }
    return d;
}

void main() {
    // The field's value, and how much it changes across one screen pixel:
    // the edge is blended over that pixel whatever size the glyph is drawn
    // at, which is what keeps text sharp at 12 px and at 120 from the one
    // atlas. Read for a rectangle too, outside any branch, so the
    // derivative is taken where every pixel of the quad takes it.
    float d = texture(glyphAtlas, atlasCoord).r;
    float w = max(fwidth(d) * 0.5, 1.0 / 255.0);
    float ink = edge < 0.0 ? 1.0 : smoothstep(edge - w, edge + w, d);
    vec3 rgb = colour.rgb;
    // An image (#459), at -2: the page's texel, tinted -- display values,
    // as the colours are.
    vec4 picture = texture(imagePage, atlasCoord);
    float picture_w = max(fwidth(picture.a) * 0.5, 1.0 / 255.0);
    // How far the shape's own frame moves across one screen pixel: what
    // its edge is blended over, at whatever scale or turn it is drawn.
    float unit = 0.5 * (length(vec2(dFdx(atlasCoord.x), dFdy(atlasCoord.x))) +
                        length(vec2(dFdx(atlasCoord.y), dFdy(atlasCoord.y))));
    float alpha = colour.a * ink;
    if (edge < -1.5 && edge > -2.5) {
        rgb = picture.rgb * colour.rgb;
        ink = picture.a;
        alpha = colour.a * ink;
    } else if (edge < -3.5) {
        // An icon: the image page's alpha is its field, 0.5 the outline.
        alpha = colour.a * smoothstep(0.5 - picture_w, 0.5 + picture_w, picture.a);
    } else if (edge < -2.5) {
        // A shape: its distance, its edge blended across one screen pixel
        // (or across `feather` of its units, for a soft one), a stroke
        // inside its edge over the fill.
        float dist = shape_distance(atlasCoord);
        float soft = max(max(unit, feather), 1e-6);
        float outer = clamp(0.5 - dist / soft, 0.0, 1.0);
        vec4 fill = clamp(colour, 0.0, 1.0);
        if (shapeA.x > 3.5) {
            // A radial gradient, its colour at the middle to colour2 at
            // the box's edge.
            float t = clamp(length(atlasCoord / max(shapeA.yz, vec2(1e-4))), 0.0, 1.0);
            fill = mix(fill, colour2, t);
        }
        if (shapeA.w > 0.0) {
            float inner = clamp(0.5 - (dist + shapeA.w) / soft, 0.0, 1.0);
            float stroke_a = colour2.a * (outer - inner);
            float fill_a = fill.a * inner;
            alpha = stroke_a + fill_a;
            rgb = alpha > 0.0 ? (colour2.rgb * stroke_a + fill.rgb * fill_a) / alpha : fill.rgb;
        } else {
            rgb = fill.rgb;
            alpha = fill.a * outer;
        }
    }
    // A turned quad in a clipped panel is cut here, at its pixels' centres.
    if (pixel.x < clip.x || pixel.y < clip.y || pixel.x >= clip.z || pixel.y >= clip.w) discard;
    // A target that encodes what it is given (an _SRGB swapchain) gets the
    // colour decoded first, so it shows as the display value asked for.
    if (overlayStyle.x > 0.5) rgb = pow(rgb, vec3(2.2));
    FragColor = vec4(rgb, alpha);
}
