#ifndef VALLET_SETTINGS
#define VALLET_SETTINGS

#define VALLET_VERSION 1 // [1]

//#define SHADOWS
#define SHADOW_FILTER 1 // [0 1 2 3]
//#define SHADOW_ENTITIES
const int   shadowMapResolution = 1024; // [512 768 1024 1536 2048 3072 4096]
const float shadowDistance      = 80.0; // [48.0 64.0 80.0 96.0 112.0 128.0 160.0]
const float shadowDistanceRenderMul = 1.0;
const float entityShadowDistanceMul = 0.25; // [0.15 0.25 0.4 0.6 1.0]
const float shadowIntervalSize      = 4.0;
const bool  shadowHardwareFiltering = true;
const bool  shadowHardwareFiltering1 = false;
#define SHADOW_DISTORT 0.85 // [0.70 0.75 0.80 0.85 0.90]

#define CLIMATE 1 // [0 1 2 3 4]

#define WEATHER_PARTICLES
#define RAIN_OPACITY 0.6 // [0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 1.0]
#define RAIN_FOG 1.0 // [0.0 0.25 0.5 0.75 1.0 1.25 1.5 2.0]
#define STORM_DARKNESS 1.0 // [0.0 0.25 0.5 0.75 1.0 1.25 1.5]
#define LIGHTNING_FLASH 1.0 // [0.0 0.25 0.5 0.75 1.0 1.5]
#define SANDSTORM 2 // [0 1 2 3]
#define SNOWSTORM 2 // [0 1 2 3]
#define WET_SURFACES
//#define PUDDLES
//#define RAIN_RIPPLES

#define WAVING 1 // [0 1 2]
#define WATER_WAVES 2 // [0 1 2]
#define WATER_REFLECTIONS
#define WATER_DEPTH_FOG
#define HAND_LIGHT
#define FOLIAGE_SSS
#define CLOUD_MODE 2 // [0 1 2]

//#define SHARPEN
#define SHARPEN_STRENGTH 0.5 // [0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0]
#define VIGNETTE
#define VIGNETTE_STRENGTH 0.35 // [0.1 0.2 0.25 0.3 0.35 0.4 0.5 0.6 0.8 1.0]

#define LIGHT_QUALITY 0 // [0 1 2]
#define SUN_INTENSITY 1.0 // [0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.75 2.0]
#define MOON_INTENSITY 1.0 // [0.25 0.5 0.75 1.0 1.25 1.5 2.0 3.0]
#define AMBIENT_INTENSITY 1.0 // [0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5]
#define NIGHT_BRIGHTNESS 1.0 // [0.5 0.75 1.0 1.25 1.5 2.0 3.0]
#define MIN_LIGHT 1.0 // [0.0 0.25 0.5 0.75 1.0 1.5 2.0 3.0 4.0]
#define BLOCKLIGHT_TEMP 2800 // [2200 2500 2800 3100 3400 3700 4000]
#define BLOCKLIGHT_INTENSITY 1.0 // [0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.75 2.0]
#define EMISSIVE_STRENGTH 1.0 // [0.0 0.25 0.5 0.75 1.0 1.25 1.5 2.0 3.0]
#define BRIGHT_SURFACES 0.4 // [0.0 0.2 0.3 0.4 0.5 0.6]
#define AO_STRENGTH 1.0 // [0.0 0.25 0.5 0.75 1.0 1.25 1.5]
#define SSS_STRENGTH 1.0 // [0.25 0.5 0.75 1.0 1.25 1.5 2.0]
#define FAKE_SHADOW_START 0.80 // [0.70 0.75 0.80 0.85 0.90]
#define PLANT_SHADING 1 // [0 1]
#define PLANT_AO 0.55 // [0.0 0.15 0.3 0.45 0.55 0.65 0.75]
#define FOLIAGE_SATURATION 0.7 // [0.4 0.5 0.6 0.7 0.8 0.9 1.0]
#define FOLIAGE_BRIGHTNESS 0.72 // [0.55 0.6 0.66 0.72 0.8 0.9 1.0]

#define TONEMAP 0 // [0 1 2]
#define EXPOSURE 1.0 // [0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.75 2.0]
#define AUTO_EXPOSURE 1.0 // [0.0 0.25 0.5 0.75 1.0]
#define SATURATION 1.05 // [0.6 0.7 0.8 0.9 0.95 1.0 1.05 1.1 1.15 1.2 1.3 1.4]
#define CONTRAST 1.0 // [0.8 0.85 0.9 0.95 1.0 1.05 1.1 1.15 1.2]
#define WHITE_BALANCE 0 // [-3 -2 -1 0 1 2 3]

