/*
    Vallet Shaders - sky.fsh (gbuffers_skybasic)
    Analytic Rayleigh/Mie style sky, ~20 ALU per pixel, dithered to kill
    8-bit banding. Stars from vanilla, vanilla sunset fan replaced.
*/

#define VALLET_FRAGMENT
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/fog.glsl"

#ifndef MC_RENDER_STAGE_SUNSET
    #define MC_RENDER_STAGE_SUNSET 2
#endif
#ifndef MC_RENDER_STAGE_STARS
    #define MC_RENDER_STAGE_STARS 6
#endif

uniform int   renderStage;
uniform float rainStrength;

in vec3 viewPos;
in vec4 glcolor;

/* DRAWBUFFERS:0 */
void main() {
#ifdef DIM_OVERWORLD
    if (renderStage == MC_RENDER_STAGE_SUNSET) discard;   // our sky has its own sunset

    if (renderStage == MC_RENDER_STAGE_STARS) {
        float a = glcolor.a * STAR_BRIGHTNESS * (1.0 - rainStrength);
        gl_FragData[0] = vec4(glcolor.rgb * 1.3, a);
        return;
    }

    vec3 dir = normalize(viewPos);
    vec3 col = valletTonemap(valletSky(dir, false));

    vec4 m = mediumFog(far);
    if (m.a >= 0.0) col = mix(col, m.rgb, m.a);

    col += (ign(gl_FragCoord.xy) - 0.5) * (1.0 / 255.0);
    gl_FragData[0] = vec4(col, 1.0);
#else
    gl_FragData[0] = vec4(fogColor, 1.0);
#endif
}
