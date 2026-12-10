#!/usr/bin/env python3
"""Découpe la planche VFX fournie en 8 sprite sheets transparentes.

La planche source (``animationFrame.jpeg``) est une grille de 8 lignes x 8
colonnes. La colonne de texte à gauche et la ligne de numéros en haut ne font
pas partie de la grille. Chaque ligne est une animation de 8 frames :

    1 gofai_attack      2 gofai_upgrade
    3 moe_attack        4 moe_upgrade
    5 dense_attack      6 dense_upgrade
    7 latent_attack     8 latent_upgrade

Sortie : ``assets/vfx/<animation>.png`` (8 frames de 256x256, 2048x256),
une planche de contrôle sur fond sombre dans ``/tmp/opencode/vfx_contact.png``
et une grille 8x8 dans ``/tmp/opencode/vfx_grid_dark.jpg``.

Le fond blanc est retiré par flood-fill depuis les bords de chaque case : seuls
les blancs *connectés au fond* deviennent transparents, les cœurs blancs des
effets sont préservés. Les pixels de bord reçoivent un alpha progressif et un
despill (retrait de la contribution blanche) pour éviter tout halo.

Usage :
    python3 tools/slice_vfx.py
    python3 tools/slice_vfx.py --src animationFrame.jpeg --out assets/vfx

Le script utilise Pillow + numpy. Si numpy n'est pas disponible dans
l'interpréteur courant, il se relance automatiquement via ``uv run`` (l'outil
utilisé par le Makefile du projet).
"""

from __future__ import annotations

import argparse
import os
import subprocess
import sys
from pathlib import Path

try:
    import numpy as np
    from PIL import Image, ImageDraw, ImageFont
except ModuleNotFoundError:  # Pillow + numpy fournis par uv
    if os.environ.get("PETRIKOR_VFX_BOOTSTRAPPED") == "1":
        raise
    os.environ["PETRIKOR_VFX_BOOTSTRAPPED"] = "1"
    cmd = [
        "uv", "run", "--quiet", "--with", "numpy", "--with", "pillow",
        "python", str(Path(__file__).resolve()), *sys.argv[1:],
    ]
    try:
        raise SystemExit(subprocess.call(cmd))
    except FileNotFoundError:
        sys.exit(
            "Pillow/numpy manquants et `uv` introuvable.\n"
            "Installe-les (python3 -m pip install pillow numpy) ou lance :\n"
            "  uv run --with numpy --with pillow python tools/slice_vfx.py"
        )

ROOT = Path(__file__).resolve().parent.parent
DEFAULT_SRC = ROOT / "animationFrame.jpeg"
DEFAULT_OUT = ROOT / "assets" / "vfx"
DEFAULT_CONTACT = Path("/tmp/opencode/vfx_contact.png")
DEFAULT_GRID = Path("/tmp/opencode/vfx_grid_dark.jpg")

FRAME_SIZE = 256
FRAME_COUNT = 8
FPS = 14

ANIMATIONS = [
    "gofai_attack",
    "gofai_upgrade",
    "moe_attack",
    "moe_upgrade",
    "dense_attack",
    "dense_upgrade",
    "latent_attack",
    "latent_upgrade",
]

# Marges retirées à l'intérieur de chaque bordure (pixels). Les bordures
# grises font ~3 px + 1 px d'anti-aliasing : 2 px suffisent à ne garder que
# l'intérieur blanc de la case.
BORDER_INSET = 2

# Marge de sécurité transparente dans la frame finale (px) et fondu des bords
# de la case source (px). Les effets qui touchent la bordure de leur case
# (laser, cylindres, rocher, grille) se dissolvent proprement au lieu d'être
# coupés net.
CONTENT_MARGIN = 10
FRAME_EDGE_FEATHER = 14

# Les 5e frames des lignes *_upgrade sont des flashs plein cadre : on les
# fond dans un halo radial pour supprimer le rectangle de fond.
FLASH_FRAME_INDEX = 4
FLASH_INNER_RADIUS = 0.60
FLASH_OUTER_RADIUS = 1.05

# Seuils du fond : blanc peu saturé. Le flood-fill ne propage que cette classe
# de pixels, donc les blancs internes (cœurs, reflets) restent opaques.
BG_MIN_CHANNEL = 236
BG_MAX_CHROMA = 18


