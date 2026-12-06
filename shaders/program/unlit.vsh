/*
    Vallet Shaders - unlit.vsh
    Used by: basic (lines), textured, spider eyes, beacon beam,
    armor glint, block breaking overlay, lightning.
*/

#define VALLET_VERTEX
#include "/lib/settings.glsl"

#ifdef PROGRAM_TEXTURED
    #include "/lib/common.glsl"
    #include "/lib/fog.glsl"
    uniform mat4 gbufferModelViewInverse;
    uniform vec3 cameraPosition;
    out vec4 fogData;
#endif

out vec2 texcoord;
out vec4 glcolor;

void main() {
    gl_Position = ftransform();
    texcoord    = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    glcolor     = gl_Color;

#ifdef PROGRAM_TEXTURED
    vec3 viewPos   = (gl_ModelViewMatrix * gl_Vertex).xyz;
    vec3 playerPos = mat3(gbufferModelViewInverse) * viewPos + gbufferModelViewInverse[3].xyz;
    fogData = valletFog(viewPos, playerPos.y + cameraPosition.y);
#endif
}
