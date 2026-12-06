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
#if W_RIPPLES == 1 && defined DIM_OVERWORLD
    #include "/lib/weather.glsl"
#endif

uniform sampler2D gtexture;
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
#if W_RIPPLES == 1 && defined DIM_OVERWORLD
        // Raindrops hitting the surface (only while it rains here, open sky)
        if (vRain > 0.02 && skyLight > 0.85 && dot(normalV, upV) > 0.5) {
            vec2 rg = rippleGrad(worldXZ, frameTimeCounter) * (vRain * 1.4);
            N = normalize(N - gbufferModelView[0].xyz * rg.x - gbufferModelView[2].xyz * rg.y);
        }
#endif
        float cosT = abs(dot(V, N));
        float F    = 0.02 + 0.98 * pow5(1.0 - cosT);

        /* Water color = light that survives absorption + scattering, NOT paint.
           Vanilla biome colors (#3F76E4 ...) are almost pure blue once linearised,
           so they are desaturated and normalised before use. */
        vec3  bt = tint.rgb;
        float bl = max(dot(bt, LUMA), 0.01);
        bt = mix(vec3(bl), bt, 0.5) * (0.36 / bl);
        vec3 wTint  = mix(vec3(0.15, 0.33, 0.33), bt, WATER_BIOME_TINT);
        vec3 absorb = wTint * wTint;
        vec3 body   = absorb * (lightAmb + direct * 0.5) * 0.28;
#if WATER_STYLE == 1
        // Subtle detail from the vanilla texture - breaks up the flat "painted" look
        body *= 0.55 + 0.9 * dot(tex.rgb, LUMA);
#elif WATER_STYLE == 2
        body *= tex.rgb * tex.rgb * 3.2;
#endif

        float aBody;
#ifdef WATER_DEPTH_FOG
        float dT    = texelFetch(depthtex1, ivec2(gl_FragCoord.xy), 0).r;
        vec2  zw    = mat2(gbufferProjectionInverse[2].zw, gbufferProjectionInverse[3].zw) * vec2(dT * 2.0 - 1.0, 1.0);
        float thick = max(-zw.x / zw.y + viewPos.z, 0.0) / max(abs(V.z), 0.05);
        aBody = clamp(1.0 - exp2(-thick * (0.36 / WATER_CLARITY)), 0.04, 0.90);
#else
        aBody = clamp(0.50 / WATER_CLARITY, 0.10, 0.85);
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
            // Without screen-space reflections the real scene (trees, hills) would be
            // replaced by bright sky -> that is what makes water look like plastic.
            // Darken low reflection angles where terrain would normally be seen.
            // Grazing rays see distant land / forest, not the bright pale horizon:
            // fade them to a dim, slightly blue-green landscape tone instead of
            // greying out the sky (that grey was the "milky / whitish" water).
            float upR  = dot(R, upV);
            vec3  land = mix(vSkyHorizon, vSkyZenith, 0.6) * vec3(0.26, 0.31, 0.30);
            refl = mix(land, valletSky(R, false), clamp(upR * 3.0, 0.0, 1.0)) * mix(0.04, 1.0, sky2);
            vec3  L     = shadowLightPosition * 0.01;
            float RdotL = max(dot(R, L), 0.0);
            // Only a tight sun glint - the old broad lobe was the "plastic film"
            spec = vLightColor * (pow(RdotL, 900.0) * 38.0 * specMask * shadow);
#else
            refl = mix(vSkyHorizon, vSkyZenith, 0.4) * (sky2 * 0.7);
#endif
            // Wavy water never becomes a perfect mirror: the micro facets average
            // the Fresnel peak down at grazing angles.
            F = min(F, 0.72) * WATER_REFLECT;
        }

        alpha = aBody + (1.0 - aBody) * F;
        col   = (body * (aBody * (1.0 - F)) + refl * F + spec) / max(alpha, 1e-3);
    } else {
        /* ---------- Stained glass, ice, slime, honey, portals ---------- */
        vec4 albedo = tex * tint;
        vec3 light  = lightAmb + direct;
        if (abs(mat - 20.0) < 0.5) light += EMISSIVE_STRENGTH * 1.6;
        col   = valletAlbedo(albedo.rgb) * light;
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