# ---------------------------------------------------------------------------
# Détection de la grille

def _bands(counts: np.ndarray, threshold: float, gap: int = 2) -> list[tuple[int, int]]:
    """Regroupe les indices consécutifs où ``counts > threshold``."""
    indices = np.flatnonzero(counts > threshold)
    bands: list[tuple[int, int]] = []
    if indices.size == 0:
        return bands
    start = previous = int(indices[0])
    for value in indices[1:]:
        value = int(value)
        if value > previous + gap:
            bands.append((start, previous))
            start = value
        previous = value
    bands.append((start, previous))
    return bands


def detect_grid(rgb: np.ndarray) -> tuple[list[tuple[int, int]], list[tuple[int, int]]]:
    """Retourne les bandes de bordures (lignes, colonnes) de la grille 8x8.

    Les bordures sont les seules lignes/colonnes non blanches qui traversent
    presque toute la planche. Les traits d'art et le texte sont plus courts et
    sont éliminés par le seuil (70 % de la dimension).
    """
    gray = rgb.mean(axis=2)
    non_white = gray < 235
    height, width = gray.shape

    row_counts = non_white.sum(axis=1)
    column_counts = non_white.sum(axis=0)
    row_bands = _bands(row_counts, 0.70 * width)
    column_bands = _bands(column_counts, 0.70 * height)

    if len(row_bands) != 2 * FRAME_COUNT or len(column_bands) != 2 * FRAME_COUNT:
        raise RuntimeError(
            "Grille inattendue : %d bandes de lignes, %d bandes de colonnes "
            "(attendu %d et %d). La planche source a-t-elle changé ?"
            % (len(row_bands), len(column_bands),
               2 * FRAME_COUNT, 2 * FRAME_COUNT)
        )
    return row_bands, column_bands


def cell_rects(
    row_bands: list[tuple[int, int]], column_bands: list[tuple[int, int]]
) -> list[list[tuple[int, int, int, int]]]:
    """Boîtes (x0, y0, x1, y1) exclusives de l'intérieur de chaque case."""
    rects: list[list[tuple[int, int, int, int]]] = []
    for row in range(FRAME_COUNT):
        top = row_bands[2 * row]
        bottom = row_bands[2 * row + 1]
        y0 = top[1] + 1 + BORDER_INSET
        y1 = bottom[0] - 1 - BORDER_INSET
        line: list[tuple[int, int, int, int]] = []
        for column in range(FRAME_COUNT):
            left = column_bands[2 * column]
            right = column_bands[2 * column + 1]
            x0 = left[1] + 1 + BORDER_INSET
            x1 = right[0] - 1 - BORDER_INSET
            line.append((x0, y0, x1, y1))
        rects.append(line)
    return rects


# ---------------------------------------------------------------------------
# Transparence

def _flood_background(background_like: np.ndarray) -> np.ndarray:
    """Composantes de ``background_like`` connectées aux bords de la case."""
    height, width = background_like.shape
    reached = np.zeros_like(background_like, dtype=bool)
    stack: list[tuple[int, int]] = []

    def push(y: int, x: int) -> None:
        if background_like[y, x] and not reached[y, x]:
            reached[y, x] = True
            stack.append((y, x))

    for x in range(width):
        push(0, x)
        push(height - 1, x)
    for y in range(height):
        push(y, 0)
        push(y, width - 1)

    while stack:
        y, x = stack.pop()
        if y > 0:
            push(y - 1, x)
        if y + 1 < height:
            push(y + 1, x)
        if x > 0:
            push(y, x - 1)
        if x + 1 < width:
            push(y, x + 1)
    return reached


def _dilate(mask: np.ndarray, radius: int = 2) -> np.ndarray:
    out = mask.copy()
    for _ in range(radius):
        padded = np.pad(out, 1, mode="constant", constant_values=False)
        out = (
            padded[1:-1, 1:-1]
            | padded[:-2, 1:-1]
            | padded[2:, 1:-1]
            | padded[1:-1, :-2]
            | padded[1:-1, 2:]
        )
    return out


