#ifndef VALLET_COMMON
#define VALLET_COMMON

uniform vec3  vLightColor;
uniform vec3  vAmbient;
uniform vec3  vSkyZenith;
uniform vec3  vSkyHorizon;
uniform vec3  vSunGlow;
uniform vec3  vMoonGlow;
uniform float vFogDensity;
uniform float vEyeSky;
uniform float vExposure;
uniform float vMoonUp;
uniform float vNight;
uniform float vToe;
uniform float vRain;
uniform float vSand;
uniform float vSnow;
uniform float vThunder;
uniform float vFlash;
uniform float vWetBiome;

uniform vec3 sunPosition;
uniform vec3 upPosition;

uniform mat4  gbufferModelView;
uniform vec3  shadowLightPosition;
uniform float frameTimeCounter;
uniform float rainStrength;
uniform float wetness;
uniform float nightVision;

const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);

#if   BLOCKLIGHT_TEMP == 2200
    const vec3 BLOCK_COLOR = vec3(1.00, 0.50, 0.17);
#elif BLOCKLIGHT_TEMP == 2500
    const vec3 BLOCK_COLOR = vec3(1.00, 0.56, 0.24);
#elif BLOCKLIGHT_TEMP == 3100
    const vec3 BLOCK_COLOR = vec3(1.00, 0.67, 0.40);
#elif BLOCKLIGHT_TEMP == 3400
    const vec3 BLOCK_COLOR = vec3(1.00, 0.72, 0.48);
#elif BLOCKLIGHT_TEMP == 3700
    const vec3 BLOCK_COLOR = vec3(1.00, 0.76, 0.55);
#elif BLOCKLIGHT_TEMP == 4000
    const vec3 BLOCK_COLOR = vec3(1.00, 0.80, 0.62);
#else
    const vec3 BLOCK_COLOR = vec3(1.00, 0.62, 0.32);
#endif

#if   WHITE_BALANCE == -3
    const vec3 WB = vec3(0.86, 0.95, 1.16);
#elif WHITE_BALANCE == -2
    const vec3 WB = vec3(0.91, 0.97, 1.10);
#elif WHITE_BALANCE == -1
    const vec3 WB = vec3(0.95, 0.99, 1.05);
#elif WHITE_BALANCE == 1
    const vec3 WB = vec3(1.05, 1.00, 0.94);
#elif WHITE_BALANCE == 2
    const vec3 WB = vec3(1.10, 1.01, 0.88);
#elif WHITE_BALANCE == 3
    const vec3 WB = vec3(1.16, 1.02, 0.82);
#else
    const vec3 WB = vec3(1.0);
#endif

const vec3 NETHER_AMBIENT = vec3(0.115, 0.070, 0.050);
const vec3 END_AMBIENT    = vec3(0.105, 0.088, 0.145);
const vec3 END_FOG        = vec3(0.040, 0.032, 0.060);
const vec3 CAVE_FOG       = vec3(0.004, 0.0048, 0.0062);

#if   W_SAND == 1
    const float SAND_DENS = 0.006; const float SAND_COVER = 0.30;
#elif W_SAND == 2
    const float SAND_DENS = 0.030; const float SAND_COVER = 0.80;
#elif W_SAND >= 3
    const float SAND_DENS = 0.040; const float SAND_COVER = 0.90;
#else
    const float SAND_DENS = 0.0;   const float SAND_COVER = 0.0;
#endif
#if   W_SNOW == 1
    const float SNOW_DENS = 0.005; const float SNOW_COVER = 0.25;
#elif W_SNOW == 2
    const float SNOW_DENS = 0.024; const float SNOW_COVER = 0.75;
#elif W_SNOW >= 3
    const float SNOW_DENS = 0.032; const float SNOW_COVER = 0.88;
#else
    const float SNOW_DENS = 0.0;   const float SNOW_COVER = 0.0;
#endif
#if defined DIM_OVERWORLD && (W_SAND > 0 || W_SNOW > 0)
    #define STORMS_ON
#endif
#if defined DIM_OVERWORLD && W_GRADE_ON == 1
    #define WEATHER_GRADE
#endif

vec3 blockLight(float bl) {
    float b2 = bl * bl;
    return BLOCK_COLOR * ((b2 * b2 * 1.30 + b2 * 0.50 + bl * 0.030) * BLOCKLIGHT_INTENSITY);
}

float fakeShadow(float sky) {
    float s = clamp((sky - FAKE_SHADOW_START) * (1.0 / (0.97 - FAKE_SHADOW_START)), 0.0, 1.0);
    return s * s * (3.0 - 2.0 * s);
}

