/*
    Vallet Shaders - settings.glsl
    Every user facing option lives here. Iris scans this file for the
    option menu. Values in [brackets] are the selectable steps.

    Defaults = profile "APPLE_M1" (Apple M1 / M2 class). See shaders.properties.
*/

#ifndef VALLET_SETTINGS
#define VALLET_SETTINGS

#define VALLET_VERSION 1 // [1]

/* ---------- Performance: Shadows ---------- */
//#define SHADOWS                  // Real-time shadow map. Costs a second geometry pass - off on weak chips.
#define SHADOW_FILTER 1            // [0 1 2 3] 0 = hard (1 tap), 1 = soft (4 taps), 2 = smooth (8 taps), 3 = contact hardening PCSS (6 + 12 taps)
//#define SHADOW_ENTITIES          // Mobs, players and block entities cast real shadows (replaces the vanilla blob).
const int   shadowMapResolution = 1024;  // [512 768 1024 1536 2048 3072 4096]
const float shadowDistance      = 80.0;  // [48.0 64.0 80.0 96.0 112.0 128.0 160.0]
const float shadowDistanceRenderMul = 1.0;   // Only render shadow casters inside shadowDistance (big CPU saving)
const float entityShadowDistanceMul = 0.25;  // [0.15 0.25 0.4 0.6 1.0] Entity shadows only close to the player (big CPU saving)
const float shadowIntervalSize      = 4.0;   // Snap shadow camera - avoids shimmering
const bool  shadowHardwareFiltering = true;  // Free 2x2 PCF from the texture unit
const bool  shadowHardwareFiltering1 = false; // shadowtex1 = raw depth for the PCSS blocker search
#define SHADOW_DISTORT 0.85        // [0.70 0.75 0.80 0.85 0.90] Higher = sharper near the player, blurrier far away

/* ---------- Performance: World ---------- */
#define WAVING 1                   // [0 1 2] 0 = off, 1 = plants, 2 = plants + leaves + vines
#define WATER_WAVES 2              // [0 1 2] 0 = flat, 1 = 2 wave layers, 2 = 4 wave layers
#define WATER_REFLECTIONS          // Physically based Fresnel sky reflection + sun glint on water (no SSR - zero extra passes)
#define WATER_DEPTH_FOG            // Water gets clearer in the shallows, deeper in the depths (1 depth read)
#define WET_SURFACES               // Ground darkens and gets a sky sheen while it rains
#define HAND_LIGHT                 // Torches in your hand light the world
#define FOLIAGE_SSS                // Sunlight shines through leaves and grass
#define CLOUD_MODE 2               // [0 1 2] 0 = off, 1 = fast (flat), 2 = fancy (3D)

/* ---------- Post (single, ultra cheap final pass) ---------- */
//#define SHARPEN                  // Contrast adaptive style sharpening (4 taps)
#define SHARPEN_STRENGTH 0.5       // [0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0]
#define VIGNETTE                   // Subtle lens vignette
#define VIGNETTE_STRENGTH 0.35     // [0.1 0.2 0.25 0.3 0.35 0.4 0.5 0.6 0.8 1.0]

/* ---------- Light ---------- */
#define SUN_INTENSITY 1.0          // [0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.75 2.0]
#define MOON_INTENSITY 1.0         // [0.25 0.5 0.75 1.0 1.25 1.5 2.0 3.0]
#define AMBIENT_INTENSITY 1.0      // [0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5]
#define NIGHT_BRIGHTNESS 1.0       // [0.5 0.75 1.0 1.25 1.5 2.0 3.0]
#define MIN_LIGHT 1.0              // [0.0 0.25 0.5 0.75 1.0 1.5 2.0 3.0 4.0] Darkest possible light in caves
#define BLOCKLIGHT_TEMP 2800       // [2200 2500 2800 3100 3400 3700 4000] Color temperature of torches in Kelvin
#define BLOCKLIGHT_INTENSITY 1.0   // [0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.75 2.0]
#define EMISSIVE_STRENGTH 1.0      // [0.0 0.25 0.5 0.75 1.0 1.25 1.5 2.0 3.0]
#define BRIGHT_SURFACES 0.4        // [0.0 0.2 0.3 0.4 0.5 0.6] Tames very bright textures (sand, snow, quartz) to real-world albedo
#define AO_STRENGTH 1.0            // [0.0 0.25 0.5 0.75 1.0 1.25 1.5]
#define SSS_STRENGTH 1.0           // [0.25 0.5 0.75 1.0 1.25 1.5 2.0]
#define FAKE_SHADOW_START 0.80     // [0.70 0.75 0.80 0.85 0.90] Skylight level below which sunlight is blocked (shadowless mode)
#define PLANT_SHADING 1            // [0 1] 1 = grass receives sky light like the ground under it, sun light stays directional
#define PLANT_AO 0.55              // [0.0 0.15 0.3 0.45 0.55 0.65 0.75] How dark grass gets at its roots
#define FOLIAGE_SATURATION 0.7     // [0.4 0.5 0.6 0.7 0.8 0.9 1.0] Biome grass / leaf color saturation (1.0 = vanilla)
#define FOLIAGE_BRIGHTNESS 0.72    // [0.55 0.6 0.66 0.72 0.8 0.9 1.0] Biome grass / leaf brightness (1.0 = vanilla)