def _color_bleed(rgb: np.ndarray, alpha: np.ndarray, steps: int = 10) -> np.ndarray:
    """Étale les couleurs opaques sous les pixels transparents.

    Évite les franges sombres/blanches quand le moteur interpole les bords de
    la texture (filtrage linéaire) ou lors du redimensionnement LANCZOS.
    """
    filled = rgb.copy()
    known = alpha > 0
    if not known.any():
        return filled
    for _ in range(steps):
        grew = known.copy()
        for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            shifted_rgb = np.roll(filled, (dy, dx), axis=(0, 1))
            shifted_known = np.roll(known, (dy, dx), axis=(0, 1))
            take = (~known) & shifted_known
            if take.any():
                filled[take] = shifted_rgb[take]
                grew |= take
        known = grew
        if known.all():
            break
    return filled


def cutout(rgb: np.ndarray) -> np.ndarray:
    """RGB uint8 -> RGBA uint8, fond blanc connecté rendu transparent."""
    height, width = rgb.shape[:2]
    minimum = rgb.min(axis=2)
    maximum = rgb.max(axis=2)
    background_like = (minimum >= BG_MIN_CHANNEL) & ((maximum - minimum) <= BG_MAX_CHROMA)

    background = _flood_background(background_like)
    alpha = np.full((height, width), 255, dtype=np.uint8)

    # Bande de 2 px autour du fond : alpha progressif + despill. Les blancs
    # internes ne sont pas dans cette bande et restent donc opaques.
    edge_band = _dilate(background, radius=2) & ~background
    edge_min = minimum.astype(np.int16)
    edge_alpha = np.clip(255 - edge_min, 0, 255).astype(np.uint8)

    alpha[background] = 0
    alpha[edge_band] = edge_alpha[edge_band]

    # Despill : P = a*F + (1-a)*blanc -> F = (P - (1-a)*255) / a.
    edge = edge_band & (alpha > 0)
    if edge.any():
        a = alpha[edge].astype(np.float32) / 255.0
        pixels = rgb[edge].astype(np.float32)
        white_part = (1.0 - a)[:, None] * 255.0
        unpremultiplied = (pixels - white_part) / np.maximum(a, 0.03)[:, None]
        unpremultiplied = np.clip(unpremultiplied, 0, 255)
        unpremultiplied[alpha[edge] < 8] = 0
        rgb = rgb.copy()
        rgb[edge] = unpremultiplied.astype(np.uint8)

    # Les pixels totalement transparents n'ont pas de couleur utile : on les
    # remplit par diffusion des couleurs voisines.
    rgb = _color_bleed(rgb, alpha)

    rgba = np.dstack([rgb, alpha])
    return rgba


# ---------------------------------------------------------------------------
# Export

def _resize_contain(image: Image.Image, scale: float) -> Image.Image:
    width = max(1, int(round(image.width * scale)))
    height = max(1, int(round(image.height * scale)))
    return image.resize((width, height), Image.LANCZOS)


