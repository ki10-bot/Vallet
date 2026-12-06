/*
    Vallet Shaders - weather.glsl  (fragment stage, climate level 3 / custom)
    Procedural puddles and raindrop ripples. No textures, no extra passes.
    Only ever evaluated on pixels that can actually be wet (flat, open sky,
    rain biome, raining) - everywhere else a single branch skips it.
*/

#ifndef VALLET_WEATHER
#define VALLET_WEATHER

/* Dave Hoskins "hash without sine" - stable on every GPU, also far from 0,0 */
float hash12(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}
vec2 hash22(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.xx + p3.yz) * p3.zy);
}

float valueNoise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash12(i);
    float b = hash12(i + vec2(1.0, 0.0));
    float c = hash12(i + vec2(0.0, 1.0));
    float d = hash12(i + vec2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

/* 0 = dry ground, 1 = standing water. wet (0..1) grows the puddles. */
float puddleMask(vec2 worldXZ, float wet) {
    float n  = valueNoise(worldXZ * 0.16) * 0.68 + valueNoise(worldXZ * 0.55 + 7.3) * 0.32;
    float th = 0.80 - 0.26 * wet;
    return clamp((n - th) * 12.0, 0.0, 1.0);
}

/* One layer of expanding raindrop rings: every cell gets one drop with its
   own position and timing. Returns the height gradient (xz). */
vec2 rippleLayer(vec2 p, float t) {
    vec2  cell = floor(p);
    vec2  h    = hash22(cell);
    vec2  d    = fract(p) - (0.25 + 0.5 * h);
    float ph   = fract(t + h.x * 7.31);
    float r    = length(d);
    float x    = r - ph * 0.42;
    float ring = exp2(-x * x * 1400.0) * cos(x * 45.0);
    float amp  = (1.0 - ph) * (1.0 - ph);
    return d * (ring * amp / max(r, 0.02));
}

vec2 rippleGrad(vec2 worldXZ, float time) {
    vec2 p = worldXZ * 1.7;
    float t = time * 1.15;
    return (rippleLayer(p, t) + rippleLayer(p + vec2(0.47, 0.71) + 13.0, t + 0.5)) * 0.28;
}

#endif
