#!/usr/bin/env python3
"""Generate Starlane colour-scheme variants (KDE .colors + Konsole .colorscheme).

Every visual part of Starlane (panels, widgets, wallpaper nebula/planet,
lock screen) reads its accent colours from the active KDE colour scheme:
  DecorationFocus  -> primary accent   (HUD lines, gauges, nebula main hue)
  ForegroundNeutral-> secondary accent (amber highlights, nebula core)
  ForegroundVisited-> tertiary accent  (nebula violet wisps)
"""
import json
import os
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))

PALETTES = {
    #  id                 name                 primary          secondary        tertiary         base bg (window)
    "Starlane":        ("Starlane",         (79, 195, 208),  (240, 166, 74),  (165, 139, 224), (13, 20, 34)),
    "StarlaneMidnight":("Starlane Midnight",(164, 124, 255), (255, 118, 196), (92, 136, 255),  (13, 10, 30)),
    "StarlaneSolar":   ("Starlane Solar",   (240, 166, 74),  (95, 211, 223),  (224, 120, 96),  (20, 18, 27)),
    "StarlaneCrimson": ("Starlane Crimson", (226, 94, 96),   (240, 178, 102), (186, 112, 206), (21, 13, 20)),
    "StarlaneEmerald": ("Starlane Emerald", (96, 212, 150),  (230, 200, 96),  (104, 180, 232), (11, 21, 24)),
    "StarlaneGlacier": ("Starlane Glacier", (150, 200, 255), (255, 200, 140), (180, 168, 250), (11, 17, 29)),
}

TEXT = (207, 222, 234)
DIM = (125, 144, 166)
NEG = (224, 103, 95)
POS = (95, 207, 149)


def c(rgb):
    return ",".join(str(max(0, min(255, int(round(v))))) for v in rgb)


