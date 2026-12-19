#!/usr/bin/env python3
"""Original SulbOS live wallpaper (D-037): the SulbOS liquid gradient, slowly flowing, as a
seamless loop. Run at image build time; nothing is downloaded.

Usage: livewallpaper.py OUTDIR [WIDTH HEIGHT SECONDS FPS]
Writes OUTDIR/sulbos-light.webm and OUTDIR/sulbos-dark.webm (VP9, muted, looping).
Needs numpy and ffmpeg with libvpx. Deterministic.
"""
import subprocess
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from wallpaper import DARK, LIGHT  # noqa: E402  (same colours as the still wallpaper)


def frame(u, v, aspect, pal, t, noise):
    # Every motion term is a whole number of cycles per loop, so the last frame meets the first.
    p = 2 * np.pi * t
    wu = u + 0.045 * np.sin(2 * np.pi * (v * 1.3 + 0.15) + p) + 0.02 * np.sin(2 * np.pi * (u * 2.1 + v * 0.7) - p)
    wv = v + 0.040 * np.sin(2 * np.pi * (u * 1.1 + 0.4) + p) + 0.02 * np.sin(2 * np.pi * (v * 2.3 - u * 0.5) + 2 * p)
    img = np.empty(u.shape + (3,), np.float32)
    img[:] = pal["base"]
    for i, ((cx, cy), r, col) in enumerate(pal["blobs"]):
        ph = p + i * 1.3
        cx2 = cx + 0.06 * np.sin(ph)
        cy2 = cy + 0.05 * np.cos(ph + 0.7 * i)
        d2 = ((wu - cx2) * aspect) ** 2 + (wv - cy2) ** 2
        a = (0.85 * np.exp(-d2 / (2 * (r * 0.55) ** 2)))[..., None]
        img *= 1 - a
        img += np.asarray(col, np.float32) * a
    sheen = np.exp(-((u * 0.8 + v * 0.6 - 0.62 - 0.04 * np.sin(p)) ** 2) / 0.006)[..., None]
    img += sheen * (14 if pal is LIGHT else 6)
    img += noise
    return np.clip(img, 0, 255).astype(np.uint8)


def render(path, pal, w, h, seconds, fps, crf):
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    u, v = x / w, y / h
    noise = np.random.default_rng(7).normal(0, 0.9, (h, w, 3)).astype(np.float32)
    n = seconds * fps
    enc = subprocess.Popen(
        ["ffmpeg", "-loglevel", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{w}x{h}",
         "-r", str(fps), "-i", "-", "-an", "-c:v", "libvpx-vp9", "-b:v", "0", "-crf", str(crf),
         "-row-mt", "1", "-deadline", "good", "-cpu-used", "4", "-pix_fmt", "yuv420p", str(path)],
        stdin=subprocess.PIPE)
    for k in range(n):
        enc.stdin.write(frame(u, v, w / h, pal, k / n, noise).tobytes())
    enc.stdin.close()
    if enc.wait() != 0:
        raise SystemExit(f"ffmpeg failed for {path}")


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    w, h, seconds, fps = (int(a) for a in sys.argv[2:6]) if len(sys.argv) > 5 else (1920, 1080, 30, 30)
    render(out / "sulbos-light.webm", LIGHT, w, h, seconds, fps, 26)
    # Dark gradients show blocks sooner, so they get more bits.
    render(out / "sulbos-dark.webm", DARK, w, h, seconds, fps, 20)


if __name__ == "__main__":
    main()
