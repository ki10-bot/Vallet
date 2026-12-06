/*
    Vallet Shaders - lit.vsh
    Used by: terrain, block entities, entities, hand, particles, weather.
    All lighting, fog and shadow projection happen here, per vertex.
*/

#define VALLET_VERTEX
#define VALLET_LIT
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/fog.glsl"
#include "/lib/light.glsl"
#include "/lib/shadow.glsl"

#ifdef PROGRAM_TERRAIN
    #include "/lib/wind.glsl"
    in vec4 mc_Entity;
    in vec2 mc_midTexCoord;
#endif

out vec2  texcoord;
out vec4  tint;
out vec3  lightAmb;
out vec3  lightDirect;
out vec4  fogData;
flat out float emissive;

#ifdef SHADOWS_ACTIVE
    out vec3  shadowPos;
    out float shadowFade;
#endif

#ifdef USE_WET
    out vec3 wetAdd;
#endif
#ifdef PIXEL_LIGHT
    out vec3 lmAo;          // block level, sky level, AO -> curves per pixel
#endif
#ifdef USE_PUDDLES
    out vec3  viewPosP;
    out vec2  worldXZ;
    out float puddleBase;   // 0 = can never hold water (wall, roof, plant ...)
#endif

void main() {
    texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    vec2 lm  = valletLightmap();

    vec3 viewPos   = (gl_ModelViewMatrix * gl_Vertex).xyz;
    vec3 playerPos = mat3(gbufferModelViewInverse) * viewPos + gbufferModelViewInverse[3].xyz;

    float mat = 0.0;
    float ao  = 1.0;
#ifdef PROGRAM_TERRAIN
    mat  = max(mc_Entity.x - 10000.0, 0.0);
    ao   = gl_Color.a;                // separateAo: alpha carries vanilla AO

    /* Biome foliage tint correction (grass, leaves, vines, grass blocks).
       Vanilla tints are authored for unlit sRGB; once linearised they become
       twice as saturated ("Beta-Minecraft poison green"). Detect green-dominant
       tints and pull them towards a natural olive. Per vertex = free. */
    vec3  tc   = gl_Color.rgb;
    float tMax = max(tc.r, max(tc.g, tc.b));
    float tMin = min(tc.r, min(tc.g, tc.b));
    float isFoliageTint = clamp((tMax - tMin) * 5.0, 0.0, 1.0) * step(tc.r, tc.g + 0.02) * step(tc.b, tc.g);
    vec3  fol  = mix(vec3(dot(tc, LUMA)), tc, FOLIAGE_SATURATION) * FOLIAGE_BRIGHTNESS;
    tint = vec4(mix(tc, fol, isFoliageTint), 1.0);

    float isTop = float(gl_MultiTexCoord0.t < mc_midTexCoord.t);
#else
    tint = gl_Color;
#endif

#if defined PROGRAM_TERRAIN && WAVING > 0
    if (mat > 0.5 && mat < 5.5) {
        playerPos  += windOffset(playerPos + cameraPosition, mat, isTop, lm.y, rainStrength);
        viewPos     = mat3(gbufferModelView) * playerPos + gbufferModelView[3].xyz;
        gl_Position = gl_ProjectionMatrix * vec4(viewPos, 1.0);
    } else {
        gl_Position = ftransform();
    }
#else
    gl_Position = ftransform();
#endif

    // Normal (guard against undefined normals on some geometry)
    vec3  N  = gl_NormalMatrix * gl_Normal;
    float nl = dot(N, N);
    N = nl > 1e-4 ? N * inversesqrt(nl) : gbufferModelView[1].xyz;
#if defined PROGRAM_PARTICLES || defined PROGRAM_WEATHER
    N = gbufferModelView[1].xyz;
#endif

    vec3 amb, direct;
    valletLighting(N, viewPos, lm, ao, mat, amb, direct);

#ifdef PROGRAM_TERRAIN
    // Grass shades its own base: dark at the roots, bright at the tips
    if (mat > 0.5 && mat < 3.5) {
        float h   = mat < 1.5 ? isTop : (mat < 2.5 ? isTop * 0.6 : 0.6 + isTop * 0.4);
        float occ = 1.0 - PLANT_AO * (1.0 - h);
    #ifdef PIXEL_LIGHT
        ao     *= occ;      // applied to sky + block light per pixel
    #else
        amb    *= occ;
    #endif
        direct *= occ;
    }
#endif

    emissive = 0.0;
#ifdef PROGRAM_TERRAIN
    if (abs(mat - MAT_EMISSIVE) < 0.5)       emissive = EMISSIVE_STRENGTH;
    else if (abs(mat - MAT_EMISSIVE2) < 0.5) emissive = EMISSIVE_STRENGTH * 0.5;
#endif

#ifdef USE_WET
    // Rain-soaked ground: darker albedo + Fresnel sky sheen (per vertex)
    wetAdd = vec3(0.0);
    #ifdef USE_PUDDLES
        viewPosP   = viewPos;
        worldXZ    = playerPos.xz + cameraPosition.xz;
        puddleBase = 0.0;
    #endif
    float wetW = wetness * vWetBiome;          // only where it actually rains
    if (wetW > 0.01 && mat < 0.5) {
        float upF = dot(N, gbufferModelView[1].xyz);
        float wet = wetW * clamp((lm.y - 0.82) * 7.0, 0.0, 1.0)
                  * clamp(upF * 2.0 - 1.0, 0.0, 1.0);
        #ifdef USE_PUDDLES
            puddleBase = wet * step(0.95, upF);   // only flat tops collect water
        #endif
        amb    *= 1.0 - 0.32 * wet;
        direct *= 1.0 - 0.32 * wet;
        vec3  V = normalize(viewPos);
        float F = 0.04 + 0.96 * pow5(1.0 - clamp(dot(-V, N), 0.0, 1.0));
        wetAdd  = valletSky(reflect(V, N), false) * (F * wet * 0.85);
    }
#endif

#ifdef SHADOWS_ACTIVE
    #ifdef PROGRAM_HAND
        shadowPos  = vec3(0.0);
        shadowFade = 1.0;
    #else
        vec3  worldN = mat3(gbufferModelViewInverse) * N;
        float NdotL  = dot(N, shadowLightPosition * 0.01);
        shadowPos    = valletShadowPos(playerPos, worldN, NdotL, shadowFade);
    #endif
    #ifndef PIXEL_LIGHT
        direct *= mix(1.0, fakeShadow(lm.y), shadowFade);
    #endif
#endif

#ifdef PIXEL_LIGHT
    lmAo = vec3(valletBlockLevel(lm.x, viewPos), lm.y, ao);
#endif

    lightAmb    = amb;
    lightDirect = direct;
    fogData     = valletFog(viewPos, playerPos + cameraPosition);
}
