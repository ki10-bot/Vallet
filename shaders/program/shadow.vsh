/*
    Vallet Shaders - shadow.vsh
    Only compiled into the overworld. Disabled entirely (program.shadow.enabled)
    when SHADOWS is off, so the default profile has no shadow pass at all.
*/

#define VALLET_VERTEX
#include "/lib/settings.glsl"
#include "/lib/shadow.glsl"
#include "/lib/wind.glsl"

uniform mat4  shadowModelViewInverse;   // pos is in shadow view space here
uniform vec3  cameraPosition;
uniform float rainStrength;
uniform int   renderStage;

in vec4 mc_Entity;
in vec2 mc_midTexCoord;

out vec2 texcoord;
out vec4 glcolor;
flat out float isWater;

void main() {
    texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    glcolor  = gl_Color;
    float mat = max(mc_Entity.x - 10000.0, 0.0);
    isWater   = float(abs(mat - 10.0) < 0.5);

    vec4 pos = gl_ModelViewMatrix * gl_Vertex;

#if WAVING > 0
    if (mat > 0.5 && mat < 5.5) {
        vec3 playerPos = mat3(shadowModelViewInverse) * pos.xyz + shadowModelViewInverse[3].xyz;
        float sky   = clamp((gl_TextureMatrix[1] * gl_MultiTexCoord1).y * (16.0 / 15.0) - (1.0 / 30.0), 0.0, 1.0);
        float isTop = float(gl_MultiTexCoord0.t < mc_midTexCoord.t);
        playerPos  += windOffset(playerPos + cameraPosition, mat, isTop, sky, rainStrength);
        pos         = gl_ModelViewMatrix * vec4(playerPos, 1.0);
    }
#endif

    gl_Position     = gl_ProjectionMatrix * pos;
    gl_Position.xyz = distortShadow(gl_Position.xyz);
}
