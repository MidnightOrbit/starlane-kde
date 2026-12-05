#!/usr/bin/env python3
"""Copy kwin/shader-src/starlane.frag into every Starlane KWin effect package,
as a GLES 3 variant (starlane_es.frag) and a desktop GL variant (starlane_core.frag).
KWin uses one or the other depending on the driver; the effects try ES first."""
import glob
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
src = open(os.path.join(ROOT, "kwin", "shader-src", "starlane.frag")).read()
variants = {
    "starlane_es.frag": "#version 300 es\nprecision highp float;\nprecision highp int;\n\n",
    "starlane_core.frag": "#version 140\n\n",
}
for pkg in sorted(glob.glob(os.path.join(ROOT, "kwin", "effects", "starlane*"))):
    d = os.path.join(pkg, "contents", "shaders")
    os.makedirs(d, exist_ok=True)
    for name, head in variants.items():
        with open(os.path.join(d, name), "w") as f:
            f.write(head + src)
    print(os.path.basename(pkg))
