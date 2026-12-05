#!/usr/bin/env python3
"""Generate the Plymouth boot-splash artwork at 1x and 2x, plus the backdrops
for Plymouth and the Limine boot menu, from the rendered stills.

The splash script (plymouth/starlane/starlane.script) picks the 1x or 2x set
from the screen height and scales it, so the splash keeps the same proportions
at 1080p, 1440p and 4K.  Boot splash and boot menu use the teal palette.
"""
import math
import os
import subprocess

import cairo
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
PLY = os.path.join(ROOT, "plymouth", "starlane")
STILL = os.path.join(ROOT, "stills", "com.starlane.still.starlane", "contents", "images")

TEAL = (0x4f / 255, 0xc3 / 255, 0xd0 / 255)
AMBER = (0xf0 / 255, 0xa6 / 255, 0x4a / 255)
TEXT = (0xdf, 0xe9, 0xf3)


def surface(w, h):
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, int(w), int(h))
    return s, cairo.Context(s)


def save(s, name, k):
    s.write_to_png(os.path.join(PLY, name if k == 1 else name.replace(".png", "@2x.png")))


def ring(k):
    n = 210 * k
    s, c = surface(n, n)
    c.translate(n / 2, n / 2)
    c.set_line_cap(cairo.LINE_CAP_ROUND)
    r = 100 * k
    c.set_line_width(2 * k)
    c.set_source_rgba(*AMBER, 0.95)
    c.arc(0, 0, r, math.radians(195), math.radians(240))
    c.stroke()
    c.set_source_rgba(*TEAL, 0.95)
    c.arc(0, 0, r, math.radians(20), math.radians(85))
    c.stroke()
    c.set_source_rgba(*TEAL, 0.25)
    c.set_line_width(1 * k)
    c.arc(0, 0, r + 4 * k, math.radians(100), math.radians(170))
    c.stroke()
    save(s, "ring.png", k)


def rect_asset(name, w, h, k, fill, stroke=None):
    s, c = surface(w * k, h * k)
    c.rectangle(0, 0, w * k, h * k)
    c.set_source_rgba(*fill)
    c.fill()
    if stroke:
        c.set_line_width(1 * k)
        c.rectangle(0.5 * k, 0.5 * k, w * k - k, h * k - k)
        c.set_source_rgba(*stroke)
        c.stroke()
    save(s, name, k)


def bullet(k):
    n = 12 * k
    s, c = surface(n, n)
    c.move_to(n / 2, 1 * k); c.line_to(n - 1 * k, n / 2); c.line_to(n / 2, n - 1 * k); c.line_to(1 * k, n / 2)
    c.close_path()
    c.set_source_rgba(*TEAL, 1)
    c.fill()
    save(s, "bullet.png", k)


def title(k):
    font_path = os.path.join(ROOT, "fonts", "Orbitron-Variable.ttf")
    size = 34 * k
    font = ImageFont.truetype(font_path, size)
    try:
        font.set_variation_by_name("SemiBold")
    except Exception:
        pass
    text = "STARLANE"
    spacing = 17 * k
    widths = [font.getlength(ch) for ch in text]
    w = int(sum(widths) + spacing * (len(text) - 1)) + 4 * k
    h = 50 * k
    im = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(im)
    x = 2 * k
    for ch, cw in zip(text, widths):
        d.text((x, h / 2), ch, font=font, fill=(*TEXT, 255), anchor="lm")
        x += cw + spacing
    im.save(os.path.join(PLY, "title.png" if k == 1 else "title@2x.png"))


def emblem(k):
    out = os.path.join(PLY, "emblem.png" if k == 1 else "emblem@2x.png")
    subprocess.run(["rsvg-convert", "-w", str(170 * k), "-h", str(170 * k),
                    os.path.join(ROOT, "sddm", "starlane", "emblem.svg"), "-o", out], check=True)


def main():
    for k in (1, 2):
        emblem(k)
        ring(k)
        title(k)
        bullet(k)
        rect_asset("seg_on.png", 12, 4, k, (*TEAL, 1))
        rect_asset("seg_off.png", 12, 4, k, (0.11, 0.17, 0.23, 1))
        rect_asset("entry.png", 360, 44, k, (0.02, 0.04, 0.08, 0.85))
        rect_asset("entry_frame.png", 362, 46, k, (0, 0, 0, 0), (*TEAL, 0.35))
    # backdrops: Plymouth loads PNG into the initramfs, so 1440p keeps it small;
    # Limine stretches a JPEG, so it gets the full 4K render
    Image.open(os.path.join(STILL, "2560x1440.jpg")).convert("RGB").save(
        os.path.join(PLY, "backdrop.png"), optimize=True)
    Image.open(os.path.join(STILL, "3840x2160.jpg")).save(
        os.path.join(ROOT, "limine", "starlane-boot.jpg"), quality=92)
    print("boot assets written")


if __name__ == "__main__":
    main()
