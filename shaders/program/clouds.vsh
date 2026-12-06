/*
    Vallet Shaders - clouds.vsh
    In 26.x Iris generates cloud geometry procedurally and provides real
    face normals - we light the clouds with the same sun / sky as the world.
*/

#define VALLET_VERTEX
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/fog.glsl"


out vec4 cloudColor;   // rgb: display color, a: opacity

void main() {
    gl_Position  = ftransform();
    vec3 viewPos = (gl_ModelViewMatrix * gl_Vertex).xyz;
    float dist   = length(viewPos);

    vec3  N  = gl_NormalMatrix * gl_Normal;
    float nl = dot(N, N);
    N = nl > 1e-4 ? N * inversesqrt(nl) : gbufferModelView[1].xyz;
    float NdotU = dot(N, gbufferModelView[1].xyz);
    float NdotL = dot(N, shadowLightPosition * 0.01);

#if defined DIM_OVERWORLD
    float li = mix(SUN_INTENSITY, MOON_INTENSITY * NIGHT_BRIGHTNESS, vMoonUp);
    // Bright sunlit tops, multiple-scattering fill, darker bellies
    vec3 light = vAmbient * (1.25 + 0.45 * NdotU)
               + vLightColor * (li * (max(NdotL, 0.0) * 0.65 + 0.35));
    vec3 lin = vec3(0.82) * light * CLOUD_BRIGHTNESS;
    vec3 col = valletTonemap(lin);

    vec3 skyCol = valletTonemap(valletSky(viewPos / max(dist, 1e-4), true));
    float haze  = 1.0 - exp2(-dist * (vFogDensity * 0.35 + 0.0011 + vRain * 0.002 * W_FOG));
    #ifdef STORMS_ON
        haze = max(haze, max(vSand * SAND_COVER, vSnow * SNOW_COVER));   // storms hide the clouds
    #endif
    col = mix(col, skyCol, haze);
#else
    vec3 col = valletTonemap(END_AMBIENT * 2.0);
#endif

    vec4 m = mediumFog(dist);
    if (m.a >= 0.0) col = mix(col, m.rgb, m.a);

    cloudColor = vec4(col, gl_Color.a * CLOUD_OPACITY * 1.15);
}
