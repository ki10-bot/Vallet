/*
    Vallet Shaders - light.glsl  (vertex stage only)
    Computes the whole lighting model per vertex. Block faces in Minecraft
    are flat, so per-vertex lighting is visually identical to per-pixel
    lighting for terrain, at a fraction of the cost.
*/

#ifndef VALLET_LIGHT
#define VALLET_LIGHT

uniform mat4  gbufferModelViewInverse;
uniform vec3  cameraPosition;
uniform int   heldBlockLightValue;
uniform int   heldBlockLightValue2;

/* Material ids (block.properties minus 10000) */
#define MAT_PLANT      1.0
#define MAT_TALL_LOW   2.0
#define MAT_TALL_HIGH  3.0
#define MAT_LEAVES     4.0
#define MAT_VINE       5.0
#define MAT_WATER     10.0
#define MAT_EMISSIVE  20.0
#define MAT_EMISSIVE2 21.0
#define MAT_GLASS     50.0

/* Raw lightmap -> 0..1 light level */
vec2 valletLightmap() {
    vec2 lm = (gl_TextureMatrix[1] * gl_MultiTexCoord1).xy;
    return clamp(lm * (16.0 / 15.0) - (1.0 / 30.0), 0.0, 1.0);
}

/* Block light level incl. the torch in your hand */
float valletBlockLevel(float bl, vec3 viewPos) {
#ifdef HAND_LIGHT
    float held = float(max(heldBlockLightValue, heldBlockLightValue2));
    bl = max(bl, clamp((held - length(viewPos)) * (1.0 / 15.0), 0.0, 1.0));
#endif
    return bl;
}

float lightIntensity() {
    return mix(SUN_INTENSITY, MOON_INTENSITY * NIGHT_BRIGHTNESS, vMoonUp);
}

/*
    N       : view space normal
    viewPos : view space position
    lm      : light levels (block, sky)
    ao      : vanilla ambient occlusion (1 = none)
    mat     : material id
    amb     : out - light that is never shadowed (sky, block, emissive base)
    direct  : out - sun / moon light, to be multiplied with the shadow map
*/
void valletLighting(vec3 N, vec3 viewPos, vec2 lm, float ao, float mat,
                    out vec3 amb, out vec3 direct)
{
    vec3 upV = gbufferModelView[1].xyz;

    float bl = valletBlockLevel(lm.x, viewPos);

    bool plant   = mat > 0.5 && mat < 3.5;
    bool foliage = mat > 0.5 && mat < 5.5;

    vec3 Nr = N;   // real geometric normal (kept for directional plant light)
#if PLANT_SHADING == 1
    if (plant) N = upV;
#endif

    float NdotU = dot(N, upV);
    float aoF   = mix(1.0, ao, AO_STRENGTH);
    vec3  block = blockLight(bl);

#if defined DIM_NETHER
    amb    = (fogColor * fogColor * 0.55 + NETHER_AMBIENT) * NETHER_BRIGHTNESS * (0.80 + 0.20 * NdotU);
    direct = vec3(0.0);
#elif defined DIM_END
    amb    = END_AMBIENT * END_BRIGHTNESS * (0.72 + 0.28 * NdotU);
    direct = vec3(0.0);
#else
    float sky  = lm.y;
#ifdef PIXEL_LIGHT
    // Soft light: the sky falloff curve is applied per pixel (lit.fsh)
    float sky2 = 1.0;
#else
    float sky2 = sky * sky;
#endif
    float li   = lightIntensity();
    float nightScale = mix(1.0, NIGHT_BRIGHTNESS, vNight);

    // Hemisphere sky light + warm ground bounce
    amb  = vAmbient * ((0.62 + 0.38 * NdotU) * sky2 * AMBIENT_INTENSITY * nightScale);
    amb += vLightColor * (li * 0.08 * sky2 * (0.5 - 0.5 * NdotU));
    vec3  L     = shadowLightPosition * 0.01;
    float NdotL = dot(N, L);

    if (foliage) {
        amb *= 0.78;            // a canopy / grass tuft only sees part of the sky
    } else {
        /* Directional sky: the half of the sky around the sun is brighter, and
           the four side directions are not equally open (like real terrain
           and like vanilla's per-axis face shading, which Iris turns off).
           Every face of a block now reads differently - no more "lit from
           all sides". Per vertex, ~6 ALU. */
        vec3 Nw = mat3(gbufferModelViewInverse) * N;
        amb *= (0.80 + 0.20 * clamp(NdotL * 0.5 + 0.5, 0.0, 1.0))
             * (1.0 - 0.16 * Nw.x * Nw.x - 0.07 * Nw.z * Nw.z);
    #if LIGHT_QUALITY >= 2
        // Sunlight bounced off the lit ground fills walls that face away from
        // the sun -> soft, airy shadows instead of flat ones (1 GI-like term)
        amb += vLightColor * (li * 0.05 * sky2 * (1.0 - abs(NdotU)) * clamp(0.3 - NdotL, 0.0, 1.0));
    #endif
    }

    #if W_GRADE_ON == 1
        // Lightning: a brief cold-white flash over everything under the open sky
        amb += vec3(0.55, 0.60, 0.78) * (vFlash * 1.4 * W_FLASH * sky2);
    #endif
    float diff;
    if (plant) {
        // Thin blades: brightest when the sun hits them side-on, never "flat lit".
        // abs() because crossed quads are double sided.
        diff = 0.18 + 0.42 * abs(dot(Nr, L)) + 0.20 * max(dot(upV, L), 0.0);
    } else if (foliage) {
        // Leaves / vines: real Lambert + a little light transmitted to the back side
        diff = max(NdotL, 0.0) * 0.88 + 0.10;
    } else {
        diff = max(NdotL, 0.0);
    }
    direct = vLightColor * (li * diff);

    #ifdef FOLIAGE_SSS
    if (foliage) {
        // Light shining through leaves - only when looking towards the sun
        float VdotL = max(dot(normalize(viewPos), L), 0.0);
        float v2 = VdotL * VdotL;
        direct += vLightColor * (li * v2 * v2 * v2 * 0.40 * SSS_STRENGTH);
    }
    #endif

    #ifndef PIXEL_LIGHT
        #ifdef SHADOWS_ACTIVE
            direct *= clamp(sky * 4.0 - 0.6, 0.0, 1.0); // Light-leak guard for caves
        #else
            direct *= fakeShadow(sky);
        #endif
        direct *= mix(1.0, ao, 0.3 * AO_STRENGTH);
    #endif
#endif

#ifndef PIXEL_LIGHT
    amb   *= aoF;
    amb   += block * aoF;
    amb   += vec3(0.55, 0.62, 0.75) * (0.0105 * MIN_LIGHT);
    amb   += vec3(nightVision * 0.35);
#endif
    // PIXEL_LIGHT: amb = sky light only (without the sky curve and AO),
    // block light, AO, minimum light and the sky gate follow per pixel.
}

#endif
