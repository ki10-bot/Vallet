/*
    Vallet Shaders - fog.glsl
    Per-vertex fog. Returns display-space fog color (already tone mapped,
    so it matches the sky pixel-perfectly) in .rgb and the blend in .a.
*/

#ifndef VALLET_FOG
#define VALLET_FOG

uniform float far;
uniform int   isEyeInWater;
uniform float blindness;
uniform float darknessFactor;
uniform vec3  fogColor;

vec3 waterFogLinear() {
#if defined DIM_OVERWORLD
    float lightLevel = dot(vAmbient, LUMA) * 1.4 + dot(vLightColor, LUMA) * 0.35 + 0.004;
    return vec3(0.030, 0.140, 0.180) * lightLevel * mix(0.25, 1.0, vEyeSky);
#else
    return vec3(0.012, 0.050, 0.065);
#endif
}

/* Fog for a medium the camera is inside of (water / lava / snow / blindness).
   Returns a < 0 when the camera is in clear air. */
vec4 mediumFog(float dist) {
    vec4 f = vec4(0.0, 0.0, 0.0, -1.0);
    if (isEyeInWater == 1) {
        f = vec4(valletTonemap(waterFogLinear()), 1.0 - exp2(-dist * 0.055 * UNDERWATER_FOG));
    } else if (isEyeInWater == 2) {
        f = vec4(0.95, 0.38, 0.06, clamp(dist * 0.45, 0.0, 1.0));
    } else if (isEyeInWater == 3) {
        f = vec4(0.72, 0.80, 0.88, clamp(dist * 0.35, 0.0, 1.0));
    }
    float blind = max(blindness, darknessFactor);
    if (blind > 0.001) {
        float b = clamp(dist * 0.22 * blind, 0.0, 1.0);
        f.rgb *= 1.0 - blind;
        f.a = max(f.a, b);
    }
    return f;
}

#if defined DIM_OVERWORLD
/* Extra haze from the climate: rain, thunder, sand and snow storms.
   Level 3 adds slowly drifting gusts (evaluated per vertex = free). */
float weatherFog(vec3 worldPos) {
    float d = (vRain * 0.0105 + vThunder * 0.004) * W_FOG;
    #ifdef STORMS_ON
        float storm = vSand * SAND_DENS + vSnow * SNOW_DENS;
        #if W_SAND >= 3 || W_SNOW >= 3
            float t = frameTimeCounter;
            float g = sin(dot(worldPos.xz, vec2(0.045, 0.031)) + t * 1.30)
                    * sin(dot(worldPos.xz, vec2(-0.027, 0.052)) - t * 0.85 + worldPos.y * 0.06);
            storm *= 0.75 + 0.55 * g;
        #endif
        d += storm;
    #endif
    return d;
}
#endif

vec4 valletFog(vec3 viewPos, vec3 worldPos) {
    float worldY = worldPos.y;
    float dist = length(viewPos);
    vec3  dir  = viewPos / max(dist, 1e-4);
    vec4  fog;

#if defined DIM_NETHER
    fog.rgb = fogColor;   // Matches the vanilla clear color exactly
    fog.a   = 1.0 - exp2(-dist * 0.0105 * NETHER_FOG);
#elif defined DIM_END
    fog.rgb = valletTonemap(END_FOG * END_BRIGHTNESS);
    fog.a   = 1.0 - exp2(-dist * 0.0035 * FOG_DENSITY);
#else
    vec3 skyCol = valletSky(dir, true);
    skyCol  = mix(CAVE_FOG * MIN_LIGHT, skyCol, vEyeSky);
    float hf = exp2(-max(worldY - 62.0, 0.0) * 0.022 * FOG_HEIGHT_FALLOFF);
    fog.a   = 1.0 - exp2(-dist * (vFogDensity * FOG_DENSITY * hf + weatherFog(worldPos)) * (0.15 + 0.85 * vEyeSky));
    fog.rgb = valletTonemap(skyCol);
#endif

#ifdef BORDER_FOG
    float b = clamp((dist / far - BORDER_FOG_START) * (1.0 / (1.0 - BORDER_FOG_START)), 0.0, 1.0);
    fog.a = max(fog.a, b * b * (3.0 - 2.0 * b));
#endif

    vec4 m = mediumFog(dist);
    if (m.a >= 0.0) fog = m;
    return fog;
}

#endif
