#!/usr/bin/env python3
"""Render still Starlane wallpapers (1080p, 1440p, 4K) for every colour scheme.

Uses the real wallpaper shaders through build/render_still.qml, so the stills
match the animated wallpaper exactly. Needs a running Wayland/X11 session
(a small window flashes briefly per render) and the qml runtime (qt6-declarative).

Output: stills/com.starlane.still.<palette>/  — a Plasma image-wallpaper package
        contents/images/<W>x<H>.jpg (Plasma picks the best size per screen)
        contents/screenshot.jpg
"""
import json
import os
import shutil
import subprocess
import sys
import tempfile

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE)
from gen_variants import PALETTES  # noqa: E402

SCENE = os.path.join(ROOT, "wallpaper", "com.starlane.space", "contents", "ui")
QML = shutil.which("qml6") or "/usr/lib/qt6/bin/qml"
SIZES = [(1920, 1080), (2560, 1440), (3840, 2160)]


def hexc(rgb):
    return "#%02x%02x%02x" % rgb


def still_id(pid):
    return "com.starlane.still." + (pid[len("Starlane"):].lower() or "starlane")


def render(pid, w, h, out):
    name, pri, sec, ter, _bg = PALETTES[pid]
    env = dict(os.environ)
    env.pop("QT_QPA_PLATFORM", None)  # offscreen renders black; needs the real session
    for attempt in range(3):
        subprocess.run([QML, os.path.join(HERE, "render_still.qml"), "--", SCENE, out,
                        str(w), str(h), hexc(pri), hexc(sec), hexc(ter)],
                       env=env, check=False, timeout=60,
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        if os.path.exists(out) and os.path.getsize(out) > 100_000:
            return
    sys.exit(f"render failed: {pid} {w}x{h}")


def main():
    only = sys.argv[1:]
    tmp = tempfile.mkdtemp(prefix="starlane-stills-")
    for pid, (name, *_rest) in PALETTES.items():
        if only and pid not in only:
            continue
        pkg = os.path.join(ROOT, "stills", still_id(pid))
        img_dir = os.path.join(pkg, "contents", "images")
        shutil.rmtree(pkg, ignore_errors=True)
        os.makedirs(img_dir)
        for w, h in SIZES:
            png = os.path.join(tmp, f"{pid}-{w}x{h}.png")
            render(pid, w, h, png)
            im = Image.open(png).convert("RGB")
            assert im.size == (w, h), im.size
            im.save(os.path.join(img_dir, f"{w}x{h}.jpg"), quality=93, subsampling=0, optimize=True)
            if (w, h) == SIZES[0]:
                im.resize((480, 270), Image.LANCZOS).save(
                    os.path.join(pkg, "contents", "screenshot.jpg"), quality=90)
            print(f"{name:20s} {w}x{h}")
        with open(os.path.join(pkg, "metadata.json"), "w") as f:
            json.dump({"KPlugin": {"Id": still_id(pid), "Name": f"{name} (still)",
                                   "Authors": [{"Name": "Starlane"}], "License": "GPL-3.0+"}},
                      f, indent=4)
    shutil.rmtree(tmp, ignore_errors=True)


if __name__ == "__main__":
    main()
