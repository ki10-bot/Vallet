# Vallet Shaders

**Sehr leicht, sehr realistisch.** Ein Shaderpack für **Minecraft 26.3 + Iris**, gebaut für schwache Rechner.
Ziel: Auf einem Apple M1 soll er praktisch keine FPS kosten. Auf Intel-HD-Grafik soll er noch laufen.

> Geschwindigkeit geht vor Schönheit. Schönheit kommt aus guter Kalibrierung, nicht aus teuren Effekten.

---

## Was Vallet anders macht

Vallet ist nach dem Lesen des Quellcodes von **MakeUp UltraFast** (v9.6), **Mellow** (über den Fork ArkX)
und von **Iris 26.3** selbst entstanden. Die besten Ideen wurden übernommen. Was Leistung kostet, wurde gestrichen.

| | MakeUp UltraFast | Mellow / ArkX | **Vallet** |
|---|---|---|---|
| Vollbild-Passes | 6 (prepare, deferred, composite 0–2, final) | bis zu 16 (deferred 0–1, composite 1–13, final), teils abschaltbar | **1** (final, ersetzt nur Iris' eigene Kopie) |
| Render-Targets | mehrere (colortex1, 4, …) | mehrere | **1** (colortex0, RGBA8) |
| Beleuchtung | pro Vertex | deferred (pro Pixel) | **pro Vertex** |
| Zeit-/Wetterfarben | pro Vertex/Pixel berechnet | teils Custom Uniforms | **einmal pro Frame auf der CPU** (Custom Uniforms) |
| Himmel | eigener prepare-Pass | Vollbild-Shader | **nur im Sky-Mesh** (~20 ALU), Horizont per Vertex-Trick geschlossen |
| Schatten im Standardprofil | an | an | **aus** (Himmelslicht-Schatten, kostenlos). Echte Schatten ab Profil „M1 Pro“ |
| Dimensionen | Laufzeit-Checks | Laufzeit-Checks | **Compile-Zeit** (`world-1/`, `world1/`): null Kosten |

### Kosten pro Pixel (Terrain, Standardprofil)
1 Textur-Read · 1 Multiply-Add für das Licht · Filmkurve · Nebel-Mix.
Mehr nicht. Licht, Nebelfarbe, Nebeldichte, Wind, Nässe und Schattenkoordinaten entstehen im **Vertex-Shader**.
Minecraft-Blockflächen sind flach, deshalb sieht das genauso aus wie Pro-Pixel-Licht.

## Features (alle billig)
- **Physikalisch motivierte Sonne:** Die Lichtfarbe folgt aus der Beer-Lambert-Transmission durch die Luftmasse. Mittags weißes Licht, abends goldenes, dann orangefarbenes.
- **Analytischer Himmel:** Rayleigh-Verlauf, Mie-Aureole um die Sonne, Nachglühen nach Sonnenuntergang, Mondschein-Halo. Dithering verhindert Banding.
- **Mondphasen:** Vollmond ist 4× heller als Neumond.
- **Augen-Anpassung:** Gesteuert über das Himmelslicht an der Kamera. Kein Auslesen des Bildschirms, keine Mipmaps.
- **Wasser in einem einzigen Pass:**
  - analytische Wellen mit Domain-Warp, keine sichtbare Wiederholung
  - Schlick-Fresnel gegen den echten Himmel, gedämpft dort, wo eigentlich Landschaft gespiegelt würde. Dadurch kein Plastik-Look
  - nur ein enges Sonnenglitzern
  - Absorption statt Farbe: flaches Wasser ist klar, tiefes dunkles Petrol
  - Snell-Fenster und Totalreflexion von unten
- **Glas und Eis** spiegeln den Himmel per Fresnel.
- **Klima: eine eigene Einstellung direkt unter dem Profil.** Sie legt fest, wie deutlich das Wetter gezeigt wird. Das Profil setzt sie automatisch, sie lässt sich aber unabhängig davon ändern:

  | Klima | Regen & Gewitter | Sand- & Schneesturm | Boden |
  |---|---|---|---|
  | **Aus** | kein Regen- und Schnee-Rendering (spart Füllrate) | – | trocken |
  | **Minimal** *(bis Medium)* | leichter Regendunst, dezent dunklere Gewitter, schwaches Blitzleuchten | leichter Dunst | trocken |
  | **Offensichtlich** *(High)* | dichter Dunst, dunkle und entsättigte Gewitter, Blitze erhellen Welt und Wolken | echter Sturm mit warmem Staub oder kaltem Schnee, der den Himmel verdeckt | nass mit Himmelsglanz |
  | **Maximal** *(Ultra)* | wie Offensichtlich, nur stärker | zusätzlich treibende Sturmböen | Pfützen mit Spiegelung und Regentropfen-Ringen, Ringe auch auf Wasser |
  | **Eigene** | alles einzeln unter *Wetter im Detail* | | |

  Das Wetter wird pro Biom erkannt: Regen in der Wüste, in Tafelbergen oder in der Savanne wird zum Sandsturm, Schneefall zum Schneesturm. Beim Biomwechsel blendet es weich über. Alle Stufen werden beim Kompilieren aufgelöst, abgeschaltete Effekte kosten also exakt nichts. Pfützen werden nur auf Pixeln berechnet, die wirklich nass werden können.
- **Natürliche Vegetation:**
  - Biomfarben werden zu natürlichem Grün korrigiert, nicht mehr das grelle „Beta-Grün“. Das passiert pro Vertex und kostet nichts.
  - Gras hat dunkle Wurzeln und helle Spitzen.
  - Blätter haben eine echte Licht- und eine Schattenseite.
- **Blatt-Transluzenz (SSS),** wehende Pflanzen mit Böen. Die Schatten wehen mit.
- **Fackel-Licht in Kelvin:** 2800 K, also echtes Glühlampenlicht, mit realistischem Abfall.
- **Leuchtende Blöcke:** Nur die hellen Texel leuchten (die Flamme, nicht der Stiel).
- **Licht in der Hand,** Morgennebel, dichterer Dunst bei Regen, Höhennebel, Randnebel.
- **Beleuchtete 3D-Wolken.** In 26.x baut Iris die Wolken prozedural, Vallet nutzt die echten Normalen.
- **Echte Schatten ab Profil „M1 Pro“ (Medium), die mit jedem Profil besser werden:**
  - Blöcke, Mobs und der Spieler werfen echte Schatten statt des Vanilla-Flecks.
  - 4 Filterstufen: Hart (1 Zugriff), Weich (4), Glatt (8 rotierte Poisson-Zugriffe) und Kontakt (PCSS).
  - PCSS auf Ultra: Schatten sind scharf, wo ein Objekt den Boden berührt, und werden mit dem Abstand weicher, wie bei echtem Sonnenlicht. Vollständig beleuchtete Pixel brechen nach der Blocker-Suche ab und kosten fast nichts.
  - Die Verzerrung wird pro Pixel berechnet, der Normal-Offset-Bias nach Texelgröße. Dadurch gibt es keine Schattenakne und kein Peter-Panning.
  - Nahtloser Übergang zu den kostenlosen Himmelslicht-Schatten.
- **Gerichtetes Himmelslicht:** Die Seite zur Sonne ist heller, und die vier Blockseiten sind unterschiedlich offen. Jede Fläche eines Blocks sieht anders aus, nichts wirkt mehr „von allen Seiten beleuchtet“.
- **Kein Blenden:**
  - Sehr helle Texturen wie Sand, Schnee und Quarz werden auf echte Albedo-Werte gebracht.
  - Die Filmkurve hat eine weiche Schulter für Spitzlichter.
  - Tagsüber ist der Fuß der Kurve weich, damit Schatten Zeichnung behalten.
- **Realistische Sonne:** Sonne und Mond sind standardmäßig 0,4× so groß wie in Vanilla (dort ist die Sonne etwa 30× größer als die echte). Der eckige Vanilla-Halo wird ausgeblendet, die physikalische Aureole des Himmels übernimmt.
- **Sanftes Licht (ab High):**
  - *Sanft:* Fackel-, Himmels- und Schattenkurven werden pro Pixel statt pro Vertex berechnet. Das ergibt runde Lichtkegel statt rautenförmiger und weiche Übergänge, für ~20 Rechenschritte pro Pixel.
  - *Am sanftesten (Ultra):* zusätzlich Multi-Bounce-AO, damit helle Flächen keine schmutzigen Ecken bekommen, weißere Fackelkerne mit bernsteinfarbenem Auslauf und vom Boden zurückgeworfenes Sonnenlicht in den Schattenseiten.
- **Filmkurven:** ACES, Hable oder Soft. Dazu Weißabgleich, Sättigung und Kontrast.
- **Optionales CAS-Schärfen,** kostenlose Vignette.
- **Eigene Nether- und End-Looks.**

## Profile: nach Hardware statt Low/Medium/High
Wähle einfach den Chip, den du hast. Das klassische Rating steht in Klammern dahinter.
Jedes Profil baut auf dem vorherigen auf. **Alle Profile haben denselben abgestimmten Wasser- und Vegetations-Look.**

| Profil | Rating | Typische Hardware | Was dazukommt |
|---|---|---|---|
| **Intel HD 4000** | Hyper Potato | Intel HD 4000/4600/5500, GT 710, Laptops 2012–2015 | Absolutes Minimum: keine Animation, flaches Wasser, keine Wolken |
| **Intel HD 620** | Ultra Potato | Intel HD 520–630, GT 730, Vega 3, Büro-Laptops | Ruhige Wellen, schnelle Wolken |
| **Intel UHD / Vega 6** | Big Potato | Intel UHD 600–770, Vega 6, Chromebooks, Steam Deck (10 W) | Wehende Pflanzen, Wasser-Reflexionen, Randnebel |
| **Iris Xe / Vega 8** | Potato | Intel Iris Xe, Vega 7–11 (Ryzen-APUs), MX 450 | Natürliche Wellen, Wassertiefe, 3D-Wolken, Vignette |
| **Apple M1** *(Standard)* | Low | M1/M2/M3, Radeon 680M/780M, GTX 1050 | Blatt-Transluzenz. Voller Look ohne Schatten-Pass |
| **M1 Pro / GTX 1650** | Medium | M Pro, GTX 1650/1060, RX 580/6500 XT, Arc A380 | Echte Schatten von Blöcken, Mobs und Spieler (1024 px, 64 Blöcke, weich mit 4 Zugriffen), wehende Blätter |
| **RTX 3060** | High | RTX 2060/3060, RX 6600/7600, Arc A750, M Max | 2048 px auf 96 Blöcke (2,4× schärfer), glatter Filter mit 8 Zugriffen, größere Entity-Reichweite, Schärfen. **Sanftes Licht**, Klima **Offensichtlich** (nasser Boden) |
| **RTX 4070+** | Ultra | RTX 4070 und höher, RX 7800 XT und höher | 3072 px auf 128 Blöcke, PCSS-Kontaktschatten, Entity-Schatten bis ~77 Blöcke. **Sanftestes Licht**, Klima **Maximal** (Pfützen, Regentropfen, Sturmböen) |

## Installation
1. Installiere Minecraft **26.3** mit **Iris** (Fabric oder NeoForge).
2. Packe den Ordner `shaders/` als ZIP, zum Beispiel `Vallet.zip`, sodass `shaders/` in der ZIP auf oberster Ebene liegt. Lege die ZIP in `.minecraft/shaderpacks/`.
3. Öffne *Optionen → Grafik → Shader-Pakete → Vallet*. Wähle unter **Profil** deinen Chip.

## Aufbau
```
shaders/
├─ shaders.properties   Profile, Menü und Custom Uniforms (CPU-Seite der Beleuchtung)
├─ block.properties     Materialien: Pflanzen, Blätter, Wasser, Lichtquellen, Glas
├─ lib/                 settings, common (Filmkurve, Himmel), light, fog, shadow, wind
├─ program/             die eigentlichen Shader: lit, water, sky, skytex, clouds, unlit, shadow, final
├─ gbuffers_*.?sh       dünne Wrapper (Overworld und Mod-Dimensionen)
├─ world-1/  world1/    dieselben Wrapper für Nether und End (Defines zur Compile-Zeit)
└─ lang/                Deutsch und Englisch
```
Alle 1320 Shader-Stufen (3 Dimensionen × 12 Optionssätze, darunter jedes Schattenprofil, jede Klima-Stufe und jede Lichtqualität) kompilieren und linken fehlerfrei mit `glslangValidator`, getestet mit simulierten Iris-Makros.
Prüfen lässt sich das selbst mit `python3 tools/validate.py`. Das Skript kontrolliert außerdem, dass jedes Profil nur gültige Werte nutzt.