#ifdef STORMS_ON
vec3 stormColor(out float cover) {
    float s = vSand * SAND_COVER;
    float w = vSnow * SNOW_COVER;
    cover = max(s, w);
    float lightL = dot(vAmbient, LUMA) * 1.1 + dot(vLightColor, LUMA) * 0.22 + 0.002;
    vec3  col = (vec3(0.95, 0.64, 0.36) * s + vec3(0.80, 0.86, 0.95) * w) / max(s + w, 1e-4);
    return col * lightL;
}
#endif

float pow5(float x) { float x2 = x * x; return x2 * x2 * x; }

float ign(vec2 p) {
    return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
}

vec3 toneCurve(vec3 x, float toe) {
#if TONEMAP == 1
    const float A = 0.15, B = 0.50, C = 0.10, D = 0.20, E = 0.02, F = 0.30, W = 11.2;
    x *= 2.2;
    vec3 c = ((x * (A * x + C * B) + D * E) / (x * (A * x + B) + D * F)) - E / F;
    const float w = ((W * (A * W + C * B) + D * E) / (W * (A * W + B) + D * F)) - E / F;
    return c * (1.0 / w);
#elif TONEMAP == 2
    return x * (1.0 + x * (1.0 / 9.0)) / (1.0 + x);
#else
    return (x * (2.51 * x + toe)) / (x * (2.43 * x + 0.59) + 0.14);
#endif
}

float valletExposure() {
#if defined DIM_OVERWORLD
    return mix(0.8, vExposure, AUTO_EXPOSURE) * EXPOSURE;
#else
    return 1.35 * EXPOSURE;
#endif
}

float valletToe() {
#if defined DIM_OVERWORLD
    return vToe;
#else
    return 0.03;
#endif
}

vec3 valletTonemap(vec3 c) {
#ifdef WEATHER_GRADE
    float storm = vThunder * 0.28 * W_STORM;
    vec3  grade = vec3(1.0 - storm);
    #if W_SAND > 0
        grade *= mix(vec3(1.0), vec3(1.05, 0.93, 0.76), vSand * SAND_COVER);
    #endif
    #if W_SNOW > 0
        grade *= mix(vec3(1.0), vec3(0.95, 0.99, 1.06), vSnow * SNOW_COVER);
    #endif
    c = toneCurve(c * (valletExposure() * WB * grade), valletToe());
    const float satBase = SATURATION;
    float sat = satBase * (1.0 - storm);
#else
    c = toneCurve(c * (valletExposure() * WB), valletToe());
    const float sat = SATURATION;
#endif
    c = clamp(c, 0.0, 1.0);
    c = mix(c, c * c * (3.0 - 2.0 * c), CONTRAST - 1.0);
    c = mix(vec3(dot(c, LUMA)), c, sat);
    c = sqrt(max(c, 0.0));
    vec3 h = max(c - 0.6, 0.0);
    return c - 0.45 * h * h;
}

vec3 valletAlbedo(vec3 tex) {
    vec3 a = tex * tex;
    return a - BRIGHT_SURFACES * a * a;
}

vec3 valletSky(vec3 dir, const bool fog) {
    vec3  upV  = upPosition  * 0.01;
    vec3  sunV = sunPosition * 0.01;
    float up   = dot(dir, upV);
    float mu   = dot(dir, sunV);
    float h    = max(up, 0.0);

    vec3 sky = mix(vSkyHorizon, vSkyZenith, sqrt(h));

    float hz = 1.0 - h; hz *= hz; hz *= hz;
    float m  = max(mu, 0.0);
    float m2 = m * m;
    float aureole = 0.010 / (1.010 - mu);
    sky += vSunGlow * (aureole + (m2 * m2 * 0.85 + m2 * 0.18) * hz * SUNSET_STRENGTH);

    sky += vMoonGlow * (0.006 / (1.006 + mu));

#if defined DIM_OVERWORLD && W_GRADE_ON == 1
    sky += vec3(0.50, 0.54, 0.70) * (vFlash * 0.6 * W_FLASH);
#endif
#ifdef STORMS_ON
    float cover;
    vec3  sc = stormColor(cover);
    sky = mix(sky, sc, cover * (1.0 - 0.35 * h));
#endif

    if (!fog) {
        sky *= 1.0 - clamp(-up * 3.0, 0.0, 1.0) * 0.55;
    }
    return sky * SKY_BRIGHTNESS;
}

#endif

