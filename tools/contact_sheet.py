#!/usr/bin/env python3
"""Build a single contact sheet from docs/captures/*.png.

Usage: uv run --with pillow python tools/contact_sheet.py
"""

from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
CAPTURES = ROOT / "docs" / "captures"
FONTS = ROOT / "assets" / "fonts"

WIDTH = 1280
MARGIN = 24
GAP = 16
HEADER = 72
TILE_W = 288
TILE_H = 162
LABEL_H = 20
COLS = 4

BG = (20, 17, 13)
LINE = (61, 53, 40)
TEXT = (233, 221, 196)
MUTED = (163, 148, 122)
ACCENT = (217, 164, 65)


def font(name: str, size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(str(FONTS / name), size)


def main() -> None:
    files = sorted(
        p for p in CAPTURES.glob("*.png") if p.name != "00_planche.png"
    )
    if not files:
        print("aucune capture")
        return

    rows = math.ceil(len(files) / COLS)
    height = HEADER + rows * (TILE_H + LABEL_H) + (rows - 1) * GAP + MARGIN
    sheet = Image.new("RGB", (WIDTH, height), BG)
    draw = ImageDraw.Draw(sheet)

    title_font = font("NotoSerif-Bold.ttf", 28)
    sub_font = font("NotoSans-Regular.ttf", 12)
    label_font = font("NotoSans-Bold.ttf", 11)

    draw.text((MARGIN, 18), "PETRIKOR — planche de captures", font=title_font, fill=TEXT)
    draw.text(
        (MARGIN, 52),
        f"{len(files)} écrans · 1280 × 720 · générés par make shots",
        font=sub_font,
        fill=MUTED,
    )
    draw.line((MARGIN, 66, WIDTH - MARGIN, 66), fill=LINE, width=1)
    draw.line((MARGIN, 66, MARGIN + 64, 66), fill=ACCENT, width=2)

    for index, path in enumerate(files):
        col = index % COLS
        row = index // COLS
        x = MARGIN + col * (TILE_W + GAP)
        y = HEADER + row * (TILE_H + LABEL_H + GAP)
        with Image.open(path) as source:
            image = source.convert("RGB")
            image.thumbnail((TILE_W, TILE_H), Image.LANCZOS)
            # every capture is 16:9, but keep the tile clean if one is not
            canvas = Image.new("RGB", (TILE_W, TILE_H), (10, 9, 7))
            canvas.paste(image, ((TILE_W - image.width) // 2, (TILE_H - image.height) // 2))
        sheet.paste(canvas, (x, y))
        draw.rectangle((x, y, x + TILE_W - 1, y + TILE_H - 1), outline=LINE)
        draw.text((x + 2, y + TILE_H + 4), path.stem, font=label_font, fill=TEXT)

    out = CAPTURES / "00_planche.png"
    sheet.save(out, optimize=True)
    print(f"planche: {out} ({len(files)} captures)")


if __name__ == "__main__":
    main()
