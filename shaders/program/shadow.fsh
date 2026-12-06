/*
    Vallet Shaders - shadow.fsh
    Depth only. Water does not cast shadows (it would black out every lake bed).
*/

#define VALLET_FRAGMENT
#include "/lib/settings.glsl"

uniform sampler2D gtexture;

in vec2 texcoord;
in vec4 glcolor;
flat in float isWater;

/* DRAWBUFFERS:0 */
void main() {
    if (isWater > 0.5) discard;
    float a = texture(gtexture, texcoord).a * glcolor.a;
    if (a < 0.1) discard;
    gl_FragData[0] = vec4(1.0);
}