/* ---------- Camera / Color ---------- */
#define TONEMAP 0                  // [0 1 2] 0 = ACES film, 1 = Hable filmic, 2 = Reinhard soft
#define EXPOSURE 1.0               // [0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.75 2.0]
#define AUTO_EXPOSURE 1.0          // [0.0 0.25 0.5 0.75 1.0] How much your eyes adapt to caves and night
#define SATURATION 1.05            // [0.6 0.7 0.8 0.9 0.95 1.0 1.05 1.1 1.15 1.2 1.3 1.4]
#define CONTRAST 1.0               // [0.8 0.85 0.9 0.95 1.0 1.05 1.1 1.15 1.2]
#define WHITE_BALANCE 0            // [-3 -2 -1 0 1 2 3] Negative = cooler, positive = warmer

/* ---------- Atmosphere ---------- */
#define FOG_DENSITY 1.0            // [0.0 0.25 0.5 0.75 1.0 1.25 1.5 2.0 3.0]
#define FOG_HEIGHT_FALLOFF 1.0     // [0.25 0.5 0.75 1.0 1.5 2.0 3.0] How fast haze thins out with altitude
#define BORDER_FOG                 // Hide the edge of the render distance
#define BORDER_FOG_START 0.75      // [0.5 0.6 0.7 0.75 0.8 0.85 0.9]
#define SKY_BRIGHTNESS 1.0         // [0.5 0.75 1.0 1.25 1.5]
#define SUNSET_STRENGTH 1.0        // [0.0 0.25 0.5 0.75 1.0 1.25 1.5 2.0]
#define STAR_BRIGHTNESS 1.0        // [0.0 0.5 1.0 1.5 2.0 3.0]
#define SUN_BRIGHTNESS 1.0         // [0.5 1.0 1.5 2.0 3.0] Brightness of the sun and moon discs
#define SUN_SIZE 0.4               // [0.2 0.3 0.4 0.5 0.6 0.8 1.0] Size of the sun and moon (1.0 = vanilla, which is ~30x the real sun)
#define CLOUD_OPACITY 0.85         // [0.3 0.4 0.5 0.6 0.7 0.8 0.85 0.9 1.0]
#define CLOUD_BRIGHTNESS 1.0       // [0.5 0.75 1.0 1.25 1.5]
#define RAIN_OPACITY 0.6           // [0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 1.0]
const float sunPathRotation = -30.0;   // [-45.0 -40.0 -35.0 -30.0 -25.0 -20.0 -15.0 -10.0 -5.0 0.0 5.0 10.0 15.0 20.0 25.0 30.0]
const float wetnessHalflife = 400.0;
const float drynessHalflife = 100.0;
const float eyeBrightnessHalflife = 6.0;
const float ambientOcclusionLevel = 1.0;

/* ---------- Water ---------- */
#define WATER_STYLE 1              // [0 1 2] 0 = clear, 1 = clear with subtle texture detail, 2 = vanilla texture
#define WATER_REFLECT 0.6          // [0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0] Reflection strength (1.0 = physically exact Fresnel)
#define WATER_CLARITY 1.5          // [0.5 0.75 1.0 1.25 1.5 2.0 2.5 3.0]
#define WATER_BIOME_TINT 0.4       // [0.0 0.2 0.4 0.6 0.8 1.0] How much the biome water color is used
#define WAVE_HEIGHT 0.6            // [0.2 0.4 0.6 0.8 1.0 1.25 1.5 2.0]
#define WAVE_SPEED 0.75            // [0.25 0.5 0.75 1.0 1.25 1.5 2.0]
#define UNDERWATER_FOG 1.0         // [0.25 0.5 0.75 1.0 1.5 2.0]

/* ---------- Wind ---------- */
#define WIND_STRENGTH 1.0          // [0.25 0.5 0.75 1.0 1.25 1.5 2.0]
#define WIND_SPEED 1.0             // [0.25 0.5 0.75 1.0 1.25 1.5 2.0]

/* ---------- Other dimensions ---------- */
#define NETHER_FOG 1.0             // [0.0 0.25 0.5 0.75 1.0 1.5 2.0]
#define NETHER_BRIGHTNESS 1.0      // [0.5 0.75 1.0 1.25 1.5 2.0]
#define END_BRIGHTNESS 1.0         // [0.5 0.75 1.0 1.25 1.5 2.0]

/* Reference options that are only consumed by shaders.properties so Iris
   recognises them as toggles. */
#ifdef SHADOW_ENTITIES
#endif
#if CLOUD_MODE == 0
#endif

/* ---------- Derived (do not edit) ---------- */
#if defined SHADOWS && defined DIM_OVERWORLD
    #define SHADOWS_ACTIVE
#endif

#if defined WET_SURFACES && defined PROGRAM_TERRAIN && defined DIM_OVERWORLD
    #define USE_WET
#endif

#endif
