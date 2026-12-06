/*
    Vallet Shaders - water.fsh
    Realistic water in ONE pass, no screen-space reflections:
      * analytic multi-layer waves (normal only, no tessellation)
      * Schlick Fresnel against the analytic sky
      * sun / moon glint
      * depth based absorption (shallow water is clear)
      * Snell's window + total internal reflection when seen from below
*/

#define VALLET_FRAGMENT
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/shadow.glsl"

uniform sampler2D gtexture;
uniform mat4  gbufferModelView;
uniform vec3  shadowLightPosition;
uniform float frameTimeCounter;
uniform float rainStrength;
uniform int   isEyeInWater;

#ifdef WATER_DEPTH_FOG
    uniform sampler2D depthtex1;
    uniform mat4 gbufferProjectionInverse;
#endif

in vec2  texcoord;
in vec4  tint;
in vec3  lightAmb;
in vec3  lightDirect;
in vec4  fogData;
in vec3  viewPos;
in vec2  worldXZ;
in vec3  normalV;
flat in float mat;
in float skyLight;
in float specMask;

#ifdef SHADOWS_ACTIVE
    in vec3  shadowPos;
    in float shadowFade;
#endif

/* Gradient of a sum of directional sine waves (analytic derivative) */
vec2 waveGrad(vec2 p, float t) {
    p += sin(p.yx * 0.31 + t * 0.21) * 0.9;     // domain warp: breaks visible repetition
    const vec2 d1 = vec2( 0.866,  0.500);
    const vec2 d2 = vec2(-0.600,  0.800);
    const vec2 d3 = vec2( 0.196, -0.981);
    const vec2 d4 = vec2(-0.949, -0.316);
    vec2 g  = d1 * (0.081 * cos(dot(p, d1) * 0.90 + t * 1.15));
         g += d2 * (0.085 * cos(dot(p, d2) * 1.55 + t * 1.60));
#if WATER_WAVES > 1
         g += d3 * (0.068 * cos(dot(p, d3) * 3.10 + t * 2.35));
         g += d4 * (0.058 * cos(dot(p, d4) * 5.30 + t * 3.20));
#endif
    return g;
}

/* DRAWBUFFERS:0 */
void main() {
    vec4 tex = texture(gtexture, texcoord);

    vec3 direct = lightDirect;
    float shadow = 1.0;
#ifdef SHADOWS_ACTIVE
    if (shadowFade < 0.999) shadow = mix(valletShadow(shadowPos), 1.0, shadowFade);
    direct *= shadow;
#endif

    vec3  upV  = gbufferModelView[1].xyz;
    float dist = length(viewPos);
    vec3  V    = viewPos / dist;
    float sky2 = skyLight * skyLight;

    vec3  col;
    float alpha;

    if (mat > 9.5 && mat < 10.5) {
        /* ---------------- WATER ---------------- */
        vec3 N = normalize(normalV);
#if WATER_WAVES > 0
        if (dot(N, upV) > 0.5) {
            vec2 g = waveGrad(worldXZ, frameTimeCounter * WAVE_SPEED)
                   * (WAVE_HEIGHT * (1.0 + rainStrength * 0.6) / (1.0 + dist * 0.035));
            N = normalize(upV - gbufferModelView[0].xyz * g.x - gbufferModelView[2].xyz * g.y);
        }
#endif
        float cosT = abs(dot(V, N));
        float F    = 0.02 + 0.98 * pow5(1.0 - cosT);

        vec3 wTint = mix(vec3(0.24, 0.52, 0.62), tint.rgb, WATER_BIOME_TINT);
#if WATER_STYLE == 1
        wTint *= tex.rgb * 1.35;
#endif
        vec3 absorb = wTint * wTint;
        vec3 body   = absorb * (lightAmb + direct * 0.6) * 0.30;

        float aBody;
#ifdef WATER_DEPTH_FOG
        float dT    = texelFetch(depthtex1, ivec2(gl_FragCoord.xy), 0).r;
        vec2  zw    = mat2(gbufferProjectionInverse[2].zw, gbufferProjectionInverse[3].zw) * vec2(dT * 2.0 - 1.0, 1.0);
        float thick = max(-zw.x / zw.y + viewPos.z, 0.0) / max(abs(V.z), 0.05);
        aBody = clamp(1.0 - exp2(-thick * (0.42 / WATER_CLARITY)), 0.06, 0.97);
#else
        aBody = clamp(0.62 / WATER_CLARITY, 0.10, 0.95);
#endif

        vec3 refl;
        vec3 spec = vec3(0.0);
        if (isEyeInWater == 1) {
            // Seen from below: Snell's window, total internal reflection outside ~48.6 deg
            refl  = absorb * (dot(vAmbient, LUMA) * 0.25 + 0.002);
            F     = clamp((0.70 - cosT) * 8.0, 0.0, 1.0) * 0.92 + 0.03;
            aBody = 0.12;
        } else {
#ifdef WATER_REFLECTIONS
            vec3 R = reflect(V, N);
            refl   = valletSky(R, false) * mix(0.06, 1.0, sky2);
            vec3  L     = shadowLightPosition * 0.01;
            float RdotL = max(dot(R, L), 0.0);
            float r2 = RdotL * RdotL; float r4 = r2 * r2; float r8 = r4 * r4;
            float r32 = r8 * r8; r32 *= r32;
            float glint = pow(RdotL, 600.0) * 70.0 + r32 * 0.45;
            spec = vLightColor * (glint * specMask * shadow);
#else
            refl = mix(vSkyHorizon, vSkyZenith, 0.4) * sky2;
            F   *= 0.6;
#endif
        }

        alpha = aBody + (1.0 - aBody) * F;
        col   = (body * (aBody * (1.0 - F)) + refl * F + spec) / max(alpha, 1e-3);
    } else {
        /* ---------- Stained glass, ice, slime, honey, portals ---------- */
        vec4 albedo = tex * tint;
        vec3 light  = lightAmb + direct;
        if (abs(mat - 20.0) < 0.5) light += EMISSIVE_STRENGTH * 1.6;
        col   = albedo.rgb * albedo.rgb * light;
        alpha = albedo.a;

        if (abs(mat - 50.0) < 0.5 && isEyeInWater == 0) {
            vec3  N = normalize(normalV);
            float F = (0.04 + 0.96 * pow5(1.0 - abs(dot(V, N)))) * 0.75;
            vec3  R = reflect(V, N);
            vec3  refl = valletSky(R, false) * mix(0.06, 1.0, sky2);
            float a2 = alpha + (1.0 - alpha) * F;
            col   = (col * alpha * (1.0 - F) + refl * F) / max(a2, 1e-3);
            alpha = a2;
        }
    }

    col   = valletTonemap(col);
    col   = mix(col, fogData.rgb, fogData.a);
    alpha = mix(alpha, 1.0, fogData.a);

    gl_FragData[0] = vec4(col, alpha);
}
