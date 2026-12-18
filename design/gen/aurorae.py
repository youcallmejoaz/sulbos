#!/usr/bin/env python3
"""Generate the SulbOS window decoration (Aurorae SVG theme) from design/tokens.json.

Usage: aurorae.py TOKENS OUTDIR
Writes OUTDIR/sulbos-light and OUTDIR/sulbos-dark (install to /usr/share/aurorae/themes).
All artwork is original and drawn from the tokens: rounded top corners, a soft
shadow made of gradients (no SVG filters, so every renderer draws it the same),
and macOS-style colored circle buttons on the left with symbols on hover.
"""
import json
import sys
from pathlib import Path

P = 30        # shadow padding left, right, bottom
PT = 30       # shadow padding top (same as the sides, so the corners blend without seams)
TITLE = 28    # title bar height


def rgba(hexstr, alpha=None):
    h = hexstr.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) for i in (0, 2, 4))
    a = int(h[6:8], 16) / 255 if len(h) == 8 else 1.0
    if alpha is not None:
        a = alpha
    return f"rgb({r},{g},{b})", round(a, 3)


def svg(w, h, body, defs=""):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" '
            f'width="{w}" height="{h}" viewBox="0 0 {w} {h}"><defs>{defs}</defs>{body}</svg>\n')


