#ifndef VALLET_SHADOW
#define VALLET_SHADOW

vec3 distortShadow(vec3 p) {
    float f = length(p.xy) * SHADOW_DISTORT + (1.0 - SHADOW_DISTORT);
    return vec3(p.xy / f, p.z * 0.25);
}

#if defined SHADOWS_ACTIVE && defined VALLET_VERTEX
uniform mat4 shadowModelView;
uniform mat4 shadowProjection;

vec3 valletShadowPos(vec3 playerPos, vec3 worldNormal, float NdotL, out float fade) {
    float dist  = length(playerPos);
    float pd    = clamp(dist / shadowDistance, 0.0, 1.0);
    float scale = pd * SHADOW_DISTORT + (1.0 - SHADOW_DISTORT);
    float texel = (2.0 * shadowDistance / float(shadowMapResolution)) * scale * scale * (1.0 / (1.0 - SHADOW_DISTORT));
    vec3  bias  = worldNormal * (texel * (1.1 + 1.6 * (1.0 - clamp(NdotL, 0.0, 1.0))) + 0.012);

    vec3 sp = mat3(shadowModelView) * (playerPos + bias) + shadowModelView[3].xyz;
    sp = vec3(shadowProjection[0].x, shadowProjection[1].y, shadowProjection[2].z) * sp + shadowProjection[3].xyz;

    fade = clamp(pd * 6.0 - 5.0, 0.0, 1.0);
    return sp;
}
#endif

#if defined SHADOWS_ACTIVE && defined VALLET_FRAGMENT
uniform sampler2DShadow shadowtex0;
#if SHADOW_FILTER >= 3
uniform sampler2D shadowtex1;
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
    float a = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715)))) * 6.2831853;
    float c = cos(a), s = sin(a);
    return mat2(c, s, -s, c);
}
#endif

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
    float d    = length(clipPos.xy);
    float k    = d * SHADOW_DISTORT + (1.0 - SHADOW_DISTORT);
    float uvPerBlock = (0.5 / shadowDistance) * (1.0 - SHADOW_DISTORT) / (k * k);
    float depthToBlocks = 1.0 / (0.125 * abs(shadowProjection[2].z));

    mat2  rot = shadowRotation();

    float searchR = max(0.45 * uvPerBlock, 2.5 * SHADOW_TEXEL);
    float blockers = 0.0, nBlock = 0.0;
    for (int i = 0; i < 6; i++) {
        float bd = textureLod(shadowtex1, sp.xy + rot * POISSON12[i * 2] * searchR, 0.0).r;
        if (bd < sp.z) { blockers += bd; nBlock += 1.0; }
    }
    if (nBlock < 0.5) return 1.0;

    float occluderDist = (sp.z - blockers / nBlock) * depthToBlocks;
    float penumbra = clamp(occluderDist * 0.03 * uvPerBlock, 0.7 * SHADOW_TEXEL, 10.0 * SHADOW_TEXEL);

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

