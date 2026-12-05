#!/usr/bin/env python3
"""Generate Starlane Plasma theme frame SVGs (HUD glass with chamfered corners).

Each frame is a 9-slice FrameSvg with:
  topleft/top/topright/left/center/right/bottomleft/bottom/bottomright
  mask-*    (blur region, same shape)
  shadow-*  (soft outer shadow)
  hint-*-margin (content padding)
"""
import gzip
import os
import sys

OUT = sys.argv[1] if len(sys.argv) > 1 else "."

ACCENT = "#5fd3df"
EDGE = "#5fd3df"


def frame_svg(c, k, fill, fill_op, edge_op, accent_op, margin, shadow=20, shadow_op=0.45,
              top_glow=True):
    """c: slice size, k: chamfer size (top-left & bottom-right corners)."""
    parts = []
    inv = 'fill="#000" fill-opacity="0.001"'  # invisible bbox rect

    def bbox(x, y, w, h):
        return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" {inv}/>'

    # colours come from the active KDE colour scheme via Plasma's stylesheet classes
    F = f'class="ColorScheme-Background" style="fill:currentColor" fill-opacity="{fill_op}"'
    S = f'class="ColorScheme-ButtonFocus" style="fill:none;stroke:currentColor" stroke-opacity="{edge_op}" stroke-width="1"'
    E = f'class="ColorScheme-ButtonFocus" style="fill:currentColor" fill-opacity="{edge_op}"'
    A = f'class="ColorScheme-ButtonFocus" style="fill:none;stroke:currentColor" stroke-opacity="{accent_op}" stroke-width="1.5" stroke-linecap="square"'

    ox, oy = 100, 100  # origin of the frame grid (leave room for shadows)

    def g(id_, body, x, y, w, h, fillbody=True):
        parts.append(f'<g id="{id_}">{bbox(x, y, w, h)}{body}</g>')

    # --- frame pieces --------------------------------------------------------
    x0, y0 = ox, oy
    # topleft (chamfered)
    x, y = x0, y0
    tl_poly = f"{x+k},{y} {x+c},{y} {x+c},{y+c} {x},{y+c} {x},{y+k}"
    g("topleft",
      f'<polygon points="{tl_poly}" {F}/>'
      f'<polyline points="{x+0.5},{y+c} {x+0.5},{y+k+0.2} {x+k+0.2},{y+0.5} {x+c},{y+0.5}" {S}/>'
      f'<polyline points="{x+0.75},{y+c-1} {x+0.75},{y+k+0.3} {x+k+0.3},{y+0.75} {x+c-1},{y+0.75}" {A}/>',
      x, y, c, c)
    # top
    x, y = x0 + c, y0
    glow = ""
    g("top", f'<rect x="{x}" y="{y}" width="{c}" height="{c}" {F}/>{glow}'
             f'<rect x="{x}" y="{y}" width="{c}" height="1" {E}/>', x, y, c, c)
    # topright (square)
    x, y = x0 + 2 * c, y0
    g("topright", f'<rect x="{x}" y="{y}" width="{c}" height="{c}" {F}/>'
                  f'<polyline points="{x},{y+0.5} {x+c-0.5},{y+0.5} {x+c-0.5},{y+c}" {S}/>', x, y, c, c)
    # left
    x, y = x0, y0 + c
    g("left", f'<rect x="{x}" y="{y}" width="{c}" height="{c}" {F}/>'
              f'<rect x="{x}" y="{y}" width="1" height="{c}" {E}/>', x, y, c, c)
    # center
    x, y = x0 + c, y0 + c
    g("center", f'<rect x="{x}" y="{y}" width="{c}" height="{c}" {F}/>', x, y, c, c)
    # right
    x, y = x0 + 2 * c, y0 + c
    g("right", f'<rect x="{x}" y="{y}" width="{c}" height="{c}" {F}/>'
               f'<rect x="{x+c-1}" y="{y}" width="1" height="{c}" {E}/>', x, y, c, c)
    # bottomleft (square)
    x, y = x0, y0 + 2 * c
    g("bottomleft", f'<rect x="{x}" y="{y}" width="{c}" height="{c}" {F}/>'
                    f'<polyline points="{x+0.5},{y} {x+0.5},{y+c-0.5} {x+c},{y+c-0.5}" {S}/>', x, y, c, c)
    # bottom
    x, y = x0 + c, y0 + 2 * c
    g("bottom", f'<rect x="{x}" y="{y}" width="{c}" height="{c}" {F}/>'
                f'<rect x="{x}" y="{y+c-1}" width="{c}" height="1" {E}/>', x, y, c, c)
    # bottomright (chamfered)
    x, y = x0 + 2 * c, y0 + 2 * c
    br_poly = f"{x},{y} {x+c},{y} {x+c},{y+c-k} {x+c-k},{y+c} {x},{y+c}"
    g("bottomright",
      f'<polygon points="{br_poly}" {F}/>'
      f'<polyline points="{x+c-0.5},{y} {x+c-0.5},{y+c-k-0.2} {x+c-k-0.2},{y+c-0.5} {x},{y+c-0.5}" {S}/>'
      f'<polyline points="{x+c-0.75},{y+1} {x+c-0.75},{y+c-k-0.3} {x+c-k-0.3},{y+c-0.75} {x+1},{y+c-0.75}" {A}/>',
      x, y, c, c)

    # --- masks (blur-behind region), offset to the right ----------------------
    mx = ox + 4 * c
    M = 'fill="#000000"'
    def mpiece(name, poly_or_rect, x, y):
        parts.append(f'<g id="mask-{name}">{bbox(x, y, c, c)}{poly_or_rect}</g>')
    mpiece("topleft", f'<polygon points="{mx+k},{oy} {mx+c},{oy} {mx+c},{oy+c} {mx},{oy+c} {mx},{oy+k}" {M}/>', mx, oy)
    for name, (i, j) in {"top": (1, 0), "topright": (2, 0), "left": (0, 1), "center": (1, 1),
                         "right": (2, 1), "bottomleft": (0, 2), "bottom": (1, 2)}.items():
        x, y = mx + i * c, oy + j * c
        mpiece(name, f'<rect x="{x}" y="{y}" width="{c}" height="{c}" {M}/>', x, y)
    x, y = mx + 2 * c, oy + 2 * c
    mpiece("bottomright", f'<polygon points="{x},{y} {x+c},{y} {x+c},{y+c-k} {x+c-k},{y+c} {x},{y+c}" {M}/>', x, y)

    # --- shadows --------------------------------------------------------------
    s = shadow
    sx, sy = ox + 8 * c + s, oy + s     # inner corner of the shadow grid
    so = shadow_op
    defs = [
        f'<linearGradient id="topglow" gradientUnits="userSpaceOnUse" x1="0" y1="{oy+1}" x2="0" y2="{oy+c}">'
        f'<stop offset="0" stop-color="{ACCENT}" stop-opacity="0.10"/>'
        f'<stop offset="1" stop-color="{ACCENT}" stop-opacity="0"/></linearGradient>',
    ]
    def radial(id_, cx, cy):
        defs.append(f'<radialGradient id="{id_}" gradientUnits="userSpaceOnUse" cx="{cx}" cy="{cy}" r="{s}">'
                    f'<stop offset="0" stop-color="#000" stop-opacity="{so}"/>'
                    f'<stop offset="0.45" stop-color="#000" stop-opacity="{so*0.35}"/>'
                    f'<stop offset="1" stop-color="#000" stop-opacity="0"/></radialGradient>')
    def linear(id_, x1, y1, x2, y2):
        defs.append(f'<linearGradient id="{id_}" gradientUnits="userSpaceOnUse" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}">'
                    f'<stop offset="0" stop-color="#000" stop-opacity="{so}"/>'
                    f'<stop offset="0.45" stop-color="#000" stop-opacity="{so*0.35}"/>'
                    f'<stop offset="1" stop-color="#000" stop-opacity="0"/></linearGradient>')
    W = c  # edge piece length
    # corners: each s x s, gradient centred on the frame corner
    radial("sg-tl", sx, sy);            parts.append(f'<g id="shadow-topleft">{bbox(sx-s, sy-s, s, s)}<rect x="{sx-s}" y="{sy-s}" width="{s}" height="{s}" fill="url(#sg-tl)"/></g>')
    radial("sg-tr", sx+W, sy);          parts.append(f'<g id="shadow-topright">{bbox(sx+W, sy-s, s, s)}<rect x="{sx+W}" y="{sy-s}" width="{s}" height="{s}" fill="url(#sg-tr)"/></g>')
    radial("sg-bl", sx, sy+W);          parts.append(f'<g id="shadow-bottomleft">{bbox(sx-s, sy+W, s, s)}<rect x="{sx-s}" y="{sy+W}" width="{s}" height="{s}" fill="url(#sg-bl)"/></g>')
    radial("sg-br", sx+W, sy+W);        parts.append(f'<g id="shadow-bottomright">{bbox(sx+W, sy+W, s, s)}<rect x="{sx+W}" y="{sy+W}" width="{s}" height="{s}" fill="url(#sg-br)"/></g>')
    linear("sg-t", 0, sy, 0, sy-s);     parts.append(f'<g id="shadow-top">{bbox(sx, sy-s, W, s)}<rect x="{sx}" y="{sy-s}" width="{W}" height="{s}" fill="url(#sg-t)"/></g>')
    linear("sg-b", 0, sy+W, 0, sy+W+s); parts.append(f'<g id="shadow-bottom">{bbox(sx, sy+W, W, s)}<rect x="{sx}" y="{sy+W}" width="{W}" height="{s}" fill="url(#sg-b)"/></g>')
    linear("sg-l", sx, 0, sx-s, 0);     parts.append(f'<g id="shadow-left">{bbox(sx-s, sy, s, W)}<rect x="{sx-s}" y="{sy}" width="{s}" height="{W}" fill="url(#sg-l)"/></g>')
    linear("sg-r", sx+W, 0, sx+W+s, 0); parts.append(f'<g id="shadow-right">{bbox(sx+W, sy, s, W)}<rect x="{sx+W}" y="{sy}" width="{s}" height="{W}" fill="url(#sg-r)"/></g>')
    parts.append(f'<g id="shadow-center">{bbox(sx, sy, W, W)}</g>')

    # --- hints ------------------------------------------------------------------
    hx, hy = ox, oy + 5 * c
    for side in ("top", "bottom", "left", "right"):
        parts.append(f'<rect id="hint-{side}-margin" x="{hx}" y="{hy}" width="{margin}" height="{margin}" {inv}/>')
        parts.append(f'<rect id="shadow-hint-{side}-margin" x="{hx+40}" y="{hy}" width="{s}" height="{s}" {inv}/>')
        hx += 80

    total_w = ox + 8 * c + 2 * s + W + 400
    total_h = oy + 8 * c + 2 * s + 200
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{total_w}" height="{total_h}" '
            f'viewBox="0 0 {total_w} {total_h}"><defs>'
            f'<style type="text/css" id="current-color-scheme">'
            f'.ColorScheme-Background{{color:#0d1422;}} .ColorScheme-ButtonFocus{{color:{ACCENT};}}'
            f'</style>{"".join(defs)}</defs>{"".join(parts)}</svg>')


def write(path, svg):
    full = os.path.join(OUT, path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    with gzip.open(full, "wb") as fh:
        fh.write(svg.encode())
    print("wrote", full)


BG = "#0a1120"
write("dialogs/background.svgz",
      frame_svg(c=14, k=9, fill=BG, fill_op=0.86, edge_op=0.30, accent_op=0.85, margin=10, shadow=26))
write("widgets/background.svgz",
      frame_svg(c=14, k=9, fill=BG, fill_op=0.62, edge_op=0.26, accent_op=0.80, margin=10, shadow=18, shadow_op=0.3))
write("widgets/panel-background.svgz",
      frame_svg(c=10, k=7, fill=BG, fill_op=0.70, edge_op=0.24, accent_op=0.75, margin=3, shadow=16, shadow_op=0.4,
                top_glow=True))
write("widgets/tooltip.svgz",
      frame_svg(c=10, k=6, fill=BG, fill_op=0.93, edge_op=0.32, accent_op=0.8, margin=7, shadow=16))