def decoration(tok, mode):
    R = tok["radius"]["window"]
    col = tok["color"][mode]
    bg, _ = rgba(col["window_bg"])
    line, line_a = rgba(col["separator"])
    defs, body = [], []
    x0 = 0
    for state, shade in (("", tok["shadow"]["window_active"]), ("-inactive", tok["shadow"]["window_inactive"])):
        a = shade["alpha"]
        pre = f"decoration{state}"
        gid = f"s{state.replace('-', '_')}"
        # gradient stops: dark at the window edge, clear at the padding edge
        stops = (f'<stop offset="0" stop-color="#000" stop-opacity="{a * 0.55:.3f}"/>'
                 f'<stop offset="0.35" stop-color="#000" stop-opacity="{a * 0.22:.3f}"/>'
                 f'<stop offset="1" stop-color="#000" stop-opacity="0"/>')
        topstops = stops
        arc_stops = (f'<stop offset="{R / (R + P):.3f}" stop-color="#000" stop-opacity="{a * 0.55:.3f}"/>'
                     f'<stop offset="{(R + 0.35 * P) / (R + P):.3f}" stop-color="#000" stop-opacity="{a * 0.22:.3f}"/>'
                     f'<stop offset="1" stop-color="#000" stop-opacity="0"/>')
        cw = P + R            # corner width
        th = PT + R           # top corner height
        bh = P + 2            # bottom corner height
        # Each element sits in its own column of the sheet so ids never overlap.
        def el(name, x, y, w, h, inner):
            body.append(f'<g id="{pre}-{name}"><rect x="{x}" y="{y}" width="{w}" height="{h}" fill="none" opacity="0"/>{inner}</g>')

        y = 0
        X = x0
        # top-left: radial shadow around the rounded corner, then the corner itself
        defs.append(f'<radialGradient id="{gid}tl" cx="{X + cw}" cy="{y + th}" r="{R + P}" fx="{X + cw}" fy="{y + th}" gradientUnits="userSpaceOnUse">'
                    f'{arc_stops}</radialGradient>')
        el("topleft", X, y, cw, th,
           f'<rect x="{X}" y="{y}" width="{cw}" height="{th}" fill="url(#{gid}tl)"/>'
           f'<path d="M{X + P},{y + th} V{y + PT + R} A{R},{R} 0 0 1 {X + P + R},{y + PT} H{X + cw} V{y + th} Z" fill="{bg}"/>'
           f'<path d="M{X + P + 0.5},{y + th} V{y + PT + R} A{R - 0.5},{R - 0.5} 0 0 1 {X + P + R},{y + PT + 0.5} H{X + cw}" fill="none" stroke="{line}" stroke-opacity="{line_a}"/>')
        X += cw + 4
        # top edge
        defs.append(f'<linearGradient id="{gid}t" x1="0" y1="{y + PT}" x2="0" y2="{y}" gradientUnits="userSpaceOnUse">{topstops}</linearGradient>')
        el("top", X, y, 10, th,
           f'<rect x="{X}" y="{y}" width="10" height="{PT}" fill="url(#{gid}t)"/>'
           f'<rect x="{X}" y="{y + PT}" width="10" height="{R}" fill="{bg}"/>'
           f'<rect x="{X}" y="{y + PT}" width="10" height="1" fill="{line}" fill-opacity="{line_a}"/>')
        X += 14
        # top-right (mirror of top-left)
        defs.append(f'<radialGradient id="{gid}tr" cx="{X}" cy="{y + th}" r="{R + P}" fx="{X}" fy="{y + th}" gradientUnits="userSpaceOnUse">'
                    f'{arc_stops}</radialGradient>')
        el("topright", X, y, cw, th,
           f'<rect x="{X}" y="{y}" width="{cw}" height="{th}" fill="url(#{gid}tr)"/>'
           f'<path d="M{X},{y + th} V{y + PT} H{X} A{R},{R} 0 0 1 {X + R},{y + PT + R} V{y + th} Z" fill="{bg}"/>'
           f'<path d="M{X},{y + PT + 0.5} A{R - 0.5},{R - 0.5} 0 0 1 {X + R - 0.5},{y + PT + R} V{y + th}" fill="none" stroke="{line}" stroke-opacity="{line_a}"/>')
        X += cw + 4
        # left edge
        defs.append(f'<linearGradient id="{gid}l" x1="{X + P}" y1="0" x2="{X}" y2="0" gradientUnits="userSpaceOnUse">{stops}</linearGradient>')
        el("left", X, y, cw, 10,
           f'<rect x="{X}" y="{y}" width="{P}" height="10" fill="url(#{gid}l)"/>'
           f'<rect x="{X + P}" y="{y}" width="{R}" height="10" fill="{bg}"/>'
           f'<rect x="{X + P}" y="{y}" width="1" height="10" fill="{line}" fill-opacity="{line_a}"/>')
        X += cw + 4
        # center
        el("center", X, y, 10, 10, f'<rect x="{X}" y="{y}" width="10" height="10" fill="{bg}"/>')
        X += 14
        # right edge
        defs.append(f'<linearGradient id="{gid}r" x1="{X + R}" y1="0" x2="{X + cw}" y2="0" gradientUnits="userSpaceOnUse">{stops}</linearGradient>')
        el("right", X, y, cw, 10,
           f'<rect x="{X}" y="{y}" width="{R}" height="10" fill="{bg}"/>'
           f'<rect x="{X + R}" y="{y}" width="{P}" height="10" fill="url(#{gid}r)"/>'
           f'<rect x="{X + R - 1}" y="{y}" width="1" height="10" fill="{line}" fill-opacity="{line_a}"/>')
        X += cw + 4
        # bottom-left, bottom, bottom-right: square corners (the app draws its own bottom)
        defs.append(f'<radialGradient id="{gid}bl" cx="{X + P}" cy="{y + 2}" r="{P}" fx="{X + P}" fy="{y + 2}" gradientUnits="userSpaceOnUse">{stops}</radialGradient>')
        defs.append(f'<linearGradient id="{gid}bld" x1="0" y1="{y + 2}" x2="0" y2="{y + bh}" gradientUnits="userSpaceOnUse">{stops}</linearGradient>')
        defs.append(f'<linearGradient id="{gid}bll" x1="{X + P}" y1="0" x2="{X}" y2="0" gradientUnits="userSpaceOnUse">{stops}</linearGradient>')
        el("bottomleft", X, y, cw, bh,
           f'<rect x="{X}" y="{y}" width="{P}" height="2" fill="url(#{gid}bll)"/>'
           f'<rect x="{X}" y="{y + 2}" width="{P}" height="{bh - 2}" fill="url(#{gid}bl)"/>'
           f'<rect x="{X + P}" y="{y + 2}" width="{R}" height="{bh - 2}" fill="url(#{gid}bld)"/>'
           f'<rect x="{X + P}" y="{y}" width="{R}" height="2" fill="{bg}"/>'
           f'<rect x="{X + P}" y="{y + 1}" width="{R}" height="1" fill="{line}" fill-opacity="{line_a}"/>')
        X += cw + 4
        defs.append(f'<linearGradient id="{gid}b" x1="0" y1="{y + 2}" x2="0" y2="{y + bh}" gradientUnits="userSpaceOnUse">{stops}</linearGradient>')
        el("bottom", X, y, 10, bh,
           f'<rect x="{X}" y="{y}" width="10" height="2" fill="{bg}"/>'
           f'<rect x="{X}" y="{y + 1}" width="10" height="1" fill="{line}" fill-opacity="{line_a}"/>'
           f'<rect x="{X}" y="{y + 2}" width="10" height="{bh - 2}" fill="url(#{gid}b)"/>')
        X += 14
        defs.append(f'<radialGradient id="{gid}br" cx="{X + R}" cy="{y + 2}" r="{P}" fx="{X + R}" fy="{y + 2}" gradientUnits="userSpaceOnUse">{stops}</radialGradient>')
        defs.append(f'<linearGradient id="{gid}brd" x1="0" y1="{y + 2}" x2="0" y2="{y + bh}" gradientUnits="userSpaceOnUse">{stops}</linearGradient>')
        defs.append(f'<linearGradient id="{gid}brr" x1="{X + R}" y1="0" x2="{X + cw}" y2="0" gradientUnits="userSpaceOnUse">{stops}</linearGradient>')
        el("bottomright", X, y, cw, bh,
           f'<rect x="{X + R}" y="{y}" width="{P}" height="2" fill="url(#{gid}brr)"/>'
           f'<rect x="{X + R}" y="{y + 2}" width="{P}" height="{bh - 2}" fill="url(#{gid}br)"/>'
           f'<rect x="{X}" y="{y + 2}" width="{R}" height="{bh - 2}" fill="url(#{gid}brd)"/>'
           f'<rect x="{X}" y="{y}" width="{R}" height="2" fill="{bg}"/>'
           f'<rect x="{X}" y="{y + 1}" width="{R}" height="1" fill="{line}" fill-opacity="{line_a}"/>')
        X += cw + 4
        x0 = X + 20
    # maximized: flat, square, no shadow (only the center element is used)
    body.append(f'<g id="decoration-maximized-center"><rect x="{x0}" y="0" width="10" height="10" fill="{bg}"/></g>')
    body.append(f'<g id="decoration-maximized-inactive-center"><rect x="{x0 + 14}" y="0" width="10" height="10" fill="{bg}"/></g>')
    width = x0 + 40
    return svg(width, 80, "".join(body), "".join(defs))


