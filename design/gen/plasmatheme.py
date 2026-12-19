#!/usr/bin/env python3
"""Generate the SulbOS Plasma style (glass panels, Dock, popups, desktop widgets)
from design/tokens.json (spec 7.1, D-026, D-028).

Usage: plasmatheme.py TOKENS OUTDIR   (install to /usr/share/plasma/desktoptheme/sulbos)

Every frame uses the colour scheme's own colours through Plasma's
"current-color-scheme" stylesheet, so one set of files serves Light and Dark.
Glass = the scheme's background colour at a token opacity, a bright 1 px top
highlight, a faint outer line, and a black "mask" of the same shape so KWin's
blur effect frosts what is behind it. Shadows are gradients (no SVG filters).
Anything not drawn here falls back to Plasma's default style.
"""
import json
import sys
from pathlib import Path

STYLE = ('<style type="text/css" id="current-color-scheme">'
         '.ColorScheme-Background{color:#eff0f1;}.ColorScheme-Text{color:#232629;}'
         '.ColorScheme-Highlight{color:#3daee9;}</style>')


class Sheet:
    def __init__(self):
        self.defs, self.body, self.x, self.n = [], [], 0, 0

    def el(self, eid, w, h, inner_fn):
        """Place element eid at the next free spot; inner_fn(x, y) returns its drawing."""
        x, y = self.x, 0
        self.body.append(f'<g id="{eid}"><rect x="{x}" y="{y}" width="{w}" height="{h}" fill="none" opacity="0"/>{inner_fn(x, y)}</g>')
        self.x += w + 6

    def gid(self):
        self.n += 1
        return f"g{self.n}"

    def svg(self):
        h = 200
        return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{self.x + 10}" height="{h}" viewBox="0 0 {self.x + 10} {h}">'
                f'<defs>{STYLE}{"".join(self.defs)}</defs>{"".join(self.body)}</svg>\n')


def glass_frame(sh, prefix, r, alpha, hi, stroke, square=False):
    """Nine elements of a rounded glass frame with corner radius r (square=True: no rounding)."""
    c = r if not square else 2
    fill = f'class="ColorScheme-Background" fill="currentColor" fill-opacity="{alpha}"'
    line = f'class="ColorScheme-Text" fill="none" stroke="currentColor" stroke-opacity="{stroke}"'
    hl = f'fill="none" stroke="#ffffff" stroke-opacity="{hi}"'

    def corner(kind):
        def draw(x, y):
            if square:
                return f'<rect x="{x}" y="{y}" width="{c}" height="{c}" {fill}/>'
            # quarter of a rounded rectangle, arc centre at the inner corner
            if kind == "topleft":
                p = f"M{x},{y + c} A{c},{c} 0 0 1 {x + c},{y} L{x + c},{y + c} Z"
                o = f"M{x + .5},{y + c} A{c - .5},{c - .5} 0 0 1 {x + c},{y + .5}"
                h = f"M{x + 1.5},{y + c} A{c - 1.5},{c - 1.5} 0 0 1 {x + c},{y + 1.5}"
                return f'<path d="{p}" {fill}/><path d="{o}" {line}/><path d="{h}" {hl}/>'
            if kind == "topright":
                p = f"M{x},{y} A{c},{c} 0 0 1 {x + c},{y + c} L{x},{y + c} Z"
                o = f"M{x},{y + .5} A{c - .5},{c - .5} 0 0 1 {x + c - .5},{y + c}"
                h = f"M{x},{y + 1.5} A{c - 1.5},{c - 1.5} 0 0 1 {x + c - 1.5},{y + c}"
                return f'<path d="{p}" {fill}/><path d="{o}" {line}/><path d="{h}" {hl}/>'
            if kind == "bottomleft":
                p = f"M{x},{y} A{c},{c} 0 0 0 {x + c},{y + c} L{x + c},{y} Z"
                o = f"M{x + .5},{y} A{c - .5},{c - .5} 0 0 0 {x + c},{y + c - .5}"
                return f'<path d="{p}" {fill}/><path d="{o}" {line}/>'
            p = f"M{x + c},{y} A{c},{c} 0 0 1 {x},{y + c} L{x},{y} Z"
            o = f"M{x + c - .5},{y} A{c - .5},{c - .5} 0 0 1 {x},{y + c - .5}"
            return f'<path d="{p}" {fill}/><path d="{o}" {line}/>'
        return draw

    sh.el(f"{prefix}topleft", c, c, corner("topleft"))
    sh.el(f"{prefix}topright", c, c, corner("topright"))
    sh.el(f"{prefix}bottomleft", c, c, corner("bottomleft"))
    sh.el(f"{prefix}bottomright", c, c, corner("bottomright"))
    sh.el(f"{prefix}top", 10, c, lambda x, y: f'<rect x="{x}" y="{y}" width="10" height="{c}" {fill}/>'
          f'<rect x="{x}" y="{y}" width="10" height="1" {line.replace("fill=\"none\" stroke", "fill").replace("stroke-opacity", "fill-opacity")}/>'
          f'<rect x="{x}" y="{y + 1}" width="10" height="1" fill="#ffffff" fill-opacity="{hi}"/>')
    sh.el(f"{prefix}bottom", 10, c, lambda x, y: f'<rect x="{x}" y="{y}" width="10" height="{c}" {fill}/>'
          f'<rect x="{x}" y="{y + c - 1}" width="10" height="1" {line.replace("fill=\"none\" stroke", "fill").replace("stroke-opacity", "fill-opacity")}/>')
    sh.el(f"{prefix}left", c, 10, lambda x, y: f'<rect x="{x}" y="{y}" width="{c}" height="10" {fill}/>'
          f'<rect x="{x}" y="{y}" width="1" height="10" {line.replace("fill=\"none\" stroke", "fill").replace("stroke-opacity", "fill-opacity")}/>')
    sh.el(f"{prefix}right", c, 10, lambda x, y: f'<rect x="{x}" y="{y}" width="{c}" height="10" {fill}/>'
          f'<rect x="{x + c - 1}" y="{y}" width="1" height="10" {line.replace("fill=\"none\" stroke", "fill").replace("stroke-opacity", "fill-opacity")}/>')
    sh.el(f"{prefix}center", 10, 10, lambda x, y: f'<rect x="{x}" y="{y}" width="10" height="10" {fill}/>')


