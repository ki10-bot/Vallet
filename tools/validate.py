#!/usr/bin/env python3
"""
Vallet - offline shader validator.

Compiles + links every program of every dimension with glslangValidator in
several option combinations (all profiles + edge cases), and checks that the
profiles only use allowed option values and that the settings.glsl defaults
equal profile APPLE_M1.

    npm install glslang-validator-prebuilt-predownloaded   (once, anywhere)
    GLSLANG=/path/to/glslangValidator python3 tools/validate.py
"""
import os, re, sys, subprocess, tempfile, itertools

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "shaders")
ROOT = os.path.normpath(ROOT)
GLSLANG = os.environ.get("GLSLANG",
    "/tmp/glsl/node_modules/glslang-validator-prebuilt-predownloaded/bin/glslangValidator.linux")

# Iris injects these; stub them for offline compilation.
INJECT = """#define MC_VERSION 260300
#define IRIS_INLINE_GLINT
bool mc_hasGlint() { return false; }
vec3 mc_sampleGlint() { return vec3(0.0); }
"""

VARIANTS = {
    "default":  [],
    "medium":   ["SHADOWS", "SHADOW_ENTITIES", "SHADOW_FILTER 1", "WAVING 2"],
    "high":     ["SHADOWS", "SHADOW_FILTER 2", "SHARPEN", "WATER_STYLE 2"],
    "ultra":    ["SHADOWS", "SHADOW_FILTER 3", "SHARPEN"],
    "hard":     ["SHADOWS", "SHADOW_FILTER 0", "TONEMAP 1", "WAVING 2", "WATER_WAVES 1", "WATER_STYLE 0",
                 "BLOCKLIGHT_TEMP 2200", "WHITE_BALANCE -2", "PLANT_SHADING 0"],
    "climate0": ["CLIMATE 0", "LIGHT_QUALITY 1"],
    "high2":    ["CLIMATE 2", "LIGHT_QUALITY 1", "SHADOWS", "SHADOW_FILTER 2", "SHADOW_ENTITIES"],
    "ultra3":   ["CLIMATE 3", "LIGHT_QUALITY 2", "SHADOWS", "SHADOW_FILTER 3", "SHADOW_ENTITIES", "SHARPEN"],
    "ultra3ns": ["CLIMATE 3", "LIGHT_QUALITY 2", "WATER_WAVES 0", "TONEMAP 1"],
    "custom":   ["CLIMATE 4", "PUDDLES", "RAIN_RIPPLES", "!WEATHER_PARTICLES", "SANDSTORM 3", "SNOWSTORM 1", "LIGHT_QUALITY 2"],
    "custom2":  ["CLIMATE 4", "!WET_SURFACES", "PUDDLES", "SANDSTORM 0", "SNOWSTORM 0", "STORM_DARKNESS 0.0"],
    "min":      ["!WATER_REFLECTIONS", "!WATER_DEPTH_FOG", "!WET_SURFACES", "!FOLIAGE_SSS", "!VIGNETTE",
                 "!BORDER_FOG", "!HAND_LIGHT", "WAVING 0", "WATER_WAVES 0", "TONEMAP 2", "PLANT_SHADING 0"],
}

def resolve(path, seen):
    out = []
    for line in open(path, encoding="utf-8"):
        m = re.match(r'\s*#include\s+"([^"]+)"', line)
        if m:
            inc = m.group(1)
            p = os.path.join(ROOT, inc.lstrip("/")) if inc.startswith("/") else os.path.join(os.path.dirname(path), inc)
            if p not in seen:
                seen.add(p)
                out.append(resolve(p, seen))
            continue
        out.append(line)
    return "".join(out)

def apply_variant(src, opts):
    for o in opts:
        neg = o.startswith("!")
        name = o.lstrip("!").split()[0]
        if neg:
            src = re.sub(r'(?m)^#define\s+%s\b' % name, "//#define %s" % name, src)
        elif " " in o:
            val = o.split(None, 1)[1]
            src = re.sub(r'(?m)^#define\s+%s\s+\S+' % name, "#define %s %s" % (name, val), src)
        else:
            src = re.sub(r'(?m)^//\s*#define\s+%s\b' % name, "#define %s" % name, src)
    return src

def build(path, opts):
    src = resolve(path, set())
    src = apply_variant(src, opts)
    lines = src.split("\n")
    assert lines[0].startswith("#version"), path
    return lines[0] + "\n" + INJECT + "\n".join(lines[1:])