def _feather_edges(rgba: np.ndarray) -> np.ndarray:
    """Fondu alpha asymétrique des bords de la case source.

    Seuls les côtés réellement touchés par l'effet sont fondus : une fumée qui
    sort par le haut reçoit un long fondu vers le haut, tandis qu'un objet
    centré qui n'atteint pas la bordure n'est pas rogné. Les gris peu saturés
    (émetteur laser, cylindres, grille) sont fondus encore plus largement pour
    ne pas lire comme des boîtes.

    Pourcentages appliqués quand le côté est touché :
      haut 18 % (72 % pour une fumée large), bas ~10 %, côtés ~10 %.
    """
    height, width = rgba.shape[:2]
    alpha_in = rgba[:, :, 3].astype(np.float32)
    y, x = np.mgrid[0:height, 0:width]

    def smoothstep(value: np.ndarray | float) -> np.ndarray:
        t = np.clip(value, 0.0, 1.0)
        return t * t * (3.0 - 2.0 * t)

    # Un côté est "touché" si l'effet y a encore de l'alpha après le cutout.
    touch_top = alpha_in[0, :].max() > 8
    touch_bottom = alpha_in[-1, :].max() > 8
    touch_left = alpha_in[:, 0].max() > 8
    touch_right = alpha_in[:, -1].max() > 8

    # Une fumée coupée par le haut de la case laisse une ligne horizontale
    # très visible. Elle est large (20-60 % de la largeur) mais pas pleine
    # largeur : on la dissout sur les deux tiers supérieurs. Un pic étroit ou
    # un panneau plein cadre reçoit un fondu plus court.
    top_coverage = float((alpha_in[0, :] > 8).mean())
    if touch_top and 0.20 <= top_coverage <= 0.60:
        top = 0.72 * height
    elif touch_top:
        top = 0.18 * height
    else:
        top = 1.0
    bottom = 0.10 * height if touch_bottom else 1.0
    left = 0.10 * width if touch_left else 1.0
    right = 0.10 * width if touch_right else 1.0

    dy_top = (y + 0.5) / max(1.0, top)
    dy_bottom = (height - 0.5 - y) / max(1.0, bottom)
    dx_left = (x + 0.5) / max(1.0, left)
    dx_right = (width - 0.5 - x) / max(1.0, right)
    alpha = alpha_in * smoothstep(np.minimum(np.minimum(dx_left, dx_right),
                                             np.minimum(dy_top, dy_bottom)))

    # Fondu renforcé des gris de bord (tous côtés, 44 px).
    rgb = rgba[:, :, :3].astype(np.int16)
    chroma = rgb.max(axis=2) - rgb.min(axis=2)
    gray = np.clip((40.0 - chroma) / 20.0, 0.0, 1.0)
    distance = np.minimum(
        np.minimum(x + 0.5, width - 0.5 - x),
        np.minimum(y + 0.5, height - 0.5 - y),
    )
    alpha *= 1.0 - gray * (1.0 - smoothstep(distance / 44.0))

    result = rgba.copy()
    result[:, :, 3] = np.clip(alpha, 0, 255).astype(np.uint8)
    return result


def _soft_shape_mask(
    frame: Image.Image,
    capsule: bool = False,
    content_size: tuple[int, int] | None = None,
) -> Image.Image:
    """Casse la silhouette rectangulaire de la frame.

    - ``capsule`` : beams/chaînes horizontales (gofai/moe attack), fondu aux
      extrémités et léger fondu haut/bas.
    - sinon : halo elliptique centré sur l'effet, pour que le glow se fonde
      dans le fond au lieu de s'arrêter sur un bord de case.

    Une frame dont le contenu remplit toute la case (panneau de données,
    explosion plein cadre) passe en radial même dans une animation "capsule".
    """
    rgba = np.asarray(frame).copy()
    height, width = rgba.shape[:2]
    y, x = np.mgrid[0:height, 0:width]
    if capsule and content_size is not None:
        alpha = rgba[:, :, 3]
        ys, xs = np.where(alpha > 8)
        if len(xs):
            box_w = int(xs.max() - xs.min() + 1)
            box_h = int(ys.max() - ys.min() + 1)
            content_w, content_h = content_size
            if box_h >= 0.90 * content_h and box_w >= 0.60 * content_w:
                capsule = False
    if capsule:
        # Le contenu commence à CONTENT_MARGIN px : le fondu part de là pour
        # que l'extrémité coupée de la case soit déjà transparente.
        margin = CONTENT_MARGIN - 2
        dx = (np.minimum(x + 0.5, width - 0.5 - x) - margin) / (0.16 * width)
        dy = (np.minimum(y + 0.5, height - 0.5 - y) - margin) / (0.10 * height)
        t = np.clip(np.minimum(dx, dy), 0.0, 1.0)
        mask = t * t * (3.0 - 2.0 * t)
    else:
        # Ellipse cadrée sur la zone utile (236x139) : les bords de case
        # tombent à alpha ~0, le cœur de l'effet reste net.
        nx = (x - (width - 1) * 0.5) / (0.50 * width)
        ny = (y - height * 0.53) / (0.34 * height)
        radius = np.sqrt(nx * nx + ny * ny)
        t = np.clip((radius - 0.65) / (0.95 - 0.65), 0.0, 1.0)
        smooth = t * t * (3.0 - 2.0 * t)
        mask = 1.0 - smooth
    rgba[:, :, 3] = (rgba[:, :, 3].astype(np.float32) * mask).astype(np.uint8)
    return Image.fromarray(rgba, "RGBA")


