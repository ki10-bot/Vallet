/*
    Vallet Shaders - clouds.fsh  (zero texture reads)
*/

#define VALLET_FRAGMENT
#include "/lib/settings.glsl"

in vec4 cloudColor;

/* DRAWBUFFERS:0 */
void main() {
    gl_FragData[0] = vec4(cloudColor.rgb, clamp(cloudColor.a, 0.0, 1.0));
}
