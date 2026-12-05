#!/usr/bin/env python3
"""Generate one Plasma Global Theme per Starlane colour scheme.

  lookandfeel/com.starlane.desktop            Starlane (teal) — also holds the splash screen
  lookandfeel/com.starlane.<palette>.desktop  the other palettes (share that splash)

Picking any of them in System Settings > Global Theme restores the whole look
in that palette. Previews come from the rendered stills (build/render_stills.py)
with a sketch of the Starlane panels and a window drawn on top.
"""
import json
import os
import sys

from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE)
from gen_variants import PALETTES, TEXT  # noqa: E402
from render_stills import still_id  # noqa: E402

MAIN = "com.starlane.desktop"


def lnf_id(pid):
    return MAIN if pid == "Starlane" else f"com.starlane.{pid[len('Starlane'):].lower()}.desktop"


def defaults(pid):
    # [Icons] Theme is rewritten by install.sh to an icon theme that exists on the machine
    return f"""[kdeglobals][KDE]
widgetStyle=Breeze

[kdeglobals][General]
ColorScheme={pid}

[kdeglobals][Icons]
Theme=breeze-dark

[plasmarc][Theme]
name=starlane

[kcminputrc][Mouse]
cursorTheme=breeze_cursors

[kwinrc][org.kde.kdecoration2]
library=org.kde.breeze
theme=Breeze

[ksplashrc][KSplash]
Theme={MAIN}
"""


def rgba(rgb, a):
    return (*rgb, int(a * 255))


def preview(pid):
    """1920x1080 still + a sketch of the top island, dock and a HUD window."""
    _name, pri, sec, _ter, bg = PALETTES[pid]
    base = Image.open(os.path.join(ROOT, "stills", still_id(pid), "contents", "images",
                                   "1920x1080.jpg")).convert("RGBA")
    W, H = base.size
    over = Image.new("RGBA", base.size)
    d = ImageDraw.Draw(over)

    def glass(box, r, outline_a=0.55, fill_a=0.78):
        d.rounded_rectangle(box, r, fill=rgba(bg, fill_a), outline=rgba(pri, outline_a), width=2)

    # window (with a soft shadow)
    win = (300, 200, 1180, 800)
    sh = Image.new("RGBA", base.size)
    ImageDraw.Draw(sh).rounded_rectangle((win[0] + 10, win[1] + 24, win[2] + 10, win[3] + 30), 14,
                                         fill=(0, 0, 0, 170))
    over.alpha_composite(sh.filter(ImageFilter.GaussianBlur(28)))
    glass(win, 12, 0.45, 0.88)
    d.rectangle((win[0] + 2, win[1] + 2, win[2] - 2, win[1] + 46), fill=rgba(bg, 0.6))
    d.line((win[0] + 2, win[1] + 47, win[2] - 2, win[1] + 47), fill=rgba(pri, 0.35), width=1)
    for i, c in enumerate([pri, sec, (224, 103, 95)]):
        cx = win[2] - 30 - i * 30
        d.ellipse((cx - 7, win[1] + 17, cx + 7, win[1] + 31), outline=rgba(c, 0.9), width=2)
    d.rounded_rectangle((win[0] + 24, win[1] + 16, win[0] + 220, win[1] + 30), 4, fill=rgba(TEXT, 0.55))
    # sidebar + content lines
    d.rectangle((win[0] + 2, win[1] + 48, win[0] + 220, win[3] - 2), fill=rgba(bg, 0.45))
    for i in range(7):
        y = win[1] + 80 + i * 44
        if i == 1:
            d.rounded_rectangle((win[0] + 12, y - 12, win[0] + 208, y + 22), 6, fill=rgba(pri, 0.32))
        d.rounded_rectangle((win[0] + 30, y, win[0] + 160 - (i * 13) % 50, y + 10), 4, fill=rgba(TEXT, 0.45))
    for i in range(9):
        y = win[1] + 90 + i * 52
        right = win[2] - 60 - (i * 97) % 260
        if i >= 6:  # leave room for the gauge
            right = min(right, win[2] - 270)
        d.rounded_rectangle((win[0] + 260, y, right, y + 12), 5,
                            fill=rgba(TEXT, 0.30 if i % 3 else 0.55))
    # a gauge, HUD-style
    gx, gy = win[2] - 150, win[3] - 140
    d.arc((gx - 80, gy - 80, gx + 80, gy + 80), 135, 405, fill=rgba(pri, 0.25), width=10)
    d.arc((gx - 80, gy - 80, gx + 80, gy + 80), 135, 330, fill=rgba(pri, 0.95), width=10)

    # top command island
    glass((W // 2 - 520, 10, W // 2 + 520, 54), 14)
    d.ellipse((W // 2 - 500, 20, W // 2 - 476, 44), outline=rgba(pri, 0.95), width=3)
    d.rounded_rectangle((W // 2 - 60, 24, W // 2 + 60, 40), 5, fill=rgba(TEXT, 0.75))
    for i in range(3):
        x = W // 2 + 150 + i * 70
        d.rounded_rectangle((x, 26, x + 50, 38), 4, outline=rgba(pri if i else sec, 0.9), width=2)
    for i in range(4):
        x = W // 2 + 400 + i * 28
        d.ellipse((x, 24, x + 16, 40), fill=rgba(TEXT, 0.55))

    # dock
    n = 7
    dw = n * 78 + 30
    glass((W // 2 - dw // 2, H - 92, W // 2 + dw // 2, H - 18), 18)
    for i in range(n):
        x = W // 2 - dw // 2 + 24 + i * 78
        c = [pri, sec, TEXT][i % 3]
        d.rounded_rectangle((x, H - 80, x + 52, H - 30), 12, fill=rgba(c, 0.55), outline=rgba(c, 0.95), width=2)
    d.line((W // 2 - dw // 2 + 24 + 78 + 16, H - 24, W // 2 - dw // 2 + 24 + 78 + 36, H - 24),
           fill=rgba(pri, 1.0), width=3)

    base.alpha_composite(over)
    return base.convert("RGB")


def main():
    for pid, (name, pri, *_rest) in PALETTES.items():
        lid = lnf_id(pid)
        pkg = os.path.join(ROOT, "lookandfeel", lid)
        os.makedirs(os.path.join(pkg, "contents", "previews"), exist_ok=True)
        with open(os.path.join(pkg, "metadata.json"), "w") as f:
            json.dump({
                "KPackageStructure": "Plasma/LookAndFeel",
                "KPlugin": {
                    "Authors": [{"Name": "Starlane"}],
                    "Category": "",
                    "Description": f"Deep-space HUD theme — {name} palette. Animated space wallpaper, "
                                   "HUD panels and telemetry widgets.",
                    "Id": lid,
                    "License": "GPL-3.0+",
                    "Name": name,
                    "Version": "1.1",
                },
                "X-Plasma-APIVersion": "2",
            }, f, indent=4)
        with open(os.path.join(pkg, "contents", "defaults"), "w") as f:
            f.write(defaults(pid))
        full = preview(pid)
        full.save(os.path.join(pkg, "contents", "previews", "fullscreenpreview.jpg"), quality=90)
        full.resize((600, 337), Image.LANCZOS).save(os.path.join(pkg, "contents", "previews", "preview.png"))
        print(lid)


if __name__ == "__main__":
    main()