def _frame_edge_fade(frame: Image.Image, feather: int = FRAME_EDGE_FEATHER) -> Image.Image:
    """Sécurité finale : plus aucun pixel opaque ne touche le bord de la frame."""
    rgba = np.asarray(frame).copy()
    height, width = rgba.shape[:2]
    y, x = np.mgrid[0:height, 0:width]
    distance = np.minimum(
        np.minimum(x + 0.5, width - 0.5 - x),
        np.minimum(y + 0.5, height - 0.5 - y),
    )
    t = np.clip(distance / max(1, feather), 0.0, 1.0)
    smooth = t * t * (3.0 - 2.0 * t)
    rgba[:, :, 3] = (rgba[:, :, 3].astype(np.float32) * smooth).astype(np.uint8)
    return Image.fromarray(rgba, "RGBA")


def _radial_flash_fade(
    frame: Image.Image,
    inner: float = FLASH_INNER_RADIUS,
    outer: float = FLASH_OUTER_RADIUS,
) -> Image.Image:
    """Fond radial doux pour les frames de flash plein cadre.

    Le rectangle de fond (vert/cyan/orange/violet) disparaît au profit d'un
    halo circulaire centré, sans bord dur.
    """
    rgba = np.asarray(frame).copy()
    height, width = rgba.shape[:2]
    y, x = np.mgrid[0:height, 0:width]
    nx = (x - (width - 1) / 2.0) / max(1.0, width / 2.0)
    ny = (y - (height - 1) / 2.0) / max(1.0, height / 2.0)
    radius = np.sqrt(nx * nx + ny * ny)
    t = np.clip((radius - inner) / max(0.001, outer - inner), 0.0, 1.0)
    smooth = t * t * (3.0 - 2.0 * t)
    rgba[:, :, 3] = (rgba[:, :, 3].astype(np.float32) * (1.0 - smooth)).astype(np.uint8)
    return Image.fromarray(rgba, "RGBA")


