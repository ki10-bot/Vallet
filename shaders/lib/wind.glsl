#ifndef VALLET_WIND
#define VALLET_WIND

#ifndef VALLET_COMMON
uniform float frameTimeCounter;
#endif

vec3 windOffset(vec3 worldPos, float mat, float isTop, float sky, float rain) {
#if WAVING == 0
    return vec3(0.0);
#else
    float amp;
    if (mat > 0.5 && mat < 1.5)      amp = isTop * 0.10;
    else if (mat > 1.5 && mat < 2.5) amp = isTop * 0.06;
    else if (mat > 2.5 && mat < 3.5) amp = 0.06 + isTop * 0.07;
    #if WAVING >= 2
    else if (mat > 3.5 && mat < 4.5) amp = 0.035;
    else if (mat > 4.5 && mat < 5.5) amp = 0.055;
    #endif
    else return vec3(0.0);

    float t = frameTimeCounter * WIND_SPEED;
    vec3  p = worldPos;
    float gust = sin(t * 0.37 + p.x * 0.031 + p.z * 0.027) * 0.5 + 0.5;
    float w1 = sin(t * 1.70 + p.x * 0.55 + p.z * 0.35 + p.y * 0.2);
    float w2 = sin(t * 2.90 + p.x * 1.30 - p.z * 1.10);
    float w3 = cos(t * 2.20 + p.z * 0.80 + p.x * 0.40);

    amp *= WIND_STRENGTH * (0.55 + 0.75 * gust) * (1.0 + rain * 1.3) * sky;
    return vec3(w1 * 0.75 + w2 * 0.25, (w2 - w1) * 0.12, w3 * 0.65 + w2 * 0.2) * amp;
#endif
}

#endif

