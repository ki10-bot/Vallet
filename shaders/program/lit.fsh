/*
    Vallet Shaders - lit.fsh
    The entire per-pixel cost: 1 texture read, 1 multiply-add,
    tone curve, fog blend (+ optional shadow taps).
*/

#define VALLET_FRAGMENT
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/shadow.glsl"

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

/* DRAWBUFFERS:0 */
void main() {
    vec4 albedo = texture(gtexture, texcoord) * tint;

#ifdef PROGRAM_ENTITIES
    albedo.rgb = mix(albedo.rgb, entityColor.rgb, entityColor.a);   // hurt / creeper flash
#endif
#ifdef PROGRAM_WEATHER
    albedo.a *= RAIN_OPACITY;
#endif

    vec3 direct = lightDirect;
#ifdef SHADOWS_ACTIVE
    if (shadowFade < 0.999 && direct.r + direct.g + direct.b > 1e-4) {
        direct *= mix(valletShadow(shadowPos), 1.0, shadowFade);
    }
#endif

    vec3 light = lightAmb + direct;

    if (emissive > 0.0) {
        // Only the bright parts of a texture glow (torch flame yes, stick no)
        float mx = max(albedo.r, max(albedo.g, albedo.b));
        light += emissive * (0.12 + 2.6 * clamp(mx * 2.0 - 1.0, 0.0, 1.0));
    }

    vec3 col = valletAlbedo(albedo.rgb) * light;
#ifdef USE_WET
    col += wetAdd;
#endif

    col = valletTonemap(col);
    col = mix(col, fogData.rgb, fogData.a);

#ifdef IRIS_INLINE_GLINT
    if (mc_hasGlint()) col += mc_sampleGlint();
#endif

    gl_FragData[0] = vec4(col, albedo.a);
}
