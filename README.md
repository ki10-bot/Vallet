<p align="center">
  <img src="assets/vallet-banner.jpg" alt="Vallet – by KI10 and Vexis" width="100%"/>
</p>

<table>
  <tr>
    <td valign="middle">
      <h1>Vallet</h1>
      <p><strong>A feather-light shaderpack for Minecraft 26.3 (Iris).</strong><br/>
      Natural sunlight, calm clear water, soft shadows and real weather –
      made for weak computers. On an Apple M1 it costs almost no FPS, and it
      still runs on old Intel HD graphics. Windows, macOS and Linux.</p>
      <p><em>The little brother of <a href="https://github.com/ki10-bot/Vexar">Vexar</a></em></p>
    </td>
    <td width="36%" valign="middle" align="center">
      <img src="assets/vallet-logo.webp" alt="Vallet logo – a latte-coloured V, backlit by a warm sun with soft light rays" width="300"/>
    </td>
  </tr>
</table>

## Features

**Light as a feather**
- Built to cost almost nothing: in the default profile the lighting runs once
  per block corner instead of once per pixel, and there are no extra
  full-screen passes
- Profiles are named after the chip you own, from the Intel HD 4000 up to the RTX 4070
- Effects you turn off are removed completely before the game starts, so they
  cost exactly nothing

**Light & shadows**
- Sunlight that turns from white at noon to gold and orange in the evening
- Every side of a block is lit differently, so nothing looks lit from all sides
- Bright sand and snow never blind you, and dark corners keep their detail
- Real shadows of blocks, mobs and your player from *Medium* upwards, getting
  sharper with every profile – up to contact shadows on *Ultra* that are crisp
  at your feet and soft further away
- Soft light on *High* and *Ultra*: round torch light, smooth sky light and
  light bouncing off the ground into the shade
- Warm torch light with a realistic falloff, and torches in your hand light the world
- A realistically sized sun, and a moon that changes with its phase

**Water & reflections**
- Clear water that is see-through in the shallows and deep teal in the depths –
  not plastic, not paint
- Calm natural waves and a tight sun glint instead of a shiny film
- A real view out of the water from below, with the surface acting as a mirror outside it

**Weather & climate**
- Thunderstorms that really get dark, with lightning that lights up the world
- Rain in deserts, badlands and savannas becomes a **sand storm**, snowfall a
  **snow storm** – blending smoothly when you walk between biomes
- Wet ground while it rains (*High*), puddles that mirror the sky and raindrop
  ripples in puddles and on water (*Ultra*)

**World**
- Natural grass and leaf colors instead of poison green, with darker roots and
  leaves that have a lit and a shaded side
- Sunlight shining through leaves, waving plants and leaves with gusts of wind
- Lit 3D clouds, morning mist, haze that thickens in rain, and a fog at the
  edge of your render distance
- Own looks for the Nether and the End

**Easy settings**
- One click hardware profiles, from weakest to strongest:

  | Profile | Rating | Typical hardware |
  |---|---|---|
  | **Intel HD 4000** | Hyper Potato | Intel HD 4000–5500, GT 710, laptops from 2012–2015 |
  | **Intel HD 620** | Ultra Potato | Intel HD 520–630, GT 730, Vega 3, office laptops |
  | **Intel UHD / Vega 6** | Big Potato | Intel UHD 600–770, Vega 6, Chromebooks, Steam Deck |
  | **Iris Xe / Vega 8** | Potato | Intel Iris Xe, Vega 7–11, MX 450 |
  | **Apple M1** *(default)* | Low | M1 / M2 / M3, Radeon 680M / 780M, GTX 1050 |
  | **M1 Pro / GTX 1650** | Medium | M Pro, GTX 1650 / 1060, RX 580, Arc A380 |
  | **RTX 3060** | High | RTX 2060 / 3060, RX 6600 / 7600, Arc A750, M Max |
  | **RTX 4070+** | Ultra | RTX 4070 and up, RX 7800 XT and up |

- **Climate** has its own level right below the profile (*Off, Minimal,
  Obvious, Maximum, Custom*) – change the weather without touching anything else
- All settings in English and German

## Installation

1. Install Minecraft **26.3** with [Iris](https://irisshaders.dev) (Fabric or NeoForge).
2. Download this repository with the green **Code → Download ZIP** button and
   **unpack** it. Put the unpacked folder (the one that contains `shaders/`)
   into `.minecraft/shaderpacks/`. Iris loads it directly as a folder.
   **Delete older Vallet folders there**, so Iris cannot keep loading an old version.
3. Select it in *Options → Video Settings → Shader Packs* and pick your chip
   under **Profile**.

**Check the version in game:** the shader settings show **Vallet v…** at the
bottom of the main page. If the number is older than the newest version here,
an old folder is still selected.

## Settings in short

- **Profile button** (top left): picks the quality of everything at once – just
  choose the chip you have.
- **Climate** (right below): how visibly weather is shown. The profile sets it
  for you, but you can change it on its own.
- **Weather in Detail** (next to Climate): every weather effect on its own –
  only used when Climate is set to *Custom*.
- **Category pages** (Performance, Lighting, Camera, Atmosphere, Water, Wind,
  Nether & End): fine tuning for everything else.

Requirements: Minecraft 26.3 with [Iris](https://irisshaders.dev). No compute
shaders needed – runs on Windows, macOS and Linux, even on integrated graphics.

---

<sub>How Vallet stays this light – the comparison with MakeUp UltraFast and Mellow, the cost per pixel and the file layout – is explained in [docs/TECHNICAL.md](docs/TECHNICAL.md) (German). Every shader variant can be checked offline with <code>python3 tools/validate.py</code>.</sub>