def symbol(kind, x, d, color):
    """Glyph shown on hover, drawn in the circle's own coordinates (top-left at x, 0)."""
    def pt(u, v):
        return f"{x + u * d:.2f},{v * d:.2f}"
    if kind == "close":
        return (f'<path d="M{pt(.33, .33)} L{pt(.67, .67)} M{pt(.67, .33)} L{pt(.33, .67)}" '
                f'stroke="{color}" stroke-width="1.0" stroke-linecap="round" fill="none"/>')
    if kind == "minimize":
        return f'<path d="M{pt(.3, .5)} L{pt(.7, .5)}" stroke="{color}" stroke-width="1.1" stroke-linecap="round" fill="none"/>'
    # zoom: two small triangles pointing to opposite corners
    return (f'<path d="M{pt(.29, .29)} L{pt(.58, .29)} L{pt(.29, .58)} Z '
            f'M{pt(.71, .71)} L{pt(.42, .71)} L{pt(.71, .42)} Z" fill="{color}"/>')


def button(tok, mode, kind):
    wc = tok["window_controls"]
    d = wc["diameter"]
    color = {"close": wc["close"], "minimize": wc["minimize"], "maximize": wc["zoom"], "restore": wc["zoom"]}[kind]
    grey = wc["inactive"] if mode == "light" else wc["inactive_dark"]
    sym_color = {"close": "#4D0000", "minimize": "#5A3A00"}.get(kind, "#003A00")
    body = []
    # state, fill, show symbol, darken (pressed), group opacity (deactivated)
    states = (("active", color, False, 0, 1), ("hover", color, True, 0, 1), ("pressed", color, True, .22, 1),
              ("inactive", grey, False, 0, 1), ("hover-inactive", color, True, 0, 1), ("pressed-inactive", color, True, .22, 1),
              ("deactivated", grey, False, 0, .5), ("deactivated-inactive", grey, False, 0, .5))
    for i, (state, fill, sym, dark, op) in enumerate(states):
        x = i * (d + 6)
        cx, r = x + d / 2, d / 2
        f, _ = rgba(fill)
        shade = f'<circle cx="{cx}" cy="{r}" r="{r}" fill="#000" fill-opacity="{dark}"/>' if dark else ""
        stroke = f'<circle cx="{cx}" cy="{r}" r="{r - 0.25}" fill="none" stroke="#000" stroke-opacity="0.12" stroke-width="0.5"/>'
        mark = symbol(kind, x, d, sym_color) if sym else ""
        body.append(f'<g id="{state}-center" opacity="{op}"><circle cx="{cx}" cy="{r}" r="{r}" fill="{f}"/>{shade}{stroke}{mark}</g>')
    return svg(len(states) * (d + 6), d, "".join(body))