def mask_frame(sh, prefix, r, square=False):
    c = r if not square else 2
    k = 'fill="#000000"'
    shapes = {
        "topleft": lambda x, y: (f'<path d="M{x},{y + c} A{c},{c} 0 0 1 {x + c},{y} L{x + c},{y + c} Z" {k}/>' if not square else f'<rect x="{x}" y="{y}" width="{c}" height="{c}" {k}/>'),
        "topright": lambda x, y: (f'<path d="M{x},{y} A{c},{c} 0 0 1 {x + c},{y + c} L{x},{y + c} Z" {k}/>' if not square else f'<rect x="{x}" y="{y}" width="{c}" height="{c}" {k}/>'),
        "bottomleft": lambda x, y: (f'<path d="M{x},{y} A{c},{c} 0 0 0 {x + c},{y + c} L{x + c},{y} Z" {k}/>' if not square else f'<rect x="{x}" y="{y}" width="{c}" height="{c}" {k}/>'),
        "bottomright": lambda x, y: (f'<path d="M{x + c},{y} A{c},{c} 0 0 1 {x},{y + c} L{x},{y} Z" {k}/>' if not square else f'<rect x="{x}" y="{y}" width="{c}" height="{c}" {k}/>'),
    }
    for pos, fn in shapes.items():
        sh.el(f"{prefix}mask-{pos}", c, c, fn)
    for pos, (w, h) in {"top": (10, c), "bottom": (10, c), "left": (c, 10), "right": (c, 10), "center": (10, 10)}.items():
        sh.el(f"{prefix}mask-{pos}", w, h, lambda x, y, w=w, h=h: f'<rect x="{x}" y="{y}" width="{w}" height="{h}" {k}/>')


