/*
    Vallet Shaders - skytex.fsh
*/

#define VALLET_FRAGMENT
#include "/lib/settings.glsl"
#include "/lib/common.glsl"

#ifndef MC_RENDER_STAGE_SUN
    #define MC_RENDER_STAGE_SUN 4
#endif
#ifndef MC_RENDER_STAGE_MOON
    #define MC_RENDER_STAGE_MOON 5
#endif

uniform sampler2D gtexture;
uniform int   renderStage;
uniform float rainStrength;
uniform int   isEyeInWater;

in vec2 texcoord;
in vec4 glcolor;

/* DRAWBUFFERS:0 */
void main() {
    vec4 c = texture(gtexture, texcoord) * glcolor;
    vec3 lin = c.rgb * c.rgb;

#if defined DIM_END
    vec3 col = valletTonemap(lin * vec3(0.95, 0.75, 1.25) * (2.2 * END_BRIGHTNESS));
#else
    vec3 col;
    if (renderStage == MC_RENDER_STAGE_SUN) {
        // Squared: the disc stays white-hot, the blocky vanilla halo fades out
        // (our sky already draws a physical aureole around the sun).
        col = valletTonemap(lin * lin * (9.0 * SUN_BRIGHTNESS)) * (1.0 - rainStrength * 0.9);
    } else if (renderStage == MC_RENDER_STAGE_MOON) {
        col = valletTonemap(lin * (3.0 * SUN_BRIGHTNESS)) * (1.0 - rainStrength * 0.9);
    } else {
        col = c.rgb;   // custom resource pack skies stay untouched
    }
    if (isEyeInWater == 1) col *= 0.15;
#endif

    gl_FragData[0] = vec4(col, c.a);
}
