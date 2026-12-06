/*
    Vallet Shaders - unlit.fsh
*/

#define VALLET_FRAGMENT
#include "/lib/settings.glsl"

#ifndef PROGRAM_BASIC
    uniform sampler2D gtexture;
#endif

#ifdef PROGRAM_TEXTURED
    in vec4 fogData;
#endif

in vec2 texcoord;
in vec4 glcolor;

/* DRAWBUFFERS:0 */
void main() {
#ifdef PROGRAM_BASIC
    vec4 c = glcolor;
#else
    vec4 c = texture(gtexture, texcoord) * glcolor;
#endif

#if defined PROGRAM_BEACON
    c.rgb = min(c.rgb * 1.35, vec3(1.0));
#elif defined PROGRAM_SPIDEREYES
    c.rgb = min(c.rgb * 1.15, vec3(1.0));
#elif defined PROGRAM_TEXTURED
    c.rgb = mix(c.rgb, fogData.rgb, fogData.a);
#endif

    gl_FragData[0] = c;
}
