#!/usr/bin/env python3
"""Generate ambient backdrops and the map vignette from the act artwork.

The map board used to draw the same illustration twice: once full-screen,
once inside the scroll viewport.  This script produces a blurred, darkened
16:9 version of each path / boss room for the full-screen backdrop, so the
crisp board in the middle is the only readable copy.

Usage: uv run --with pillow python tools/make_backdrops.py
"""

from pathlib import Path

from PIL import Image, ImageEnhance, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
GEN = ROOT / "assets" / "gen"


def cover(image: Image.Image, width: int, height: int) -> Image.Image:
    """Resize to cover then centre-crop."""
    scale = max(width / image.width, height / image.height)
    resized = image.resize(
        (max(1, round(image.width * scale)), max(1, round(image.height * scale))),
        Image.LANCZOS,
    )
    left = (resized.width - width) // 2
    top = (resized.height - height) // 2
    return resized.crop((left, top, left + width, top + height))


def backdrop(source: Path, tint: tuple[float, float, float]) -> Image.Image:
    image = Image.open(source).convert("RGB")
    image = cover(image, 1280, 720)
    image = image.filter(ImageFilter.GaussianBlur(16))
    image = ImageEnhance.Brightness(image).enhance(0.42)
    image = ImageEnhance.Color(image).enhance(0.72)
    pixels = image.load()
    for y in range(image.height):
        for x in range(image.width):
            r, g, b = pixels[x, y]
            pixels[x, y] = (
                min(255, int(r * tint[0])),
                min(255, int(g * tint[1])),
                min(255, int(b * tint[2])),
            )
    return image


TINTS = {
    1: (1.06, 0.96, 0.82),   # dust and sodium light
    2: (0.82, 0.92, 1.06),   # cold server halls
    3: (1.08, 0.88, 0.76),   # burnt city
    4: (0.90, 1.02, 0.86),   # eco village
}


def make_vignette(width: int = 1280, height: int = 720) -> Image.Image:
    image = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    pixels = image.load()
    cx, cy = width * 0.5, height * 0.5
    for y in range(height):
        ny = (y - cy) / (height * 0.5)
        for x in range(width):
            nx = (x - cx) / (width * 0.5)
            # ellipse: keep the whole board readable, only feather the edges
            d = (nx * nx * 0.78 + ny * ny * 1.12) ** 0.5
            a = max(0.0, min(1.0, (d - 0.72) / 0.30))
            a = a * a * (3.0 - 2.0 * a) * 0.72
            if a > 0.002:
                pixels[x, y] = (8, 7, 5, int(a * 255))
    return image


def main() -> None:
    made = 0
    for act in range(1, 5):
        source = GEN / f"path_{act}.jpg"
        if source.exists():
            backdrop(source, TINTS[act]).save(
                GEN / f"backdrop_path_{act}.jpg", quality=82, optimize=True
            )
            made += 1
    for act in range(1, 4):
        source = GEN / f"boss_{act}.jpg"
        if source.exists():
            backdrop(source, TINTS[act]).save(
                GEN / f"backdrop_boss_{act}.jpg", quality=82, optimize=True
            )
            made += 1
    make_vignette().save(GEN / "map_vignette.png", optimize=True)
    print(f"backdrops: {made}, vignette: assets/gen/map_vignette.png")


if __name__ == "__main__":
    main()
