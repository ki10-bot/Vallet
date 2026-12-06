/*
    Vallet Shaders - final.fsh
    Iris always copies colortex0 to the screen. This pass replaces that copy,
    so vignette + dithering are essentially free. The optional sharpen filter
    (contrast adaptive, 5 taps) is the only "expensive" thing in Vallet and
    is off by default.
*/

#define VALLET_FRAGMENT
#include "/lib/settings.glsl"

uniform sampler2D colortex0;
uniform float viewWidth;
uniform float viewHeight;

in vec2 texcoord;

float ign(vec2 p) {
    return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
}

void main() {
    ivec2 px  = ivec2(gl_FragCoord.xy);
    vec3  col = texelFetch(colortex0, px, 0).rgb;

#ifdef SHARPEN
    // AMD CAS-lite: sharpen less where local contrast is already high
    ivec2 mx  = ivec2(viewWidth, viewHeight) - 1;
    vec3  n   = texelFetch(colortex0, min(px + ivec2(0, 1), mx), 0).rgb;
    vec3  s   = texelFetch(colortex0, max(px - ivec2(0, 1), ivec2(0)), 0).rgb;
    vec3  e   = texelFetch(colortex0, min(px + ivec2(1, 0), mx), 0).rgb;
    vec3  w   = texelFetch(colortex0, max(px - ivec2(1, 0), ivec2(0)), 0).rgb;
    vec3  mnC = min(col, min(min(n, s), min(e, w)));
    vec3  mxC = max(col, max(max(n, s), max(e, w)));
    vec3  amp = sqrt(clamp(min(mnC, 1.0 - mxC) / max(mxC, 1e-4), 0.0, 1.0));
    vec3  wgt = -amp * (SHARPEN_STRENGTH * 0.2);
    col = clamp((col + (n + s + e + w) * wgt) / (1.0 + 4.0 * wgt), 0.0, 1.0);
#endif

#ifdef VIGNETTE
    vec2  v = texcoord - 0.5;
    col *= 1.0 - dot(v, v) * VIGNETTE_STRENGTH;
#endif

    col += (ign(gl_FragCoord.xy) - 0.5) * (1.0 / 255.0);

    /* DRAWBUFFERS:0 */
    gl_FragData[0] = vec4(col, 1.0);
}