def shadow_frame(sh, r, size, alpha):
    """Soft shadow around a rounded frame; KWin places it outside the window."""
    S, c = size, r
    stops = (f'<stop offset="0" stop-color="#000" stop-opacity="{alpha:.3f}"/>'
             f'<stop offset="0.4" stop-color="#000" stop-opacity="{alpha * 0.35:.3f}"/>'
             f'<stop offset="1" stop-color="#000" stop-opacity="0"/>')
    t = S + c

    def radial(cx_off, cy_off):
        def draw(x, y):
            g = sh.gid()
            cx, cy = x + cx_off, y + cy_off
            sh.defs.append(f'<radialGradient id="{g}" cx="{cx}" cy="{cy}" r="{t}" gradientUnits="userSpaceOnUse">'
                           f'<stop offset="0" stop-color="#000" stop-opacity="0"/>'
                           f'<stop offset="{max(c / t - 0.004, 0):.3f}" stop-color="#000" stop-opacity="0"/>'
                           f'<stop offset="{c / t:.3f}" stop-color="#000" stop-opacity="{alpha:.3f}"/>'
                           f'<stop offset="{(c + 0.4 * S) / t:.3f}" stop-color="#000" stop-opacity="{alpha * 0.35:.3f}"/>'
                           f'<stop offset="1" stop-color="#000" stop-opacity="0"/></radialGradient>')
            return f'<rect x="{x}" y="{y}" width="{t}" height="{t}" fill="url(#{g})"/>'
        return draw

    def linear(x1, y1, x2, y2, w, h):
        def draw(x, y):
            g = sh.gid()
            sh.defs.append(f'<linearGradient id="{g}" x1="{x + x1}" y1="{y + y1}" x2="{x + x2}" y2="{y + y2}" gradientUnits="userSpaceOnUse">{stops}</linearGradient>')
            return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="url(#{g})"/>'
        return draw

    sh.el("shadow-topleft", t, t, radial(t, t))
    sh.el("shadow-topright", t, t, radial(0, t))
    sh.el("shadow-bottomleft", t, t, radial(t, 0))
    sh.el("shadow-bottomright", t, t, radial(0, 0))
    sh.el("shadow-top", 10, S, linear(0, S, 0, 0, 10, S))
    sh.el("shadow-bottom", 10, S, linear(0, 0, 0, S, 10, S))
    sh.el("shadow-left", S, 10, linear(S, 0, 0, 0, S, 10))
    sh.el("shadow-right", S, 10, linear(0, 0, S, 0, S, 10))
    sh.el("shadow-center", 10, 10, lambda x, y: f'<rect x="{x}" y="{y}" width="10" height="10" fill="none"/>')
    for d in ("top", "bottom", "left", "right"):
        w, h = (S, S)
        sh.el(f"shadow-hint-{d}-margin", w, h, lambda x, y: "")


def hints(sh, prefix, top, bottom, left, right):
    for d, v in (("top", top), ("bottom", bottom), ("left", left), ("right", right)):
        sh.el(f"{prefix}hint-{d}-margin", max(v, 1), max(v, 1), lambda x, y: "")


def panel_svg(tok):
    m = tok["material"]["light"]
    sh = Sheet()
    r = tok["radius"]["dock"]
    dock = m[tok["material"]["use"]["dock"]]
    bar = m[tok["material"]["use"]["menubar"]]
    # Default frame: the floating Dock (rounded glass).
    glass_frame(sh, "", r, round(dock["tint_alpha"] + 0.18, 2), dock["highlight"] * 0.6, dock["stroke"] + 0.04)
    mask_frame(sh, "", r)
    hints(sh, "", 6, 6, 8, 8)
    # Top edge: the menu bar, nearly clear and flat (D-028).
    glass_frame(sh, "north-", 0, round(bar["tint_alpha"], 2), 0.0, 0.06, square=True)
    mask_frame(sh, "north-", 0, square=True)
    hints(sh, "north-", 2, 2, 8, 8)
    shadow_frame(sh, r, 16, 0.22)
    return sh.svg()


def dialog_svg(tok, radius, material, shadow=26, salpha=0.28):
    m = tok["material"]["light"][material]
    sh = Sheet()
    glass_frame(sh, "", radius, round(min(m["tint_alpha"] + 0.2, 0.92), 2), m["highlight"] * 0.6, m["stroke"] + 0.04)
    mask_frame(sh, "", radius)
    hints(sh, "", 10, 10, 10, 10)
    shadow_frame(sh, radius, shadow, salpha)
    return sh.svg()


def main():
    tok = json.loads(Path(sys.argv[1]).read_text())
    out = Path(sys.argv[2])
    files = {
        "widgets/panel-background.svg": panel_svg(tok),
        "dialogs/background.svg": dialog_svg(tok, tok["radius"]["popover"], tok["material"]["use"]["popover"]),
        "widgets/background.svg": dialog_svg(tok, tok["radius"]["control_center_tile"], "thin", 18, 0.18),
        "widgets/tooltip.svg": dialog_svg(tok, 10, "regular", 14, 0.2),
    }
    for rel, content in files.items():
        for base in ("", "translucent/"):
            p = out / base / rel
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_text(content)
    (out / "metadata.json").write_text(json.dumps({
        "KPackageStructure": "Plasma/Theme",
        "KPlugin": {"Authors": [{"Name": "SulbOS"}], "Description": "SulbOS glass: frosted menu bar, Dock and popups.",
                    "Id": "sulbos", "License": "GPL-3.0-or-later", "Name": "SulbOS", "Version": "1"},
        "X-Plasma-API": "5.0",
        "ContrastEffect": {"enabled": True, "contrast": 0.8, "intensity": 1.6, "saturation": 1.8},
        "AdaptiveTransparency": {"enabled": False},
        "BlurBehindEffect": {"enabled": True},
    }, indent=2) + "\n")


if __name__ == "__main__":
    main()