def mix(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def scale(a, k):
    return tuple(v * k for v in a)


def shade(bg, k):
    """lighten (k>0) or darken (k<0) a background"""
    return mix(bg, (255, 255, 255), k) if k > 0 else scale(bg, 1 + k)


def colors_file(name, pri, sec, ter, bg):
    hover = mix(pri, (255, 255, 255), 0.15)
    link = mix(pri, (120, 200, 255), 0.35)
    text = mix(TEXT, pri, 0.08)
    dim = mix(DIM, pri, 0.10)
    neutral = sec if sec != pri else (240, 166, 74)
    window, view = bg, shade(bg, -0.22)
    button, header = shade(bg, 0.045), shade(bg, -0.14)
    sel = scale(pri, 0.55)

    def group(bgn, bga, fg=text, inactive=dim):
        return (f"BackgroundAlternate={c(bga)}\nBackgroundNormal={c(bgn)}\n"
                f"DecorationFocus={c(pri)}\nDecorationHover={c(hover)}\n"
                f"ForegroundActive={c(hover)}\nForegroundInactive={c(inactive)}\n"
                f"ForegroundLink={c(link)}\nForegroundNegative={c(NEG)}\n"
                f"ForegroundNeutral={c(neutral)}\nForegroundNormal={c(fg)}\n"
                f"ForegroundPositive={c(POS)}\nForegroundVisited={c(ter)}\n")

    return f"""[ColorEffects:Disabled]
Color={c(window)}
ColorAmount=0
ColorEffect=0
ContrastAmount=0.55
ContrastEffect=1
IntensityAmount=0.1
IntensityEffect=2

[ColorEffects:Inactive]
ChangeSelectionColor=true
Color={c(window)}
ColorAmount=0.025
ColorEffect=2
ContrastAmount=0.1
ContrastEffect=2
Enable=false
IntensityAmount=0
IntensityEffect=0

[Colors:Button]
{group(button, shade(bg, 0.09))}
[Colors:Complementary]
{group(shade(bg, -0.3), shade(bg, -0.15))}
[Colors:Header]
{group(header, shade(bg, -0.05))}
[Colors:Header][Inactive]
{group(window, window, mix(text, dim, 0.4))}
[Colors:Selection]
BackgroundAlternate={c(scale(pri, 0.48))}
BackgroundNormal={c(sel)}
DecorationFocus={c(pri)}
DecorationHover={c(hover)}
ForegroundActive=232,248,252
ForegroundInactive=200,215,225
ForegroundLink=232,248,252
ForegroundNegative=255,170,160
ForegroundNeutral=255,215,160
ForegroundNormal=245,250,252
ForegroundPositive=180,255,210
ForegroundVisited=220,210,250

[Colors:Tooltip]
{group(shade(bg, -0.08), shade(bg, -0.02))}
[Colors:View]
{group(view, shade(bg, -0.12))}
[Colors:Window]
{group(window, shade(bg, 0.06))}
[General]
ColorScheme={name.replace(' ', '')}
Name={name}
shadeSortColumn=true

[KDE]
contrast=4

[WM]
activeBackground={c(header)}
activeBlend={c(text)}
activeForeground={c(text)}
inactiveBackground={c(window)}
inactiveBlend={c(dim)}
inactiveForeground={c(dim)}
"""


def konsole_file(name, pri, sec, ter, bg):
    bgk = shade(bg, -0.38)
    cols = {
        "Background": bgk, "BackgroundIntense": bg, "BackgroundFaint": bgk,
        "Foreground": TEXT, "ForegroundIntense": (240, 248, 252), "ForegroundFaint": DIM,
        "Color0": shade(bg, 0.05), "Color0Intense": (58, 74, 96), "Color0Faint": bgk,
        "Color1": NEG, "Color1Intense": (255, 138, 128), "Color1Faint": scale(NEG, 0.65),
        "Color2": POS, "Color2Intense": (143, 240, 184), "Color2Faint": scale(POS, 0.65),
        "Color3": (240, 166, 74), "Color3Intense": (255, 198, 119), "Color3Faint": (160, 110, 50),
        "Color4": (90, 150, 230), "Color4Intense": (130, 185, 250), "Color4Faint": (60, 100, 150),
        "Color5": ter, "Color5Intense": mix(ter, (255, 255, 255), 0.3), "Color5Faint": scale(ter, 0.65),
        "Color6": pri, "Color6Intense": mix(pri, (255, 255, 255), 0.35), "Color6Faint": scale(pri, 0.65),
        "Color7": TEXT, "Color7Intense": (255, 255, 255), "Color7Faint": DIM,
    }
    out = [f"[{k}]\nColor={c(v)}\n" for k, v in cols.items()]
    out.append(f"[General]\nBlur=true\nColorRandomization=false\nDescription={name}\nOpacity=0.9\nWallpaper=\n")
    return "\n".join(out)


def main():
    os.makedirs(os.path.join(ROOT, "colors"), exist_ok=True)
    os.makedirs(os.path.join(ROOT, "konsole"), exist_ok=True)
    meta = []
    for pid, (name, pri, sec, ter, bg) in PALETTES.items():
        with open(os.path.join(ROOT, "colors", f"{pid}.colors"), "w") as fh:
            fh.write(colors_file(name, pri, sec, ter, bg))
        with open(os.path.join(ROOT, "konsole", f"{pid}.colorscheme"), "w") as fh:
            fh.write(konsole_file(name, pri, sec, ter, bg))
        meta.append({"id": pid, "name": name.replace("Starlane ", "") if pid != "Starlane" else "Starlane",
                     "primary": "#%02x%02x%02x" % pri, "secondary": "#%02x%02x%02x" % sec,
                     "tertiary": "#%02x%02x%02x" % ter, "background": "#%02x%02x%02x" % bg})
    with open(os.path.join(ROOT, "plasmoids", "com.starlane.control", "contents", "ui", "palettes.js"), "w") as fh:
        fh.write(".pragma library\n// generated by build/gen_variants.py\nvar palettes = " + json.dumps(meta, indent=2) + ";\n")
    print("generated", len(PALETTES), "palettes")


if __name__ == "__main__":
    sys.exit(main())