def build_sheets(
    source: Path, out_dir: Path
) -> tuple[list[tuple[str, Image.Image]], dict[str, object]]:
    image = Image.open(source).convert("RGB")
    rgb = np.asarray(image)
    row_bands, column_bands = detect_grid(rgb)
    rects = cell_rects(row_bands, column_bands)

    cell_widths = [x1 - x0 for line in rects for (x0, _, x1, _) in line]
    cell_heights = [y1 - y0 for line in rects for (_, y0, _, y1) in line]
    max_width = max(cell_widths)
    max_height = max(cell_heights)
    usable = FRAME_SIZE - 2 * CONTENT_MARGIN
    scale = usable / float(max(max_width, max_height))
    content_w = usable
    content_h = int(round(max_height * scale))

    out_dir.mkdir(parents=True, exist_ok=True)
    sheets: list[tuple[str, Image.Image]] = []
    for order, name in enumerate(ANIMATIONS):
        sheet = Image.new("RGBA", (FRAME_SIZE * FRAME_COUNT, FRAME_SIZE), (0, 0, 0, 0))
        is_upgrade_row = order % 2 == 1
        is_capsule = name in ("gofai_attack", "moe_attack")
        for index, rect in enumerate(rects[order]):
            x0, y0, x1, y1 = rect
            cell = image.crop((x0, y0, x1, y1))
            rgba = cutout(np.asarray(cell))
            is_flash = is_upgrade_row and index == FLASH_FRAME_INDEX
            if not is_flash:
                rgba = _feather_edges(rgba)
            frame = Image.fromarray(rgba, "RGBA")
            frame = _resize_contain(frame, scale)
            if is_flash:
                # Flash plein cadre : le fondu radial se juge sur la frame
                # source, sinon le panneau garde ses coins.
                frame = _radial_flash_fade(frame)
                frame = _frame_edge_fade(frame)
                px = index * FRAME_SIZE + (FRAME_SIZE - frame.width) // 2
                py = (FRAME_SIZE - frame.height) // 2
                sheet.alpha_composite(frame, (px, py))
                continue
            canvas = Image.new("RGBA", (FRAME_SIZE, FRAME_SIZE), (0, 0, 0, 0))
            canvas.alpha_composite(
                frame,
                ((FRAME_SIZE - frame.width) // 2, (FRAME_SIZE - frame.height) // 2),
            )
            canvas = _soft_shape_mask(
                canvas, capsule=is_capsule, content_size=(content_w, content_h)
            )
            canvas = _frame_edge_fade(canvas)
            sheet.alpha_composite(canvas, (index * FRAME_SIZE, 0))
        path = out_dir / (name + ".png")
        sheet.save(path, optimize=True)
        sheets.append((name, sheet.copy()))
        print(f"  {path.relative_to(ROOT) if path.is_relative_to(ROOT) else path}"
              f"  {sheet.width}x{sheet.height}")

    info: dict[str, object] = {
        "source_size": image.size,
        "row_bands": row_bands,
        "column_bands": column_bands,
        "cell_width": max_width,
        "cell_height": max_height,
        "scale": scale,
    }
    return sheets, info


def build_contact(sheets: list[tuple[str, Image.Image]], path: Path) -> None:
    tile = 144
    label_width = 150
    gap = 8
    margin = 16
    width = margin * 2 + label_width + FRAME_COUNT * (tile + gap) - gap
    height = margin * 2 + len(sheets) * (tile + gap) - gap
    contact = Image.new("RGB", (width, height), (18, 16, 13))
    draw = ImageDraw.Draw(contact)

    font_path = ROOT / "assets" / "fonts" / "NotoSans-Bold.ttf"
    try:
        font = ImageFont.truetype(str(font_path), 12)
    except OSError:
        font = ImageFont.load_default()

    for row, (name, sheet) in enumerate(sheets):
        y = margin + row * (tile + gap)
        draw.text((margin, y + tile // 2 - 8), name, font=font, fill=(233, 221, 196))
        for index in range(FRAME_COUNT):
            frame = sheet.crop((index * FRAME_SIZE, 0,
                                (index + 1) * FRAME_SIZE, FRAME_SIZE))
            frame = frame.resize((tile, tile), Image.LANCZOS)
            x = margin + label_width + index * (tile + gap)
            contact.paste(frame, (x, y), frame)
            draw.rectangle((x, y, x + tile - 1, y + tile - 1),
                           outline=(55, 48, 37), width=1)
    path.parent.mkdir(parents=True, exist_ok=True)
    contact.save(path, optimize=True)
    print(f"  planche de contrôle : {path}")


def build_review_grid(sheets: list[tuple[str, Image.Image]], path: Path) -> None:
    """Grille 8x8 compacte, sans libellés, pour juger les silhouettes."""
    tile = 176
    gap = 4
    margin = 8
    width = margin * 2 + FRAME_COUNT * (tile + gap) - gap
    height = margin * 2 + len(sheets) * (tile + gap) - gap
    grid = Image.new("RGB", (width, height), (24, 21, 17))
    for row, (_, sheet) in enumerate(sheets):
        for index in range(FRAME_COUNT):
            frame = sheet.crop((index * FRAME_SIZE, 0,
                                (index + 1) * FRAME_SIZE, FRAME_SIZE))
            frame = frame.resize((tile, tile), Image.LANCZOS)
            x = margin + index * (tile + gap)
            y = margin + row * (tile + gap)
            grid.paste(frame, (x, y), frame)
    path.parent.mkdir(parents=True, exist_ok=True)
    grid.save(path, quality=94, subsampling=0)
    print(f"  grille de contrôle : {path}")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--src", type=Path, default=DEFAULT_SRC)
    parser.add_argument("--out", type=Path, default=DEFAULT_OUT)
    parser.add_argument("--contact", type=Path, default=DEFAULT_CONTACT)
    parser.add_argument("--grid", type=Path, default=DEFAULT_GRID)
    args = parser.parse_args()

    if not args.src.exists():
        sys.exit(f"planche introuvable : {args.src}")

    print(f"planche : {args.src}")
    sheets, info = build_sheets(args.src, args.out)
    build_contact(sheets, args.contact)
    build_review_grid(sheets, args.grid)

    rows = info["row_bands"]
    columns = info["column_bands"]
    print(
        "grille : %dx%d cases · intérieur max %dx%d px · échelle %.4f · "
        "frame %dx%d · %d FPS"
        % (
            len(rows) // 2, len(columns) // 2,
            info["cell_width"], info["cell_height"], info["scale"],
            FRAME_SIZE, FRAME_SIZE, FPS,
        )
    )


if __name__ == "__main__":
    main()