#define FOG_DENSITY 1.0 // [0.0 0.25 0.5 0.75 1.0 1.25 1.5 2.0 3.0]
#define FOG_HEIGHT_FALLOFF 1.0 // [0.25 0.5 0.75 1.0 1.5 2.0 3.0]
#define BORDER_FOG
#define BORDER_FOG_START 0.75 // [0.5 0.6 0.7 0.75 0.8 0.85 0.9]
#define SKY_BRIGHTNESS 1.0 // [0.5 0.75 1.0 1.25 1.5]
#define SUNSET_STRENGTH 1.0 // [0.0 0.25 0.5 0.75 1.0 1.25 1.5 2.0]
#define STAR_BRIGHTNESS 1.0 // [0.0 0.5 1.0 1.5 2.0 3.0]
#define SUN_BRIGHTNESS 1.0 // [0.5 1.0 1.5 2.0 3.0]
#define SUN_SIZE 0.4 // [0.2 0.3 0.4 0.5 0.6 0.8 1.0]
#define CLOUD_OPACITY 0.85 // [0.3 0.4 0.5 0.6 0.7 0.8 0.85 0.9 1.0]
#define CLOUD_BRIGHTNESS 1.0 // [0.5 0.75 1.0 1.25 1.5]
const float sunPathRotation = -30.0; // [-45.0 -40.0 -35.0 -30.0 -25.0 -20.0 -15.0 -10.0 -5.0 0.0 5.0 10.0 15.0 20.0 25.0 30.0]
const float wetnessHalflife = 400.0;
const float drynessHalflife = 100.0;
const float eyeBrightnessHalflife = 6.0;
const float ambientOcclusionLevel = 1.0;

#define WATER_STYLE 1 // [0 1 2]
#define WATER_REFLECT 0.6 // [0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0]
#define WATER_CLARITY 1.5 // [0.5 0.75 1.0 1.25 1.5 2.0 2.5 3.0]
#define WATER_BIOME_TINT 0.4 // [0.0 0.2 0.4 0.6 0.8 1.0]
#define WAVE_HEIGHT 0.6 // [0.2 0.4 0.6 0.8 1.0 1.25 1.5 2.0]
#define WAVE_SPEED 0.75 // [0.25 0.5 0.75 1.0 1.25 1.5 2.0]
#define UNDERWATER_FOG 1.0 // [0.25 0.5 0.75 1.0 1.5 2.0]

#define WIND_STRENGTH 1.0 // [0.25 0.5 0.75 1.0 1.25 1.5 2.0]
#define WIND_SPEED 1.0 // [0.25 0.5 0.75 1.0 1.25 1.5 2.0]

#define NETHER_FOG 1.0 // [0.0 0.25 0.5 0.75 1.0 1.5 2.0]
#define NETHER_BRIGHTNESS 1.0 // [0.5 0.75 1.0 1.25 1.5 2.0]
#define END_BRIGHTNESS 1.0 // [0.5 0.75 1.0 1.25 1.5 2.0]

#ifdef SHADOW_ENTITIES
#endif
#if CLOUD_MODE == 0
#endif

#if defined SHADOWS && defined DIM_OVERWORLD
    #define SHADOWS_ACTIVE
#endif

#if CLIMATE == 0
    #define W_PARTICLES 0
    #define W_RAIN_ALPHA 0.0
    #define W_FOG 0.0
    #define W_STORM 0.0
    #define W_FLASH 0.0
    #define W_GRADE_ON 0
    #define W_SAND 0
    #define W_SNOW 0
    #define W_WET 0
    #define W_PUDDLES 0
    #define W_RIPPLES 0
#elif CLIMATE == 1
    #define W_PARTICLES 1
    #define W_RAIN_ALPHA 0.45
    #define W_FOG 0.6
    #define W_STORM 0.5
    #define W_FLASH 0.5
    #define W_GRADE_ON 1
    #define W_SAND 1
    #define W_SNOW 1
    #define W_WET 0
    #define W_PUDDLES 0
    #define W_RIPPLES 0
#elif CLIMATE == 2
    #define W_PARTICLES 1
    #define W_RAIN_ALPHA 0.65
    #define W_FOG 1.0
    #define W_STORM 1.0
    #define W_FLASH 1.0
    #define W_GRADE_ON 1
    #define W_SAND 2
    #define W_SNOW 2
    #define W_WET 1
    #define W_PUDDLES 0
    #define W_RIPPLES 0
#elif CLIMATE == 3
    #define W_PARTICLES 1
    #define W_RAIN_ALPHA 0.8
    #define W_FOG 1.35
    #define W_STORM 1.25
    #define W_FLASH 1.0
    #define W_GRADE_ON 1
    #define W_SAND 3
    #define W_SNOW 3
    #define W_WET 1
    #define W_PUDDLES 1
    #define W_RIPPLES 1
#else
    #ifdef WEATHER_PARTICLES
        #define W_PARTICLES 1
    #else
        #define W_PARTICLES 0
    #endif
    #define W_RAIN_ALPHA RAIN_OPACITY
    #define W_FOG RAIN_FOG
    #define W_STORM STORM_DARKNESS
    #define W_FLASH LIGHTNING_FLASH
    #define W_GRADE_ON 1
    #define W_SAND SANDSTORM
    #define W_SNOW SNOWSTORM
    #ifdef WET_SURFACES
        #define W_WET 1
    #else
        #define W_WET 0
    #endif
    #ifdef PUDDLES
        #define W_PUDDLES 1
    #else
        #define W_PUDDLES 0
    #endif
    #ifdef RAIN_RIPPLES
        #define W_RIPPLES 1
    #else
        #define W_RIPPLES 0
    #endif
#endif

#if W_WET == 1 && defined PROGRAM_TERRAIN && defined DIM_OVERWORLD
    #define USE_WET
    #if W_PUDDLES == 1
        #define USE_PUDDLES
    #endif
#endif

#if LIGHT_QUALITY >= 1 && defined VALLET_LIT && !defined PROGRAM_WEATHER && !defined PROGRAM_PARTICLES
    #define PIXEL_LIGHT
#endif

#endif

