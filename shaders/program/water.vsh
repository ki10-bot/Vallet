/*
    Vallet Shaders - water.vsh
    Used by: gbuffers_water (water, stained glass, ice, portals ...)
*/

#define VALLET_VERTEX
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/fog.glsl"
#include "/lib/light.glsl"
#include "/lib/shadow.glsl"

in vec4 mc_Entity;

out vec2  texcoord;
out vec4  tint;
out vec3  lightAmb;
out vec3  lightDirect;
out vec4  fogData;
out vec3  viewPos;
out vec2  worldXZ;
out vec3  normalV;
flat out float mat;
out float skyLight;
out float specMask;

#ifdef SHADOWS_ACTIVE
    out vec3  shadowPos;
    out float shadowFade;
#endif

void main() {
    texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    vec2 lm  = valletLightmap();
    tint     = vec4(gl_Color.rgb, 1.0);   // separateAo puts AO into alpha - ignore it for translucents
    mat      = max(mc_Entity.x - 10000.0, 0.0);
    skyLight = lm.y;

    viewPos        = (gl_ModelViewMatrix * gl_Vertex).xyz;
    vec3 playerPos = mat3(gbufferModelViewInverse) * viewPos + gbufferModelViewInverse[3].xyz;
    worldXZ        = playerPos.xz + cameraPosition.xz;
    gl_Position    = ftransform();

    vec3  N  = gl_NormalMatrix * gl_Normal;
    float nl = dot(N, N);
    N = nl > 1e-4 ? N * inversesqrt(nl) : gbufferModelView[1].xyz;
    normalV = N;

    vec3 amb, direct;
    valletLighting(N, viewPos, lm, 1.0, 0.0, amb, direct);

#if defined DIM_OVERWORLD
    #ifdef SHADOWS_ACTIVE
        specMask = clamp(lm.y * 4.0 - 0.6, 0.0, 1.0);
    #else
        specMask = fakeShadow(lm.y);
    #endif
    specMask *= lightIntensity() * (1.0 - rainStrength);
#else
    specMask = 0.0;
#endif

#ifdef SHADOWS_ACTIVE
    vec3  worldN = mat3(gbufferModelViewInverse) * N;
    float NdotL  = dot(N, shadowLightPosition * 0.01);
    shadowPos    = valletShadowPos(playerPos, worldN, NdotL, shadowFade);
    float far1   = mix(1.0, fakeShadow(lm.y), shadowFade);
    direct      *= far1;
#endif

    lightAmb    = amb;
    lightDirect = direct;
    fogData     = valletFog(viewPos, playerPos.y + cameraPosition.y);
}
