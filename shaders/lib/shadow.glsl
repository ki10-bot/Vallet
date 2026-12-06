/*
    Vallet Shaders - shadow.glsl
    Distorted shadow map.

    Vertex stage : projects into (undistorted) shadow clip space incl. a
                   normal-offset bias sized to the real local texel size.
    Fragment     : applies the distortion per pixel (exact, no interpolation
                   error across large triangles) and filters:

      SHADOW_FILTER 0  Hard      1 hardware PCF tap            (Medium-)
      SHADOW_FILTER 1  Soft      4 hardware PCF taps           (Medium)
      SHADOW_FILTER 2  Smooth    8 rotated Poisson PCF taps    (High)
      SHADOW_FILTER 3  Contact   PCSS: 6 blocker taps + 12 PCF (Ultra)
                                 sharp at the contact point, soft far away,
                                 exactly like real sunlight.

    Every hardware PCF tap already averages 2x2 texels for free.
    Fully lit pixels skip the PCSS filter (early out after the blocker search).
*/

#ifndef VALLET_SHADOW
#define VALLET_SHADOW

vec3 distortShadow(vec3 p) {
    float f = length(p.xy) * SHADOW_DISTORT + (1.0 - SHADOW_DISTORT);
    return vec3(p.xy / f, p.z * 0.25);
}

#if defined SHADOWS_ACTIVE && defined VALLET_VERTEX
uniform mat4 shadowModelView;
uniform mat4 shadowProjection;

/* Returns the UNdistorted shadow clip position (distortion happens per pixel). */
vec3 valletShadowPos(vec3 playerPos, vec3 worldNormal, float NdotL, out float fade) {
    float dist  = length(playerPos);
    float pd    = clamp(dist / shadowDistance, 0.0, 1.0);
    float scale = pd * SHADOW_DISTORT + (1.0 - SHADOW_DISTORT);
    float texel = (2.0 * shadowDistance / float(shadowMapResolution)) * scale * scale * (1.0 / (1.0 - SHADOW_DISTORT));
    vec3  bias  = worldNormal * (texel * (1.1 + 1.6 * (1.0 - clamp(NdotL, 0.0, 1.0))) + 0.012);

    vec3 sp = mat3(shadowModelView) * (playerPos + bias) + shadowModelView[3].xyz;
    sp = vec3(shadowProjection[0].x, shadowProjection[1].y, shadowProjection[2].z) * sp + shadowProjection[3].xyz;

    fade = clamp(pd * 6.0 - 5.0, 0.0, 1.0);      // Last 1/6 of the range fades to skylight shadows
    return sp;
}
#endif

#if defined SHADOWS_ACTIVE && defined VALLET_FRAGMENT
uniform sampler2DShadow shadowtex0;           // hardware compare (PCF)
#if SHADOW_FILTER >= 3
uniform sampler2D shadowtex1;                 // raw depth for the blocker search
uniform mat4      shadowProjection;
#endif

const float SHADOW_TEXEL = 1.0 / float(shadowMapResolution);

#if SHADOW_FILTER >= 2
const vec2 POISSON12[12] = vec2[12](
    vec2(-0.326, -0.406), vec2(-0.840, -0.074), vec2(-0.696,  0.457), vec2(-0.203,  0.621),
    vec2( 0.962, -0.195), vec2( 0.473, -0.480), vec2( 0.519,  0.767), vec2( 0.185, -0.893),
    vec2( 0.507,  0.064), vec2( 0.896,  0.412), vec2(-0.322, -0.933), vec2(-0.792, -0.598)
);

mat2 shadowRotation() {
    // Static per-pixel rotation (interleaved gradient noise) - turns banding into fine, stable grain
    float a = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715)))) * 6.2831853;
    float c = cos(a), s = sin(a);
    return mat2(c, s, -s, c);
}
#endif

/* clipPos: undistorted shadow clip position from the vertex shader */
float valletShadow(vec3 clipPos) {
    vec3 sp = distortShadow(clipPos) * 0.5 + 0.5;

#if SHADOW_FILTER == 0
    return texture(shadowtex0, sp);

#elif SHADOW_FILTER == 1
    const float o = 0.85 * SHADOW_TEXEL;
    float s  = texture(shadowtex0, vec3(sp.xy + vec2( o,  o), sp.z));
          s += texture(shadowtex0, vec3(sp.xy + vec2(-o,  o), sp.z));
          s += texture(shadowtex0, vec3(sp.xy + vec2( o, -o), sp.z));
          s += texture(shadowtex0, vec3(sp.xy + vec2(-o, -o), sp.z));
    return s * 0.25;

#elif SHADOW_FILTER == 2
    mat2  rot = shadowRotation() * (1.9 * SHADOW_TEXEL);
    float s = 0.0;
    for (int i = 0; i < 8; i++) {
        s += texture(shadowtex0, vec3(sp.xy + rot * POISSON12[i], sp.z));
    }
    return s * 0.125;

#else
    /* ---- PCSS (contact hardening) ---- */
    // Local size of one world block in shadow-map UV (derivative of the distortion)
    float d    = length(clipPos.xy);
    float k    = d * SHADOW_DISTORT + (1.0 - SHADOW_DISTORT);
    float uvPerBlock = (0.5 / shadowDistance) * (1.0 - SHADOW_DISTORT) / (k * k);
    // window depth -> blocks
    float depthToBlocks = 1.0 / (0.125 * abs(shadowProjection[2].z));

    mat2  rot = shadowRotation();

    // 1) Blocker search: average depth of occluders around this pixel
    float searchR = max(0.45 * uvPerBlock, 2.5 * SHADOW_TEXEL);
    float blockers = 0.0, nBlock = 0.0;
    for (int i = 0; i < 6; i++) {
        float bd = textureLod(shadowtex1, sp.xy + rot * POISSON12[i * 2] * searchR, 0.0).r;
        if (bd < sp.z) { blockers += bd; nBlock += 1.0; }
    }
    if (nBlock < 0.5) return 1.0;                     // nothing in the way: fully lit, skip PCF

    // 2) Penumbra width grows with the distance to the occluder (sun disc ~1.7 deg)
    float occluderDist = (sp.z - blockers / nBlock) * depthToBlocks;
    float penumbra = clamp(occluderDist * 0.03 * uvPerBlock, 0.7 * SHADOW_TEXEL, 10.0 * SHADOW_TEXEL);

    // 3) Filter
    mat2  r2 = rot * penumbra;
    float s = 0.0;
    for (int i = 0; i < 12; i++) {
        s += texture(shadowtex0, vec3(sp.xy + r2 * POISSON12[i], sp.z));
    }
    return s * (1.0 / 12.0);
#endif
}
#endif

#endif
