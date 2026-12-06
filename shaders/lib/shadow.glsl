/*
    Vallet Shaders - shadow.glsl
    Distorted shadow map. Projection happens per VERTEX, the fragment only
    performs 1 (hard) or 4 (soft) hardware-filtered taps.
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

/* Normal-offset bias scaled by the real size of one shadow texel at this
   distance (derived from the distortion function) - no acne, no peter-panning. */
vec3 valletShadowPos(vec3 playerPos, vec3 worldNormal, float NdotL, out float fade) {
    float dist  = length(playerPos);
    float pd    = clamp(dist / shadowDistance, 0.0, 1.0);
    float scale = pd * SHADOW_DISTORT + (1.0 - SHADOW_DISTORT);
    float texel = (2.0 * shadowDistance / float(shadowMapResolution)) * scale * scale * (1.0 / (1.0 - SHADOW_DISTORT));
    vec3  bias  = worldNormal * (texel * (1.1 + 1.6 * (1.0 - clamp(NdotL, 0.0, 1.0))) + 0.012);

    vec3 sp = mat3(shadowModelView) * (playerPos + bias) + shadowModelView[3].xyz;
    sp = vec3(shadowProjection[0].x, shadowProjection[1].y, shadowProjection[2].z) * sp + shadowProjection[3].xyz;

    fade = clamp(pd * 6.0 - 5.0, 0.0, 1.0);      // Last 1/6 of the range fades to fake shadows
    return distortShadow(sp) * 0.5 + 0.5;
}
#endif

#if defined SHADOWS_ACTIVE && defined VALLET_FRAGMENT
uniform sampler2DShadow shadowtex0;

float valletShadow(vec3 sp) {
#if SHADOW_FILTER == 1
    const float o = 0.85 / float(shadowMapResolution);
    float s  = texture(shadowtex0, vec3(sp.xy + vec2( o,  o), sp.z));
          s += texture(shadowtex0, vec3(sp.xy + vec2(-o,  o), sp.z));
          s += texture(shadowtex0, vec3(sp.xy + vec2( o, -o), sp.z));
          s += texture(shadowtex0, vec3(sp.xy + vec2(-o, -o), sp.z));
    return s * 0.25;
#else
    return texture(shadowtex0, sp);
#endif
}
#endif

#endif
