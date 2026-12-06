/*
    Vallet Shaders - lit.fsh
    The entire per-pixel cost: 1 texture read, 1 multiply-add,
    tone curve, fog blend (+ optional shadow taps).
*/

#define VALLET_FRAGMENT
#define VALLET_LIT
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/shadow.glsl"
#ifdef USE_PUDDLES
    #include "/lib/weather.glsl"
#endif

uniform sampler2D gtexture;

#ifdef PROGRAM_ENTITIES
    uniform vec4 entityColor;
#endif

in vec2  texcoord;
in vec4  tint;
in vec3  lightAmb;
in vec3  lightDirect;
in vec4  fogData;
flat in float emissive;

#ifdef SHADOWS_ACTIVE
    in vec3  shadowPos;
    in float shadowFade;
#endif

#ifdef USE_WET
    in vec3 wetAdd;
#endif
#ifdef PIXEL_LIGHT
    in vec3 lmAo;
#endif
#ifdef USE_PUDDLES
    in vec3  viewPosP;
    in vec2  worldXZ;
    in float puddleBase;
#endif

#ifdef PIXEL_LIGHT
/* Multi-bounce AO (Jimenez et al. 2016): bright surfaces bounce light back
   into their own corners, so AO gets softer and never looks dirty. */
vec3 multiBounceAO(float ao, vec3 alb) {
    vec3 a =  2.0404 * alb - 0.3324;
    vec3 b = -4.7951 * alb + 0.6417;
    vec3 c =  2.7552 * alb + 0.6903;
    return max(vec3(ao), ((ao * a + b) * ao + c) * ao);
}
#endif

/* DRAWBUFFERS:0 */
void main() {
    vec4 albedo = texture(gtexture, texcoord) * tint;

#ifdef PROGRAM_ENTITIES
    albedo.rgb = mix(albedo.rgb, entityColor.rgb, entityColor.a);   // hurt / creeper flash
#endif
#ifdef PROGRAM_WEATHER
    albedo.a *= W_RAIN_ALPHA;
#endif

    vec3 alb    = valletAlbedo(albedo.rgb);
    vec3 direct = lightDirect;

#ifdef PIXEL_LIGHT
    /* ---- Soft light: every non-linear light curve per pixel ----
       Vertex interpolation of a curve gives faceted, diamond-shaped torch
       pools and hard skylight steps. Evaluating the curves here costs ~20 ALU
       and gives perfectly round, smooth light. */
    float bl  = lmAo.x;
    float sky = lmAo.y;
    float aoF = mix(1.0, lmAo.z, AO_STRENGTH);
    #if LIGHT_QUALITY >= 2
        vec3 aoC = multiBounceAO(aoF, alb);
    #else
        vec3 aoC = vec3(aoF);
    #endif

    #if defined DIM_OVERWORLD
        float skyF = sky * sky;
        #ifdef SHADOWS_ACTIVE
            float gate = clamp(sky * 4.0 - 0.6, 0.0, 1.0) * mix(1.0, fakeShadow(sky), shadowFade);
        #else
            float gate = fakeShadow(sky);
        #endif
        direct *= gate * mix(1.0, lmAo.z, 0.3 * AO_STRENGTH);
    #else
        const float skyF = 1.0;
    #endif

    vec3 bLight = blockLight(bl);
    #if LIGHT_QUALITY >= 2
        // Hot core: right next to a flame the light is whiter, the tail stays amber
        float b4 = bl * bl; b4 *= b4;
        bLight *= 1.0 + vec3(0.0, 0.16, 0.38) * (b4 * b4);
    #endif
#endif

#ifdef SHADOWS_ACTIVE
    if (shadowFade < 0.999 && direct.r + direct.g + direct.b > 1e-4) {
        direct *= mix(valletShadow(shadowPos), 1.0, shadowFade);
    }
#endif

#ifdef PIXEL_LIGHT
    vec3 light = (lightAmb * skyF + bLight) * aoC
               + vec3(0.55, 0.62, 0.75) * (0.0105 * MIN_LIGHT) + vec3(nightVision * 0.35)
               + direct;
#else
    vec3 light = lightAmb + direct;
#endif

    if (emissive > 0.0) {
        // Only the bright parts of a texture glow (torch flame yes, stick no)
        float mx = max(albedo.r, max(albedo.g, albedo.b));
        light += emissive * (0.12 + 2.6 * clamp(mx * 2.0 - 1.0, 0.0, 1.0));
    }

    vec3 col = alb * light;

#ifdef USE_PUDDLES
    float puddle = 0.0;
    if (puddleBase > 0.01) {
        puddle = puddleMask(worldXZ, puddleBase);
        if (puddle > 0.0) {
            /* Standing water: soaked dark ground under a thin mirror film */
            vec3 upV = gbufferModelView[1].xyz;
            vec3 N   = upV;
        #if W_RIPPLES == 1
            if (vRain > 0.02) {
                vec2 g = rippleGrad(worldXZ, frameTimeCounter) * vRain;
                N = normalize(upV - gbufferModelView[0].xyz * g.x - gbufferModelView[2].xyz * g.y);
            }
        #endif
            vec3  V    = normalize(viewPosP);
            vec3  R    = reflect(V, N);
            float F    = 0.02 + 0.98 * pow5(1.0 - clamp(dot(-V, N), 0.0, 1.0));
            float skyL = puddleBase;   // already contains the open-sky test
            vec3  refl = valletSky(R, false) * skyL;
            float RdotL = max(dot(R, shadowLightPosition * 0.01), 0.0);
            refl += direct * (pow(RdotL, 600.0) * 12.0);
            col = mix(col * (1.0 - 0.45 * puddle), refl, F * puddle * 0.92);
        }
    }
#endif

#ifdef USE_WET
    #ifdef USE_PUDDLES
        col += wetAdd * (1.0 - puddle);
    #else
        col += wetAdd;
    #endif
#endif

    col = valletTonemap(col);
    col = mix(col, fogData.rgb, fogData.a);

#ifdef IRIS_INLINE_GLINT
    if (mc_hasGlint()) col += mc_sampleGlint();
#endif

    gl_FragData[0] = vec4(col, albedo.a);
}
