#!/usr/bin/env python3
"""Draw a mock window from a generated Aurorae theme, for reviewing the artwork
without a running KWin. Usage: preview.py THEMEDIR OUT.svg [WIDTH HEIGHT]
It nine-slices the decoration.svg elements the way Plasma's FrameSvg does."""
import re
import sys
from pathlib import Path

theme = Path(sys.argv[1])
out = Path(sys.argv[2])
W, H = (int(sys.argv[3]), int(sys.argv[4])) if len(sys.argv) > 4 else (520, 320)
src = (theme / "decoration.svg").read_text()
inner = re.search(r"<svg[^>]*>(.*)</svg>", src, re.S).group(1)
rc = (theme / f"{theme.name}rc").read_text()
lay = dict(re.findall(r"^(\w+)=(\S+)$", rc, re.M))
bounds = {m.group(1): tuple(float(v) for v in m.group(2, 3, 4, 5))
          for m in re.finditer(r'<g id="([\w-]+)"><rect x="([\d.]+)" y="([\d.]+)" width="([\d.]+)" height="([\d.]+)"', src)}


def piece(eid, x, y, w, h):
    ex, ey, ew, eh = bounds[eid]
    return (f'<svg x="{x}" y="{y}" width="{w}" height="{h}" viewBox="{ex} {ey} {ew} {eh}" '
            f'preserveAspectRatio="none" overflow="hidden">{inner}</svg>')


pre = "decoration"
tlw, tlh = bounds[f"{pre}-topleft"][2:]
blw, blh = bounds[f"{pre}-bottomleft"][2:]
parts = [
    piece(f"{pre}-topleft", 0, 0, tlw, tlh),
    piece(f"{pre}-top", tlw, 0, W - 2 * tlw, tlh),
    piece(f"{pre}-topright", W - tlw, 0, tlw, tlh),
    piece(f"{pre}-left", 0, tlh, tlw, H - tlh - blh),
    piece(f"{pre}-center", tlw, tlh, W - 2 * tlw, H - tlh - blh),
    piece(f"{pre}-right", W - tlw, tlh, tlw, H - tlh - blh),
    piece(f"{pre}-bottomleft", 0, H - blh, blw, blh),
    piece(f"{pre}-bottom", blw, H - blh, W - 2 * blw, blh),
    piece(f"{pre}-bottomright", W - blw, H - blh, blw, blh),
]
# buttons and title
pl, pt = int(lay["PaddingLeft"]), int(lay["PaddingTop"])
bw, gap, top = int(lay["ButtonWidth"]), int(lay["ButtonSpacing"]), int(lay["ButtonMarginTop"])
x = pl + int(lay["TitleEdgeLeft"])
for kind, state in (("close", "active"), ("minimize", "hover"), ("maximize", "active")):
    bsrc = (theme / f"{kind}.svg").read_text()
    binner = re.search(r"<svg[^>]*>(.*)</svg>", bsrc, re.S).group(1)
    idx = ["active", "hover", "pressed", "inactive", "hover-inactive", "pressed-inactive", "deactivated", "deactivated-inactive"].index(state)
    parts.append(f'<svg x="{x}" y="{pt + top}" width="{bw}" height="{bw}" viewBox="{idx * (bw + 6)} 0 {bw} {bw}">{binner}</svg>')
    x += bw + gap
color = lay["ActiveTextColor"].rsplit(",", 1)[0]
title_y = pt + int(lay["TitleHeight"]) / 2 + 4
parts.append(f'<text x="{W / 2}" y="{title_y}" font-family="Inter, sans-serif" font-size="13" font-weight="600" '
             f'text-anchor="middle" fill="rgb({color})">Files</text>')
# client area stand-in (white, starts under the title bar)
cy = pt + int(lay["TitleHeight"])
parts.append(f'<rect x="{pl + 1}" y="{cy}" width="{W - 2 * pl - 2}" height="{H - cy - int(lay["PaddingBottom"]) - 1}" fill="#FFFFFF" fill-opacity="0.0"/>')
out.write_text(f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="{W}" height="{H}">{"".join(parts)}</svg>\n')
