/*
    Vallet Shaders - sky.vsh (gbuffers_skybasic)
    The vanilla sky disc ends ~2 degrees above the horizon and leaves a gap
    that is normally hidden by vanilla fog. We fold the rim of the disc down
    into a cone so the analytic sky covers the whole horizon - no extra
    full-screen sky pass needed (MakeUp uses a whole "prepare" pass for this).
*/

#define VALLET_VERTEX
#include "/lib/settings.glsl"

#ifndef MC_RENDER_STAGE_SKY
    #define MC_RENDER_STAGE_SKY 1
#endif

uniform int renderStage;

out vec3 viewPos;
out vec4 glcolor;

void main() {
    vec4 v = gl_Vertex;
#ifdef DIM_OVERWORLD
    if (renderStage == MC_RENDER_STAGE_SKY && abs(v.y - 16.0) < 0.5 && dot(v.xz, v.xz) > 4.0) {
        v.y = -40.0;   // rim: 512 blocks out, 40 below -> covers down to -4.5 degrees
    }
#endif
    viewPos     = (gl_ModelViewMatrix * v).xyz;
    gl_Position = gl_ModelViewProjectionMatrix * v;
    glcolor     = gl_Color;
}
