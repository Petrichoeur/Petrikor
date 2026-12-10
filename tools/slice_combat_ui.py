#!/usr/bin/env python3
"""Découpe les 4 planches UI de combat en assets RGBA prêts pour Godot.

Sources (2720x1530, fond transparent) :
    beautifyassets/hud.png
    beautifyassets/ressources.png
    beautifyassets/boutoncombat.png
    beautifyassets/cadre.png

Sorties : assets/ui/combat/*.png (rognés, 2 px de marge), manifest.json et
une planche de contrôle sur fond sombre quadrillé dans
/tmp/opencode/combat_ui_extracted.png.

La détection se fait sur le canal alpha (seuil 8) avec une dilatation 3x3 qui
recoller les sous-blocs d'un même élément. Les poussières (aire < 300 px) sont
ignorées. Pour ``cadre.png``, le cadre neutre est volontairement interrompu en
plusieurs morceaux : la détection automatique ne donne pas 5 composantes, on
utilise alors les boîtes manuelles mesurées plus bas.

Usage :
    uv run --with pillow --with numpy --with opencv-python \
        python tools/slice_combat_ui.py
    python tools/slice_combat_ui.py --src-dir beautifyassets --out assets/ui/combat
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import subprocess
import sys
from pathlib import Path

try:
    import cv2
    import numpy as np
    from PIL import Image, ImageDraw, ImageFont
except ModuleNotFoundError:  # dépendances fournies par uv
    if os.environ.get("PETRIKOR_COMBAT_UI_BOOTSTRAPPED") == "1":
        raise
    os.environ["PETRIKOR_COMBAT_UI_BOOTSTRAPPED"] = "1"
    cmd = [
        "uv", "run", "--quiet",
        "--with", "pillow", "--with", "numpy", "--with", "opencv-python",
        "python", str(Path(__file__).resolve()), *sys.argv[1:],
    ]
    try:
        raise SystemExit(subprocess.call(cmd))
    except FileNotFoundError:
        sys.exit(
            "Pillow/numpy/opencv manquants et `uv` introuvable.\n"
            "Lance : uv run --with pillow --with numpy --with opencv-python "
            "python tools/slice_combat_ui.py"
        )

ROOT = Path(__file__).resolve().parent.parent
DEFAULT_SRC = ROOT / "beautifyassets"
DEFAULT_OUT = ROOT / "assets" / "ui" / "combat"
DEFAULT_CONTACT = Path("/tmp/opencode/combat_ui_extracted.png")

ALPHA_THRESHOLD = 8       # alpha <= 8 -> fond totalement transparent
MIN_COMPONENT_AREA = 300  # poussières / bruit de compression
PAD = 2                   # marge transparente autour de chaque asset

# Ordre attendu des composantes, ligne par ligne (tri par x dans chaque ligne).
# Les bornes sont desordonnées en y : [y_min, y_max).
SHEETS = [
    {
        "file": "hud.png",
        "bands": [(-1, 650), (650, 950), (950, 1150), (1150, 99999)],
        "names": [
            ["enemy_header"],
            ["hp_frame", "badge_elite", "badge_tag"],
            ["hp_fill_red", "hp_fill_green"],
            ["hud_bar_player", "hud_bar_turn"],
        ],
    },
    {
        "file": "ressources.png",
        "bands": [(-1, 500), (500, 900), (900, 99999)],
        "names": [
            ["icon_gpu", "icon_npu", "icon_cpu", "pill_gpu", "pill_npu", "pill_cpu"],
            ["intent_attack", "intent_shield", "intent_buff", "intent_debuff",
             "icon_draw", "icon_discard"],
            ["stat_cost", "stat_attack", "stat_hp", "stat_armor",
             "mini_plate_a", "mini_plate_b"],
        ],
    },
    {
        "file": "boutoncombat.png",
        "bands": [(-1, 650), (650, 1000), (1000, 99999)],
        "names": [
            ["btn_end_turn_normal", "btn_end_turn_hover", "btn_end_turn_round"],
            ["btn_sec_normal", "btn_sec_hover", "btn_arrow_left",
             "btn_arrow_right", "btn_journal", "btn_rules"],
            ["banner_hint"],
        ],
    },
]

# Boîtes de secours mesurées sur les planches (rectangles serrés, sans marge).
# Utilisées quand la détection auto ne tombe pas sur le nombre attendu.
MANUAL = {
    "cadre.png": {
        "slot_neutral": (97, 424, 473, 687),
        "slot_active": (628, 415, 494, 703),
        "slot_enemy": (1172, 415, 498, 705),
        "panel_modal": (1750, 106, 878, 751),
        "panel_tooltip": (1804, 928, 750, 492),
    },
    "hud.png": {
        # Boîte de contrôle du header complet : barre principale + socle
        # octogonal + sous-bandeau d'intention. Ne pas rogner plus bas, le
        # fond autour est déjà transparent.
        "enemy_header": (298, 89, 2124, 540),
    },
}

# Zones source (x0, y0, x1, y1) dont l'alpha doit être remis à 0 après
# découpe. Vide : les planches ont déjà un fond transparent propre.
CLEAR_ALPHA: dict[str, list[tuple[int, int, int, int]]] = {}

# Marges 9-slice proposées : les icônes et boutons ronds restent en 0 (le
# centre ne doit pas être étiré), les panneaux/barres/boutons texte ont des
# marges qui préservent les ornements de coins.
NINE_PATCH = {
    "enemy_header": (90, 70, 90, 70),
    "hp_frame": (60, 40, 60, 40),
    "hp_fill_red": (40, 14, 40, 14),
    "hp_fill_green": (40, 14, 40, 14),
    "badge_elite": (60, 45, 60, 45),
    "badge_tag": (60, 45, 60, 45),
    "hud_bar_player": (60, 45, 60, 45),
    "hud_bar_turn": (60, 45, 60, 45),
    "pill_gpu": (40, 30, 40, 30),
    "pill_npu": (40, 30, 40, 30),
    "pill_cpu": (40, 30, 40, 30),
    "mini_plate_a": (30, 20, 30, 20),
    "mini_plate_b": (30, 20, 30, 20),
    "btn_end_turn_normal": (70, 50, 70, 50),
    "btn_end_turn_hover": (70, 50, 70, 50),
    "btn_sec_normal": (55, 40, 55, 40),
    "btn_sec_hover": (55, 40, 55, 40),
    "banner_hint": (80, 55, 80, 55),
    "slot_neutral": (80, 90, 80, 90),
    "slot_active": (80, 90, 80, 90),
    "slot_enemy": (80, 90, 80, 90),
    "panel_modal": (90, 80, 90, 80),
    "panel_tooltip": (80, 70, 80, 70),
}


def detect_components(path: Path) -> list[tuple[int, int, int, int]]:
    """Composantes alpha triées par ligne puis x, bbox serrées (x, y, w, h)."""
    rgba = np.asarray(Image.open(path).convert("RGBA"))
    mask = (rgba[:, :, 3] > ALPHA_THRESHOLD).astype(np.uint8) * 255
    mask = cv2.dilate(mask, np.ones((3, 3), np.uint8), iterations=1)
    count, labels, stats, _ = cv2.connectedComponentsWithStats(mask, 8)

    boxes: list[tuple[int, int, int, int]] = []
    for index in range(1, count):
        if stats[index, cv2.CC_STAT_AREA] < MIN_COMPONENT_AREA:
            continue
        region = labels == index
        ys, xs = np.nonzero(region & (rgba[:, :, 3] > ALPHA_THRESHOLD))
        if xs.size == 0:
            continue
        x0, y0 = int(xs.min()), int(ys.min())
        x1, y1 = int(xs.max()) + 1, int(ys.max()) + 1
        boxes.append((x0, y0, x1 - x0, y1 - y0))

    boxes.sort(key=lambda b: (b[1], b[0]))
    return boxes


def assign_by_bands(
    boxes: list[tuple[int, int, int, int]],
    bands: list[tuple[int, int]],
    names: list[list[str]],
) -> dict[str, tuple[int, int, int, int]] | None:
    """Associe les composantes aux noms attendus, ligne par ligne."""
    rows: list[list[tuple[int, int, int, int]]] = [[] for _ in bands]
    for box in boxes:
        cy = box[1] + box[3] / 2
        for index, (low, high) in enumerate(bands):
            if low <= cy < high:
                rows[index].append(box)
                break
        else:
            return None
    result: dict[str, tuple[int, int, int, int]] = {}
    for row, row_names in zip(rows, names):
        row.sort(key=lambda b: b[0])
        if len(row) != len(row_names):
            return None
        for name, box in zip(row_names, row):
            result[name] = box
    if len(result) != sum(len(row) for row in names):
        return None
    return result


def strip_white_border(rgba: np.ndarray) -> int:
    """Retire les composantes quasi blanches opaques qui touchent le bord."""
    rgb = rgba[:, :, :3].astype(np.int16)
    alpha = rgba[:, :, 3]
    near_white = (
        (alpha > ALPHA_THRESHOLD)
        & (rgb.min(axis=2) > 235)
        & ((rgb.max(axis=2) - rgb.min(axis=2)) < 12)
    ).astype(np.uint8)
    count, labels, stats, _ = cv2.connectedComponentsWithStats(near_white, 8)
    removed = 0
    height, width = alpha.shape
    for index in range(1, count):
        x, y, w, h, area = stats[index]
        if area < MIN_COMPONENT_AREA:
            continue
        touches = x <= 0 or y <= 0 or x + w >= width or y + h >= height
        if touches:
            alpha[labels == index] = 0
            removed += int(area)
    return removed


def crop_asset(
    rgba: np.ndarray,
    box: tuple[int, int, int, int],
    name: str,
    *,
    is_slot: bool = False,
) -> Image.Image:
    x, y, w, h = box
    height, width = rgba.shape[:2]
    x0, y0 = max(0, x - PAD), max(0, y - PAD)
    x1, y1 = min(width, x + w + PAD), min(height, y + h + PAD)
    crop = rgba[y0:y1, x0:x1].copy()

    for cx0, cy0, cx1, cy1 in CLEAR_ALPHA.get(name, ()):
        rx0, ry0 = max(0, cx0 - x0), max(0, cy0 - y0)
        rx1 = min(crop.shape[1], cx1 - x0)
        ry1 = min(crop.shape[0], cy1 - y0)
        if rx1 > rx0 and ry1 > ry0:
            crop[ry0:ry1, rx0:rx1, 3] = 0

    strip_white_border(crop)
    # Nettoie le voile résiduel (alpha 1..8) pour garantir un fond à alpha 0.
    crop[crop[:, :, 3] <= ALPHA_THRESHOLD, 3] = 0

    if is_slot:
        # Le centre d'un slot doit être parfaitement transparent. S'il restait
        # un remplissage blanc, on le vide depuis le centre (flood-fill).
        ch, cw = crop.shape[:2]
        ix0, iy0 = int(cw * 0.22), int(ch * 0.22)
        ix1, iy1 = int(cw * 0.78), int(ch * 0.78)
        interior = crop[iy0:iy1, ix0:ix1]
        if interior[:, :, 3].max(initial=0) > 0:
            white = (
                (interior[:, :, 3] > 0)
                & (interior[:, :, :3].min(axis=2) > 200)
            ).astype(np.uint8)
            n, labels = cv2.connectedComponents(white, 8)
            for index in range(1, n):
                interior[:, :, 3][labels == index] = 0

    return Image.fromarray(crop, "RGBA")


def checkerboard(width: int, height: int, cell: int = 22) -> Image.Image:
    """Damier clair : les contours et les ombres sombres restent visibles."""
    board = Image.new("RGB", (width, height), (225, 228, 232))
    draw = ImageDraw.Draw(board)
    for y in range(0, height, cell):
        for x in range(0, width, cell):
            if (x // cell + y // cell) % 2 == 0:
                draw.rectangle([x, y, x + cell - 1, y + cell - 1], fill=(168, 175, 185))
    return board


def load_font(size: int) -> ImageFont.FreeTypeFont | ImageFont.ImageFont:
    for candidate in (
        "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
        "/usr/share/fonts/TTF/DejaVuSans.ttf",
    ):
        if Path(candidate).exists():
            return ImageFont.truetype(candidate, size)
    return ImageFont.load_default()


def build_contact_sheet(entries: list[dict], images: dict[str, Image.Image], path: Path) -> None:
    columns = 5
    tile_w, tile_h, label_h = 300, 190, 42
    margin, gap = 18, 12
    rows = (len(entries) + columns - 1) // columns
    width = margin * 2 + columns * tile_w + (columns - 1) * gap
    height = margin * 2 + rows * (tile_h + label_h) + (rows - 1) * gap
    sheet = checkerboard(width, height).convert("RGBA")
    draw = ImageDraw.Draw(sheet)
    font = load_font(15)
    small = load_font(12)

    for index, entry in enumerate(entries):
        row, column = divmod(index, columns)
        cell_x = margin + column * (tile_w + gap)
        cell_y = margin + row * (tile_h + label_h + gap)
        draw.rectangle(
            [cell_x, cell_y, cell_x + tile_w - 1, cell_y + tile_h + label_h - 1],
            outline=(62, 66, 76, 255),
            fill=(246, 247, 249, 255),
        )
        image = images[entry["name"]]
        scale = min((tile_w - 16) / image.width, (tile_h - 16) / image.height, 1.0)
        preview = image.resize(
            (max(1, int(image.width * scale)), max(1, int(image.height * scale))),
            Image.LANCZOS,
        )
        px = cell_x + (tile_w - preview.width) // 2
        py = cell_y + (tile_h - preview.height) // 2
        sheet.alpha_composite(preview, (px, py))
        draw.text((cell_x + 8, cell_y + tile_h + 4), entry["name"], fill=(24, 27, 34), font=font)
        size_text = f'{entry["size"][0]}x{entry["size"][1]}'
        draw.text((cell_x + 8, cell_y + tile_h + 23), size_text, fill=(20, 92, 108), font=small)

    sheet.convert("RGB").save(path)


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1 << 20), b""):
            digest.update(chunk)
    return digest.hexdigest()


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--src-dir", type=Path, default=DEFAULT_SRC)
    parser.add_argument("--out", type=Path, default=DEFAULT_OUT)
    parser.add_argument("--contact", type=Path, default=DEFAULT_CONTACT)
    args = parser.parse_args()

    args.out.mkdir(parents=True, exist_ok=True)
    args.contact.parent.mkdir(parents=True, exist_ok=True)

    entries: list[dict] = []
    images: dict[str, Image.Image] = {}
    sources = list(SHEETS) + [{
        "file": "cadre.png",
        "bands": [],
        "names": [["slot_neutral", "slot_active", "slot_enemy",
                   "panel_modal", "panel_tooltip"]],
    }]

    for sheet in sources:
        source_path = args.src_dir / sheet["file"]
        if not source_path.exists():
            sys.exit(f"Planche introuvable : {source_path}")
        rgba = np.asarray(Image.open(source_path).convert("RGBA"))
        boxes = detect_components(source_path)
        expected = sum(len(row) for row in sheet["names"])

        manual = MANUAL.get(sheet["file"], {})
        all_names = {n for row in sheet["names"] for n in row}
        if manual and set(manual) >= all_names:
            source_boxes = dict(manual)
            mode = "manuel"
        else:
            source_boxes = assign_by_bands(boxes, sheet["bands"], sheet["names"])
            mode = "auto"
            if source_boxes is None:
                sys.exit(
                    f"{sheet['file']}: détection auto invalide "
                    f"({len(boxes)} composantes, {expected} attendues)"
                )
            if len(source_boxes) != expected:
                sys.exit(f"{sheet['file']}: {len(source_boxes)} assets != {expected}")
            if manual:
                source_boxes.update(manual)
                mode = "auto+manuel"

        for name in [n for row in sheet["names"] for n in row]:
            if name not in source_boxes:
                sys.exit(f"{sheet['file']}: pas de boîte pour {name}")
            box = source_boxes[name]
            is_slot = name.startswith("slot_")
            image = crop_asset(rgba, box, name, is_slot=is_slot)
            if image.width < 8 or image.height < 8:
                sys.exit(f"{name}: asset vide ({image.size})")
            image.save(args.out / f"{name}.png")

            left, top, right, bottom = NINE_PATCH.get(name, (0, 0, 0, 0))
            if left + right >= image.width or top + bottom >= image.height:
                sys.exit(f"{name}: marges 9-slice trop grandes pour {image.size}")

            entries.append({
                "name": name,
                "source": str(source_path.relative_to(ROOT)),
                "rect": [box[0] - PAD, box[1] - PAD, image.width, image.height],
                "size": [image.width, image.height],
                "nine_patch": {
                    "left": left, "top": top, "right": right, "bottom": bottom,
                },
            })
            images[name] = image

        print(f"{sheet['file']:18s} {len(source_boxes):2d} éléments  [{mode}]")

    # Contrôles : 41 fichiers, pas de doublon, slots vides au centre.
    expected_total = 41
    if len(entries) != expected_total:
        sys.exit(f"{len(entries)} assets extraits, {expected_total} attendus")
    hashes: dict[str, str] = {}
    for entry in entries:
        path = args.out / f"{entry['name']}.png"
        digest = sha256(path)
        if digest in hashes:
            sys.exit(f"Doublon : {entry['name']} == {hashes[digest]}")
        hashes[digest] = entry["name"]
        with Image.open(path) as check:
            if check.mode != "RGBA":
                sys.exit(f"{entry['name']}: mode {check.mode} != RGBA")
            if check.getbbox() is None:
                sys.exit(f"{entry['name']}: image entièrement transparente")

    for name in ("slot_neutral", "slot_active", "slot_enemy"):
        image = np.asarray(images[name])
        height, width = image.shape[:2]
        interior = image[int(height * 0.3):int(height * 0.7), int(width * 0.3):int(width * 0.7), 3]
        if interior.max(initial=0) != 0:
            sys.exit(f"{name}: centre non transparent (alpha {interior.max()})")

    manifest = {"assets": entries}
    manifest_path = args.out / "manifest.json"
    manifest_path.write_text(json.dumps(manifest, indent=2) + "\n")

    build_contact_sheet(entries, images, args.contact)
    print(f"Manifeste : {manifest_path}")
    print(f"Planche   : {args.contact}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