def compile_all():
    compiled = linked = 0
    errors = []
    tmp = tempfile.mkdtemp()
    dims = ["", "world-1", "world1"]
    for dim in dims:
        d = os.path.join(ROOT, dim)
        for f in sorted(os.listdir(d)):
            if not f.endswith(".vsh"):
                continue
            base = f[:-4]
            for vname, opts in VARIANTS.items():
                vs = build(os.path.join(d, base + ".vsh"), opts)
                fs = build(os.path.join(d, base + ".fsh"), opts)
                pv = os.path.join(tmp, "s.vert"); pf = os.path.join(tmp, "s.frag")
                open(pv, "w").write(vs); open(pf, "w").write(fs)
                for p in (pv, pf):
                    r = subprocess.run([GLSLANG, p], capture_output=True, text=True)
                    compiled += 1
                    if r.returncode:
                        errors.append(f"[{dim or 'overworld'}/{base}/{vname}] {os.path.basename(p)}\n{r.stdout[-1500:]}")
                r = subprocess.run([GLSLANG, "-l", pv, pf], capture_output=True, text=True)
                linked += 1
                if r.returncode:
                    errors.append(f"[{dim or 'overworld'}/{base}/{vname}] LINK\n{r.stdout[-1500:]}")
    return compiled, linked, errors

def check_profiles():
    errs = []
    settings = open(os.path.join(ROOT, "lib", "settings.glsl"), encoding="utf-8").read()
    opts = {}   # name -> (default, allowed list or None, is_bool)
    for m in re.finditer(r'(?m)^(//)?\s*#define\s+(\w+)(?:[ \t]+(?!//)(\S+))?[ \t]*(?://\s*(\[[^\]]*\]))?', settings):
        off, name, val, allowed = m.groups()
        if val is None:
            opts[name] = (off is None, None, True)
        else:
            opts[name] = (val, allowed[1:-1].split() if allowed else None, False)
    for m in re.finditer(r'(?m)^const\s+\w+\s+(\w+)\s*=\s*([^;]+);\s*//\s*(\[[^\]]*\])?', settings):
        name, val, allowed = m.groups()
        opts[name] = (val.strip(), allowed[1:-1].split() if allowed else None, False)

    props = open(os.path.join(ROOT, "shaders.properties"), encoding="utf-8").read().replace("\\\n", " ")
    profiles = {}
    for m in re.finditer(r'(?m)^profile\.(\w+)\s*=\s*(.*)$', props):
        profiles[m.group(1)] = m.group(2).split()

    def expand(name, stack=()):
        res = {}
        for tok in profiles[name]:
            if tok.startswith("profile."):
                res.update(expand(tok[8:], stack + (name,)))
            elif tok.startswith("!"):
                res[tok[1:]] = False
            elif "=" in tok:
                k, v = tok.split("=", 1); res[k] = v
            else:
                res[tok] = True
        return res

    for p in profiles:
        for k, v in expand(p).items():
            if k not in opts:
                errs.append(f"profile {p}: unknown option {k}"); continue
            d, allowed, is_bool = opts[k]
            if is_bool != isinstance(v, bool):
                errs.append(f"profile {p}: type mismatch for {k}")
            elif allowed and not is_bool and v not in allowed:
                errs.append(f"profile {p}: {k}={v} not in {allowed}")
    if "APPLE_M1" in profiles:
        for k, v in expand("APPLE_M1").items():
            if k in opts and str(opts[k][0]) != str(v):
                errs.append(f"APPLE_M1: {k}={v} but settings default is {opts[k][0]}")
    for p in profiles:
        for lang in ("en_US", "de_DE"):
            if f"profile.{p}=" not in open(os.path.join(ROOT, "lang", lang + ".lang"), encoding="utf-8").read():
                errs.append(f"{lang}: missing name for profile {p}")
    return errs

if __name__ == "__main__":
    perr = check_profiles()
    for e in perr: print("PROFILE:", e)
    print(f"profiles: {len(perr)} errors")
    c, l, errs = compile_all()
    for e in errs[:20]: print(e)
    print(f"{c} compiled, {l} linked, {len(errs)} errors")
    print("ALL OK" if not errs and not perr else "FAILED")
    sys.exit(1 if errs or perr else 0)
