#define VALLET_VERTEX
#include "/lib/settings.glsl"

#ifndef MC_RENDER_STAGE_SUN
    #define MC_RENDER_STAGE_SUN 4
#endif
#ifndef MC_RENDER_STAGE_MOON
    #define MC_RENDER_STAGE_MOON 5
#endif

uniform int  renderStage;
uniform vec3 sunPosition;

out vec2 texcoord;
out vec4 glcolor;

void main() {
    vec4 vp = gl_ModelViewMatrix * gl_Vertex;
#if !defined DIM_END
    if (renderStage == MC_RENDER_STAGE_SUN || renderStage == MC_RENDER_STAGE_MOON) {
        vec3 dir    = normalize(sunPosition) * (renderStage == MC_RENDER_STAGE_SUN ? 1.0 : -1.0);
        vec3 center = dir * dot(vp.xyz, dir);
        vp.xyz = center + (vp.xyz - center) * SUN_SIZE;
    }
#endif
    gl_Position = gl_ProjectionMatrix * vp;
    texcoord    = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    glcolor     = gl_Color;
}

