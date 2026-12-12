#version 450

#ifdef VULKAN
#define VARYING(n) layout(location = n)
layout(push_constant) uniform OverlayFrame {
    vec4 overlayScreen;
    vec4 overlayStyle;
};
#else
#define VARYING(n)
uniform vec4 overlayScreen;
uniform vec4 overlayStyle;
#endif

layout(location = 0) in vec2 inPixel;
layout(location = 1) in vec2 inAtlas;
layout(location = 2) in vec4 inColour;
layout(location = 3) in float inEdge;
layout(location = 4) in vec4 inShapeA;
layout(location = 5) in vec4 inShapeB;
layout(location = 6) in vec4 inColour2;
layout(location = 7) in vec4 inClip;
layout(location = 8) in float inFeather;

VARYING(0) out vec2 atlasCoord;
VARYING(1) out vec4 colour;
VARYING(2) out float edge;
VARYING(3) out vec2 pixel;
VARYING(4) flat out vec4 shapeA;
VARYING(5) flat out vec4 shapeB;
VARYING(6) flat out vec4 colour2;
VARYING(7) flat out vec4 clip;
VARYING(8) flat out float feather;

void main() {
    // Pixels, y down from the top-left, to clip space: overlayScreen is
    // (2/width, -2/height, -1, 1) on OpenGL, whose clip y is up, and
    // (2/width, 2/height, -1, -1) on Vulkan, whose clip y is down.
    gl_Position = vec4(inPixel * overlayScreen.xy + overlayScreen.zw, 0.0, 1.0);
    atlasCoord = inAtlas;
    colour = inColour;
    edge = inEdge;
    pixel = inPixel;
    shapeA = inShapeA;
    shapeB = inShapeB;
    colour2 = inColour2;
    clip = inClip;
    feather = inFeather;
}
