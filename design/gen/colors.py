#!/usr/bin/env python3
"""Generate KDE colour schemes (SulbOS Light and Dark) from design/tokens.json.

Usage: colors.py TOKENS OUTDIR
Writes OUTDIR/SulbOSLight.colors and OUTDIR/SulbOSDark.colors.
Pure function of the tokens, so CI can regenerate and diff (design/gen/check.sh).
"""
import json
import sys
from pathlib import Path


def rgb(hexstr):
    h = hexstr.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) for i in (0, 2, 4))
    a = int(h[6:8], 16) if len(h) == 8 else 255
    return r, g, b, a


def flat(hexstr, over):
    """Blend an #RRGGBBAA colour onto an opaque background, return 'r,g,b'."""
    r, g, b, a = rgb(hexstr)
    br, bg, bb, _ = rgb(over)
    t = a / 255
    return ",".join(str(round(c * t + d * (1 - t))) for c, d in ((r, br), (g, bg), (b, bb)))


def c(hexstr):
    r, g, b, _ = rgb(hexstr)
    return f"{r},{g},{b}"


def mix(a, b, t):
    ra, ga, ba, _ = rgb(a)
    rb, gb, bb, _ = rgb(b)
    return ",".join(str(round(x * (1 - t) + y * t)) for x, y in ((ra, rb), (ga, gb), (ba, bb)))


def scheme(name, mode, tok):
    col = tok["color"][mode]
    accent = tok["accent"][mode]
    win, view, text, sub = col["window_bg"], col["view_bg"], col["text"], col["text_secondary"]
    inactive = flat(col["separator"], win)
    common = {
        "ForegroundNormal": c(text),
        "ForegroundInactive": c(sub),
        "ForegroundActive": c(accent),
        "ForegroundLink": c(accent),
        "ForegroundVisited": mix(accent, text, 0.35),
        "ForegroundNegative": c(col["destructive"]),
        "ForegroundNeutral": c(col["warning"]),
        "ForegroundPositive": c(col["positive"]),
        "DecorationFocus": c(accent),
        "DecorationHover": c(accent),
    }
    groups = {
        "Window": c(win),
        "View": c(view),
        "Button": c(view) if mode == "light" else mix(view, "#FFFFFF", 0.08),
        "Tooltip": c(view),
        "Header": c(win),
    }
    lines = ["# Generated from design/tokens.json by design/gen/colors.py. Do not edit by hand.", ""]
    lines += ["[ColorEffects:Disabled]", "Color=56,56,56", "ColorAmount=0", "ColorEffect=0",
              "ContrastAmount=0.65", "ContrastEffect=1", "IntensityAmount=0.1", "IntensityEffect=2", ""]
    lines += ["[ColorEffects:Inactive]", "ChangeSelectionColor=false", "Enable=false", ""]
    for g, bg in groups.items():
        lines.append(f"[Colors:{g}]")
        lines.append(f"BackgroundNormal={bg}")
        lines.append(f"BackgroundAlternate={mix('#' + ''.join(f'{int(x):02X}' for x in bg.split(',')), text, 0.03)}")
        for k, v in common.items():
            lines.append(f"{k}={v}")
        lines.append("")
    # Complementary: the contrasting set Plasma uses over photos (lock screen, log out
    # screen). It is dark in both schemes, as in KDE's own Breeze, so text over the
    # wallpaper is white, like the macOS lock screen.
    dk = tok["color"]["dark"]
    dacc = tok["accent"]["dark"]
    lines.append("[Colors:Complementary]")
    lines.append(f"BackgroundNormal={c(dk['window_bg'])}")
    lines.append(f"BackgroundAlternate={mix(dk['window_bg'], dk['text'], 0.03)}")
    for k, v in common.items():
        v = {"ForegroundNormal": c(dk["text"]), "ForegroundInactive": c(dk["text_secondary"]),
             "ForegroundActive": c(dacc), "ForegroundLink": c(dacc), "DecorationFocus": c(dacc),
             "DecorationHover": c(dacc), "ForegroundVisited": mix(dacc, dk["text"], 0.35),
             "ForegroundNegative": c(dk["destructive"]), "ForegroundNeutral": c(dk["warning"]),
             "ForegroundPositive": c(dk["positive"])}.get(k, v)
        lines.append(f"{k}={v}")
    lines.append("")
    lines.append("[Colors:Selection]")
    lines.append(f"BackgroundNormal={c(accent)}")
    lines.append(f"BackgroundAlternate={mix(accent, '#000000', 0.15)}")
    for k, v in common.items():
        if k == "ForegroundNormal":
            v = c(col["selection_text"])
        elif k == "ForegroundInactive":
            v = mix(col["selection_text"], accent, 0.3)
        lines.append(f"{k}={v}")
    lines.append("")
    lines += ["[General]", f"ColorScheme={name}", f"Name={'SulbOS Light' if mode == 'light' else 'SulbOS Dark'}",
              "shadeSortColumn=false", "", "[KDE]", "contrast=4", "",
              "[WM]", f"activeBackground={c(win)}", f"activeForeground={c(text)}",
              f"inactiveBackground={c(win)}", f"inactiveForeground={inactive}", ""]
    return "\n".join(lines)


def main():
    tok = json.loads(Path(sys.argv[1]).read_text())
    out = Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    for name, mode in (("SulbOSLight", "light"), ("SulbOSDark", "dark")):
        (out / f"{name}.colors").write_text(scheme(name, mode, tok))


if __name__ == "__main__":
    main()
