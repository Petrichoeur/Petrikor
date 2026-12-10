#!/usr/bin/env python3
"""Découpe les planches de frames de cartes (fond blanc) en PNG transparents.

Chaque planche 2720x1530 contient trois frames côte à côte :
MODÈLE, AMÉLIORATION, TACTIQUE.

Sortie : assets/cards/frame_<famille>_<type>.png
"""
import os
from collections import deque

import numpy as np
from PIL import Image

SRC = "/home/petrikoeur/Images/basecard"
OUT = "/home/petrikoeur/petrikor/assets/cards"
PLANCHES = {
    "gofai": "1796922537573.jpg",
    "dense": "1796922541065.jpg",
    "latent": "1796922545312.jpg",
    "moe": "1796922549698.jpg",
    "base": "1796922554020.jpg",
}
TYPES = ["model", "upgrade", "tactic"]


def components(mask):
    """Boîtes englobantes des composantes connexes assez grandes."""
    h, w = mask.shape
    seen = np.zeros_like(mask, dtype=bool)
    boxes = []
    for y in range(0, h, 4):
        for x in range(0, w, 4):
            if not mask[y, x] or seen[y, x]:
                continue
            q = deque([(y, x)])
            seen[y, x] = True
            minx = maxx = x
            miny = maxy = y
            count = 0
            while q:
                cy, cx = q.popleft()
                count += 1
                if cx < minx: minx = cx
                if cx > maxx: maxx = cx
                if cy < miny: miny = cy
                if cy > maxy: maxy = cy
                for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    ny, nx = cy + dy, cx + dx
                    if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and not seen[ny, nx]:
                        seen[ny, nx] = True
                        q.append((ny, nx))
            if count > 60000:
                boxes.append((minx, miny, maxx, maxy, count))
    boxes.sort(key=lambda b: b[0])
    return boxes


def alpha_from_white(rgb):
    """Rend transparent tout ce qui est proche du blanc."""
    r, g, b = rgb[:, :, 0], rgb[:, :, 1], rgb[:, :, 2]
    minc = np.minimum(np.minimum(r, g), b).astype(np.int16)
    linv = np.maximum(np.maximum(r, g), b).astype(np.int16)
    sat = linv - minc
    # blanc : très clair ET très peu saturé
    white = (minc >= 243) & (sat <= 10)
    alpha = np.where(white, 0, 255).astype(np.uint8)
    return alpha


def window_bbox(alpha):
    """Plus grande zone transparente non connectée au bord = fenêtre d'art."""
    h, w = alpha.shape
    outside = np.zeros((h, w), dtype=bool)
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            if alpha[y, x] == 0 and not outside[y, x]:
                outside[y, x] = True
                q.append((y, x))
    for y in range(h):
        for x in (0, w - 1):
            if alpha[y, x] == 0 and not outside[y, x]:
                outside[y, x] = True
                q.append((y, x))
    while q:
        cy, cx = q.popleft()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ny, nx = cy + dy, cx + dx
            if 0 <= ny < h and 0 <= nx < w and alpha[ny, nx] == 0 and not outside[ny, nx]:
                outside[ny, nx] = True
                q.append((ny, nx))
    holes = (alpha == 0) & (~outside)
    ys, xs = np.where(holes)
    if len(xs) == 0:
        return None
    # On veut la zone centrale, pas les petits trous décoratifs.
    return (xs.min(), ys.min(), xs.max(), ys.max())


def main():
    os.makedirs(OUT, exist_ok=True)
    for family, filename in PLANCHES.items():
        image = Image.open(os.path.join(SRC, filename)).convert("RGB")
        rgb = np.array(image)
        mask = (np.min(rgb, axis=2) < 238)
        boxes = components(mask)
        if len(boxes) != 3:
            print(f"{family}: {len(boxes)} composantes (attendu 3) -> {[b[4] for b in boxes]}")
        for index, box in enumerate(boxes[:3]):
            x0, y0, x1, y1, _ = box
            pad = 3
            crop = image.crop((x0 - pad, y0 - pad, x1 + pad + 1, y1 + pad + 1))
            arr = np.array(crop)
            alpha = alpha_from_white(arr)
            rgba = np.dstack([arr, alpha])
            result = Image.fromarray(rgba, "RGBA")
            card_type = TYPES[index] if index < 3 else f"x{index}"
            path = os.path.join(OUT, f"frame_{family}_{card_type}.png")
            result.save(path)
            w, h = result.size
            wb = window_bbox(alpha)
            fractions = ""
            if wb:
                fractions = " window=(%.3f, %.3f, %.3f, %.3f)" % (
                    wb[0] / w, wb[1] / h, wb[2] / w, wb[3] / h)
            print(f"{path} {w}x{h}{fractions}")


if __name__ == "__main__":
    main()
