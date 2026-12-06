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
        v.y = -40.0;
    }
#endif
    viewPos     = (gl_ModelViewMatrix * v).xyz;
    gl_Position = gl_ModelViewProjectionMatrix * v;
    glcolor     = gl_Color;
}

