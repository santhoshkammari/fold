#!/usr/bin/env python3
"""Renders the Fold icon: a ribbon folded twice, drawn as a lit tube. Usage: make_icon.py [out.png]"""
import numpy as np, sys
from PIL import Image, ImageFilter
N = 1024
strokes = [[[0.37, 0.76], [0.37, 0.26], [0.71, 0.26]], [[0.37, 0.51], [0.63, 0.51]]]
k = np.exp(-np.linspace(-3, 3, 121) ** 2 / 2); k /= k.sum()
def smooth(pts):
    pts = np.array(pts)
    path = np.vstack([np.linspace(pts[i], pts[i + 1], 600, endpoint=False) for i in range(len(pts) - 1)] + [pts[-1:]])
    pad = np.pad(path, ((60, 60), (0, 0)), mode="edge")
    return np.stack([np.convolve(pad[:, c], k, mode="valid") for c in range(2)], -1)[: len(path)]
parts = [smooth(p) for p in strokes]
cx = np.concatenate([p[:, 0] for p in parts]); cy = np.concatenate([p[:, 1] for p in parts])
t = np.concatenate([np.linspace(0, 0.5, len(parts[0])), np.linspace(0.45, 1.0, len(parts[1]))])
w = 0.060 * (1 + 0.22 * np.sin(2 * np.pi * np.linspace(0, 1, len(cx)) * 2 + 0.6)) + 0.012
y, x = np.mgrid[0:N, 0:N].astype(np.float32) / N
best = np.full((N, N), 9.0, np.float32); tt = np.zeros((N, N), np.float32)
for i in range(0, len(t), 3):
    dd = np.hypot(x - cx[i], y - cy[i]) / w[i]
    m = dd < best; best[m] = dd[m]; tt[m] = t[i]
inside = np.clip((1 - best) * N * 0.06, 0, 1)
z = np.sqrt(np.clip(1 - best ** 2, 0, 1))
gy, gx = np.gradient(z)
nx_, ny_, nz = -gx * 40, -gy * 40, np.ones_like(z)
n = np.sqrt(nx_ ** 2 + ny_ ** 2 + nz ** 2); nx_ /= n; ny_ /= n; nz /= n
L = np.array([-0.5, -0.6, 0.62]); L /= np.linalg.norm(L)
ndl = np.clip(nx_ * L[0] + ny_ * L[1] + nz * L[2], 0, 1)
spec = ndl ** 60
green = np.array([0.31, 0.66, 0.54]); orange = np.array([0.88, 0.39, 0.17])
mix = np.clip((tt - 0.5) / 0.4, 0, 1)[..., None]
hue = green * (1 - mix) + orange * mix
col = np.clip(hue * (0.35 + 0.65 * ndl[..., None]) + spec[..., None] * 0.12 * hue, 0, 1)
bg = np.array([0.13, 0.14, 0.15]) * (1 - y[..., None]) + np.array([0.085, 0.09, 0.10]) * y[..., None]
glow = np.stack([np.asarray(Image.fromarray((np.clip(hue[..., c] * inside, 0, 1) * 255).astype(np.uint8))
                .filter(ImageFilter.GaussianBlur(45))).astype(np.float32) / 255 for c in range(3)], -1)
out = (bg + glow * 0.45) * (1 - inside[..., None]) + col * inside[..., None]
Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8)).save(sys.argv[1] if len(sys.argv) > 1 else "icon.png")
