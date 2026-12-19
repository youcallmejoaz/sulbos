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
    """Window frame: rounded top corners, square bottom (the app draws its own bottom).

    The window colour is painted once under the whole frame and cut to shape by a black
    "mask" frame (KSvg "compose over border"), so the nine pieces cannot leave hairline gaps
    at their joins. The pieces themselves carry only the thin outline. The soft shadow comes
    from the Rounded Corners effect, not from this frame.
    """
    R = tok["radius"]["window"]
    col = tok["color"][mode]
    bg, _ = rgba(col["window_bg"])
    line, line_a = rgba(col["separator"])
    body = []
    X = 0

    def el(eid, w, h, inner):
        nonlocal X
        body.append(f'<g id="{eid}"><rect x="{X}" y="0" width="{w}" height="{h}" fill="none" opacity="0"/>{inner(X)}</g>')
        X += w + 4

    stroke = f'fill="none" stroke="{line}" stroke-opacity="{line_a}"'
    solid = f'fill="{line}" fill-opacity="{line_a}"'
    for state in ("", "-inactive"):
        pre = f"decoration{state}"
        # outline pieces
        el(f"{pre}-topleft", R, R, lambda x: f'<path d="M{x + 0.5},{R} A{R - 0.5},{R - 0.5} 0 0 1 {x + R},0.5" {stroke}/>')
        el(f"{pre}-top", 10, R, lambda x: f'<rect x="{x}" y="0" width="10" height="1" {solid}/>')
        el(f"{pre}-topright", R, R, lambda x: f'<path d="M{x},0.5 A{R - 0.5},{R - 0.5} 0 0 1 {x + R - 0.5},{R}" {stroke}/>')
        el(f"{pre}-left", R, 10, lambda x: f'<rect x="{x}" y="0" width="1" height="10" {solid}/>')
        el(f"{pre}-center", 10, 10, lambda x: f'<rect x="{x}" y="0" width="10" height="10" fill="{bg}"/>')
        el(f"{pre}-right", R, 10, lambda x: f'<rect x="{x + R - 1}" y="0" width="1" height="10" {solid}/>')
        el(f"{pre}-bottomleft", R, 2, lambda x: f'<rect x="{x}" y="0" width="1" height="2" {solid}/>')
        el(f"{pre}-bottom", 10, 2, lambda x: "")
        el(f"{pre}-bottomright", R, 2, lambda x: f'<rect x="{x + R - 1}" y="0" width="1" height="2" {solid}/>')
        el(f"{pre}-hint-compose-over-border", 1, 1, lambda x: "")
        # mask: the window's shape
        k = 'fill="#000000"'
        el(f"mask-{pre}-topleft", R, R, lambda x: f'<path d="M{x},{R} A{R},{R} 0 0 1 {x + R},0 V{R} Z" {k}/>')
        el(f"mask-{pre}-top", 10, R, lambda x: f'<rect x="{x}" y="0" width="10" height="{R}" {k}/>')
        el(f"mask-{pre}-topright", R, R, lambda x: f'<path d="M{x},0 A{R},{R} 0 0 1 {x + R},{R} H{x} Z" {k}/>')
        el(f"mask-{pre}-left", R, 10, lambda x: f'<rect x="{x}" y="0" width="{R}" height="10" {k}/>')
        el(f"mask-{pre}-center", 10, 10, lambda x: f'<rect x="{x}" y="0" width="10" height="10" {k}/>')
        el(f"mask-{pre}-right", R, 10, lambda x: f'<rect x="{x}" y="0" width="{R}" height="10" {k}/>')
        el(f"mask-{pre}-bottomleft", R, 2, lambda x: f'<rect x="{x}" y="0" width="{R}" height="2" {k}/>')
        el(f"mask-{pre}-bottom", 10, 2, lambda x: f'<rect x="{x}" y="0" width="10" height="2" {k}/>')
        el(f"mask-{pre}-bottomright", R, 2, lambda x: f'<rect x="{x}" y="0" width="{R}" height="2" {k}/>')
    # maximized: flat, square, no shadow (only the center element is used)
    body.append(f'<g id="decoration-maximized-center"><rect x="{X}" y="0" width="10" height="10" fill="{bg}"/></g>')
    body.append(f'<g id="decoration-maximized-inactive-center"><rect x="{X + 14}" y="0" width="10" height="10" fill="{bg}"/></g>')
    return svg(X + 40, 80, "".join(body))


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
Shadow=false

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
PaddingTop=0
PaddingBottom=0
PaddingLeft=0
PaddingRight=0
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
