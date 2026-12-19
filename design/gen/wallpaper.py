#!/usr/bin/env python3
"""Original SulbOS wallpaper (spec 7.7): soft liquid gradients, light and dark.

Usage: wallpaper.py OUTDIR [WIDTH HEIGHT]
Writes a Plasma wallpaper package to OUTDIR (install to /usr/share/wallpapers/SulbOS).
Deterministic: the same code always draws the same picture. Needs numpy and Pillow,
so it runs on a developer machine and the JPEGs are committed.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

LIGHT = {"base": (236, 241, 250), "blobs": [((0.18, 0.22), 0.55, (120, 180, 255)), ((0.82, 0.30), 0.50, (190, 160, 255)),
                                            ((0.55, 0.88), 0.60, (120, 220, 235)), ((0.10, 0.85), 0.45, (255, 190, 215)),
                                            ((0.95, 0.90), 0.40, (150, 200, 255))]}
DARK = {"base": (12, 16, 32), "blobs": [((0.20, 0.25), 0.55, (30, 70, 170)), ((0.85, 0.28), 0.50, (85, 45, 150)),
                                        ((0.55, 0.90), 0.60, (20, 105, 135)), ((0.08, 0.88), 0.45, (120, 40, 95)),
                                        ((0.95, 0.92), 0.40, (40, 80, 170))]}


def render(w, h, pal, seed=7):
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    u, v = x / w, y / h
    # gentle liquid warp so the colour fields flow instead of sitting as round spots
    wu = u + 0.045 * np.sin(2 * np.pi * (v * 1.3 + 0.15)) + 0.02 * np.sin(2 * np.pi * (u * 2.1 + v * 0.7))
    wv = v + 0.040 * np.sin(2 * np.pi * (u * 1.1 + 0.4)) + 0.02 * np.sin(2 * np.pi * (v * 2.3 - u * 0.5))
    img = np.zeros((h, w, 3), np.float32) + np.array(pal["base"], np.float32)
    aspect = w / h
    for (cx, cy), r, col in pal["blobs"]:
        d2 = ((wu - cx) * aspect) ** 2 + (wv - cy) ** 2
        a = np.exp(-d2 / (2 * (r * 0.55) ** 2))[..., None]
        img = img * (1 - 0.85 * a) + np.array(col, np.float32) * (0.85 * a)
    # a soft diagonal sheen, like light through glass
    sheen = np.exp(-((u * 0.8 + v * 0.6 - 0.62) ** 2) / 0.006)[..., None]
    img += sheen * (14 if pal is LIGHT else 6)
    # fine noise breaks up banding on 8-bit screens
    rng = np.random.default_rng(seed)
    img += rng.normal(0, 0.9, img.shape).astype(np.float32)
    return Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))


def main():
    out = Path(sys.argv[1])
    w, h = (int(sys.argv[2]), int(sys.argv[3])) if len(sys.argv) > 3 else (3840, 2160)
    for sub, pal in (("images", LIGHT), ("images_dark", DARK)):
        d = out / "contents" / sub
        d.mkdir(parents=True, exist_ok=True)
        render(w, h, pal).save(d / f"{w}x{h}.jpg", quality=90, subsampling=0, optimize=True)
    render(800, 450, LIGHT).save(out / "contents" / "screenshot.jpg", quality=85)
    (out / "metadata.json").write_text(json.dumps({
        "KPlugin": {"Id": "SulbOS", "Name": "SulbOS", "License": "CC-BY-SA-4.0",
                    "Authors": [{"Name": "SulbOS"}]}}, indent=2) + "\n")


if __name__ == "__main__":
    main()
