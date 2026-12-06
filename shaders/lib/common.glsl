/*
    Vallet Shaders - common.glsl
    Shared math: tone mapping, analytic sky, fog, light colors.

    Performance philosophy:
      * Everything that only depends on time/weather is evaluated ONCE per
        frame on the CPU (custom uniforms in shaders.properties).
      * Everything that is constant across a block face is evaluated per
        VERTEX (lighting, fog, shadow coordinates).
      * The fragment shader only does: 1 texture read, a multiply-add,
        a tone curve and an optional shadow tap.
      * No deferred / composite passes at all. One optional final pass that
        replaces the copy Iris would do anyway.
      * Gamma 2.0 approximation (x*x / sqrt) instead of pow(2.2).
*/

#ifndef VALLET_COMMON
#define VALLET_COMMON

/* ---------- Per-frame CPU uniforms (see shaders.properties) ---------- */
uniform vec3  vLightColor;   // Direct sun / moon light, linear
uniform vec3  vAmbient;      // Sky irradiance, linear
uniform vec3  vSkyZenith;    // Sky color straight up
uniform vec3  vSkyHorizon;   // Sky color at the horizon
uniform vec3  vSunGlow;      // Mie glow around the sun (sunset color)
uniform vec3  vMoonGlow;     // Glow around the moon
uniform float vFogDensity;   // Atmospheric haze density
uniform float vEyeSky;       // 0 = player underground, 1 = outside (smoothed)
uniform float vExposure;     // Eye adaptation
uniform float vMoonUp;       // 1 while the moon is the light source
uniform float vNight;        // Night factor
uniform float vToe;          // Tone curve toe: soft by day, deep at night / in caves

uniform vec3 sunPosition;
uniform vec3 upPosition;

const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);

/* ---------- Constant colors (folded at compile time) ---------- */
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

float pow5(float x) { float x2 = x * x; return x2 * x2 * x; }

/* Interleaved gradient noise - 1 dot + 2 fract, used to dither 8 bit output */
float ign(vec2 p) {
    return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
}

/* ---------- Tone mapping ---------- */
vec3 toneCurve(vec3 x, float toe) {
#if TONEMAP == 1
    // John Hable / Uncharted 2 filmic curve
    const float A = 0.15, B = 0.50, C = 0.10, D = 0.20, E = 0.02, F = 0.30, W = 11.2;
    x *= 2.2;
    vec3 c = ((x * (A * x + C * B) + D * E) / (x * (A * x + B) + D * F)) - E / F;
    const float w = ((W * (A * W + C * B) + D * E) / (W * (A * W + B) + D * F)) - E / F;
    return c * (1.0 / w);
#elif TONEMAP == 2
    // Extended Reinhard, white point 3 - very soft highlights
    return x * (1.0 + x * (1.0 / 9.0)) / (1.0 + x);
#else
    // ACES filmic fit (Krzysztof Narkowicz) with an adjustable toe - 2 MAD + 1 DIV per channel.
    // toe 0.03 = original (deep blacks, used at night), ~0.10 by day so shadows keep detail.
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

/* Linear HDR -> display. Gamma 2.0 approximation (sqrt) + soft highlight
   shoulder so bright surfaces (sand, snow) never blind. */
vec3 valletTonemap(vec3 c) {
    c = toneCurve(c * (valletExposure() * WB), valletToe());
    c = clamp(c, 0.0, 1.0);
    c = mix(c, c * c * (3.0 - 2.0 * c), CONTRAST - 1.0);
    c = mix(vec3(dot(c, LUMA)), c, SATURATION);
    c = sqrt(max(c, 0.0));
    vec3 h = max(c - 0.6, 0.0);
    return c - 0.45 * h * h;
}

/* Texture color -> linear albedo. Very bright textures are pulled towards
   real-world albedo (sand ~0.45, not 0.74). */
vec3 valletAlbedo(vec3 tex) {
    vec3 a = tex * tex;
    return a - BRIGHT_SURFACES * a * a;
}

/* ---------- Analytic sky ----------
   dir: normalized VIEW space direction (no matrix needed - sun and up are
   already provided in view space by Iris). ~20 ALU. */
vec3 valletSky(vec3 dir, const bool fog) {
    vec3  upV  = upPosition  * 0.01;
    vec3  sunV = sunPosition * 0.01;
    float up   = dot(dir, upV);
    float mu   = dot(dir, sunV);
    float h    = max(up, 0.0);

    // Rayleigh-like gradient: deep zenith, bright thick-air horizon
    vec3 sky = mix(vSkyHorizon, vSkyZenith, sqrt(h));

    // Mie scattering: sharp aureole + wide horizon glow towards the sun
    float hz = 1.0 - h; hz *= hz; hz *= hz;
    float m  = max(mu, 0.0);
    float m2 = m * m;
    float aureole = 0.010 / (1.010 - mu);
    sky += vSunGlow * (aureole + (m2 * m2 * 0.85 + m2 * 0.18) * hz * SUNSET_STRENGTH);

    // Moon sits exactly opposite of the sun in Minecraft
    sky += vMoonGlow * (0.006 / (1.006 + mu));

    if (!fog) {
        // Below the horizon: thick ground haze, slightly darker
        sky *= 1.0 - clamp(-up * 3.0, 0.0, 1.0) * 0.55;
    }
    return sky * SKY_BRIGHTNESS;
}

#endif