def themerc(tok, mode):
    col = tok["color"][mode]
    wc = tok["window_controls"]
    t = col["text"].lstrip("#")
    s = col["text_secondary"].lstrip("#")
    to_rgb = lambda h: ",".join(str(int(h[i:i + 2], 16)) for i in (0, 2, 4))
    pad_left = 12
    return f"""# Generated from design/tokens.json by design/gen/aurorae.py. Do not edit by hand.
[General]
TitleAlignment=Center
TitleVerticalAlignment=Center
Animation=150
ActiveTextColor={to_rgb(t)},255
InactiveTextColor={to_rgb(s)},255
UseTextShadow=false
LeftButtons=XIA
RightButtons=
Shadow=true

[Layout]
BorderLeft=1
BorderRight=1
BorderBottom=1
BorderTop=0
TitleEdgeTop=0
TitleEdgeBottom=0
TitleEdgeLeft={pad_left}
TitleEdgeRight={pad_left}
TitleEdgeTopMaximized=0
TitleEdgeBottomMaximized=0
TitleEdgeLeftMaximized={pad_left}
TitleEdgeRightMaximized={pad_left}
TitleBorderLeft=8
TitleBorderRight=8
TitleHeight={TITLE}
ButtonWidth={wc['diameter']}
ButtonHeight={wc['diameter']}
ButtonSpacing={wc['gap']}
ButtonMarginTop={(TITLE - wc['diameter']) // 2}
ExplicitButtonSpacer=10
PaddingTop={PT}
PaddingBottom={P}
PaddingLeft={P}
PaddingRight={P}
"""


def metadata(name, label):
    return json.dumps({
        "KPlugin": {
            "Id": f"__aurorae__svg__{name}",
            "Name": label,
            "Description": "SulbOS window frame: rounded corners, soft shadow, colored circle buttons on the left.",
            "License": "GPL-3.0-or-later",
            "Authors": [{"Name": "SulbOS"}],
            "Version": "1",
        },
        "X-Plasma-API": "javascript",
    }, indent=2) + "\n"


def main():
    tok = json.loads(Path(sys.argv[1]).read_text())
    out = Path(sys.argv[2])
    for mode in ("light", "dark"):
        name = f"sulbos-{mode}"
        d = out / name
        d.mkdir(parents=True, exist_ok=True)
        (d / "decoration.svg").write_text(decoration(tok, mode))
        for kind in ("close", "minimize", "maximize", "restore"):
            (d / f"{kind}.svg").write_text(button(tok, mode, kind))
        (d / f"{name}rc").write_text(themerc(tok, mode))
        (d / "metadata.json").write_text(metadata(name, f"SulbOS {mode.capitalize()}"))


if __name__ == "__main__":
    main()
