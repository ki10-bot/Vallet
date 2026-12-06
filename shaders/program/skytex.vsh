/*
    Vallet Shaders - skytex.vsh (gbuffers_skytextured: sun, moon, end sky, custom skies)
*/

#define VALLET_VERTEX
#include "/lib/settings.glsl"

out vec2 texcoord;
out vec4 glcolor;

void main() {
    gl_Position = ftransform();
    texcoord    = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    glcolor     = gl_Color;
}
