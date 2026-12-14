#!/usr/bin/env python3
"""Automated sprite sheet slicer for Lethal Beat — GOFAI Edition.

- Sheets 1, 2, 4, 6, 7: exact 4x4 grids with tight alpha trimming (preserving centering option).
- Sheets 3, 5, 8: alpha connected-component / morphological bounding-box extraction
  grouped cleanly into logical rows and columns, with semantic filenames + manifest.json.

Outputs all sliced PNGs into `gofai/sliced/` and writes `gofai/sliced/manifest.json`.
"""

from __future__ import annotations

import json
from collections import deque
from pathlib import Path
import numpy as np
from PIL import Image

GOFAI_DIR = Path(__file__).resolve().parent.parent
SLICED_DIR = GOFAI_DIR / "sliced"

# Semantic names for the regular 4x4 grids (row-major: r*4 + c)
GRID_4X4_NAMES: dict[str, list[str]] = {
    "planche_1": [
        # Row 1: paddle forms
        "player_hammer_std",
        "player_hammer_wide",
        "player_hammer_compact",
        "player_hammer_defensive",
        # Row 2: 4-frame rhythmic green swing
        "player_swing_0",
        "player_swing_1",
        "player_swing_2",
        "player_swing_3",
        # Row 3: 2-frame amber overdrive dash + 2-frame offbeat charged swing
        "player_dash_0",
        "player_dash_1",
        "player_overclock_0",
        "player_overclock_1",
        # Row 4: hex shield, parry impact, red glitch miss, idle
        "player_shield",
        "player_parry",
        "player_miss",
        "player_idle",
    ],
    "planche_2": [
        # Row 1: Tier 1 binary green orb
        "ball_t1_0", "ball_t1_1", "ball_t1_2", "ball_t1_3",
        # Row 2: Tier 2 boolean cyan octahedron
        "ball_t2_0", "ball_t2_1", "ball_t2_2", "ball_t2_3",
        # Row 3: Tier 3 amber vacuum tube core
        "ball_t3_0", "ball_t3_1", "ball_t3_2", "ball_t3_3",
        # Row 4: Tier 4 red plasma overclock core
        "ball_t4_0", "ball_t4_1", "ball_t4_2", "ball_t4_3",
    ],
    "planche_4": [
        # Row 1: logic gates
        "target_gate_and", "target_gate_or", "target_gate_xor", "target_gate_not",
        # Row 2: punchcards (intact, cracked, broken, shards)
        "target_card_0", "target_card_1", "target_card_2", "target_card_3",
        # Row 3: IF/THEN decision tree crystals
        "target_tree_0", "target_tree_1", "target_tree_2", "target_tree_3",
        # Row 4: truth-table armored cubes + magnetic tape bumper
        "target_cube_0", "target_cube_1", "target_cube_2", "target_bumper_tape",
    ],
    "planche_6": [
        # Row 1: hit-stop impact bursts
        "vfx_hit_green", "vfx_hit_amber", "vfx_hit_red", "vfx_hit_crit",
        # Row 2: circular BPM shockwaves (4 frames)
        "vfx_wave_0", "vfx_wave_1", "vfx_wave_2", "vfx_wave_3",
        # Row 3: circuit lightning arcs
        "vfx_arc_0", "vfx_arc_1", "vfx_arc_2", "vfx_arc_3",
        # Row 4: debris, punchcard shards, parry stars, CRT glitch wave
        "vfx_debris", "vfx_card_shards", "vfx_parry_stars", "vfx_glitch_wave",
    ],
    "planche_7": [
        # Row 1
        "pup_gold_card", "pup_vacuum_tube", "pup_chip_shield", "pup_decision_tree",
        # Row 2
        "pup_tape_magnet", "pup_quartz_slow", "pup_floppy_heal", "pup_logic_key",
        # Row 3
        "pup_battery", "pup_bug_malus", "pup_lambda_gear", "pup_card_stack",
        # Row 4
        "pup_ifthen_chip", "pup_nixie_tube", "pup_dip_chip", "pup_mini_crt",
    ],
}


def dilate_mask(mask: np.ndarray, radius: int) -> np.ndarray:
    """Fast box dilation using sliding window on a boolean 2D array."""
    if radius <= 0:
        return mask
    h, w = mask.shape
    # Horizontal dilation
    cs = np.pad(mask.astype(np.int32), ((0, 0), (radius + 1, radius)), mode="constant")
    cs = np.cumsum(cs, axis=1)
    horiz = (cs[:, 2 * radius + 1 :] - cs[:, : -2 * radius - 1]) > 0
    # Vertical dilation
    cs2 = np.pad(horiz.astype(np.int32), ((radius + 1, radius), (0, 0)), mode="constant")
    cs2 = np.cumsum(cs2, axis=0)
    vert = (cs2[2 * radius + 1 :, :] - cs2[: -2 * radius - 1, :]) > 0
    return vert


def find_components(mask: np.ndarray, min_area: int = 150) -> list[tuple[int, int, int, int]]:
    """Find 4-connected components on a downsampled mask for speed, return (x0, y0, x1, y1)."""
    h, w = mask.shape
    visited = np.zeros((h, w), dtype=bool)
    boxes: list[tuple[int, int, int, int]] = []
    ys, xs = np.nonzero(mask)
    for y0, x0 in zip(ys.tolist(), xs.tolist()):
        if visited[y0, x0]:
            continue
        q = deque([(y0, x0)])
        visited[y0, x0] = True
        min_x = max_x = x0
        min_y = max_y = y0
        count = 0
        while q:
            cy, cx = q.popleft()
            count += 1
            if cx < min_x: min_x = cx
            if cx > max_x: max_x = cx
            if cy < min_y: min_y = cy
            if cy > max_y: max_y = cy
            for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
                if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and not visited[ny, nx]:
                    visited[ny, nx] = True
                    q.append((ny, nx))
        if count >= min_area:
            boxes.append((min_x, min_y, max_x + 1, max_y + 1))
    return boxes


def tighten_box(alpha: np.ndarray, box: tuple[int, int, int, int], pad: int = 2) -> tuple[int, int, int, int]:
    x0, y0, x1, y1 = box
    h, w = alpha.shape
    sub = alpha[y0:y1, x0:x1] > 12
    ys, xs = np.nonzero(sub)
    if len(xs) == 0:
        return box
    nx0 = max(0, x0 + int(xs.min()) - pad)
    ny0 = max(0, y0 + int(ys.min()) - pad)
    nx1 = min(w, x0 + int(xs.max()) + 1 + pad)
    ny1 = min(h, y0 + int(ys.max()) + 1 + pad)
    return (nx0, ny0, nx1, ny1)


def merge_overlapping_or_close(boxes: list[tuple[int, int, int, int]], gap: int = 8) -> list[tuple[int, int, int, int]]:
    changed = True
    cur = list(boxes)
    while changed:
        changed = False
        out: list[tuple[int, int, int, int]] = []
        used = [False] * len(cur)
        for i in range(len(cur)):
            if used[i]:
                continue
            ax0, ay0, ax1, ay1 = cur[i]
            used[i] = True
            for j in range(i + 1, len(cur)):
                if used[j]:
                    continue
                bx0, by0, bx1, by1 = cur[j]
                if not (ax1 + gap < bx0 or bx1 + gap < ax0 or ay1 + gap < by0 or by1 + gap < ay0):
                    ax0 = min(ax0, bx0)
                    ay0 = min(ay0, by0)
                    ax1 = max(ax1, bx1)
                    ay1 = max(ay1, by1)
                    used[j] = True
                    changed = True
            out.append((ax0, ay0, ax1, ay1))
        cur = out
    return cur


def sort_boxes_into_rows(boxes: list[tuple[int, int, int, int]], row_tol: float = 0.55) -> list[list[tuple[int, int, int, int]]]:
    """Group bounding boxes into visual rows (top-to-bottom), then left-to-right."""
    if not boxes:
        return []
    # Sort by vertical center
    by_y = sorted(boxes, key=lambda b: (b[1] + b[3]) * 0.5)
    rows: list[list[tuple[int, int, int, int]]] = []
    for b in by_y:
        cy = (b[1] + b[3]) * 0.5
        bh = b[3] - b[1]
        placed = False
        for row in rows:
            # Compare against average vertical band of row
            ry0 = min(r[1] for r in row)
            ry1 = max(r[3] for r in row)
            rcy = (ry0 + ry1) * 0.5
            rh = ry1 - ry0
            if abs(cy - rcy) <= max(bh, rh) * row_tol:
                row.append(b)
                placed = True
                break
        if not placed:
            rows.append([b])
    # Sort each row left-to-right, and rows top-to-bottom
    rows.sort(key=lambda r: min(b[1] for b in r))
    for r in rows:
        r.sort(key=lambda b: b[0])
    return rows


def slice_grid_4x4(sheet_name: str, img: Image.Image, out_dir: Path) -> dict[str, dict]:
    w, h = img.size
    cw, ch = w // 4, h // 4
    alpha = np.array(img.getchannel("A"))
    names = GRID_4X4_NAMES[sheet_name]
    entries: dict[str, dict] = {}
    sheet_out = out_dir / sheet_name
    sheet_out.mkdir(parents=True, exist_ok=True)
    for idx, name in enumerate(names):
        r, c = divmod(idx, 4)
        box = (c * cw, r * ch, (c + 1) * cw, (r + 1) * ch)
        tight = tighten_box(alpha, box, pad=4)
        crop = img.crop(tight)
        rel_path = f"{sheet_name}/{name}.png"
        crop.save(out_dir / rel_path)
        entries[name] = {
            "path": f"res://gofai/sliced/{rel_path}",
            "w": crop.width,
            "h": crop.height,
            "sheet": sheet_name,
            "row": r,
            "col": c,
        }
    return entries


def slice_irregular(
    sheet_name: str,
    img: Image.Image,
    out_dir: Path,
    dilate_px: int = 10,
    merge_gap: int = 8,
    min_area: int = 120,
    row_names: list[list[str]] | None = None,
) -> dict[str, dict]:
    """Slice an irregular sprite sheet via downsampled morphological CC detection."""
    alpha = np.array(img.getchannel("A"))
    scale = 2  # 2048 -> 1024 for fast, accurate CC
    small = (alpha[::scale, ::scale] > 16)
    dilated = dilate_mask(small, max(1, dilate_px // scale))
    raw_boxes = find_components(dilated, min_area=max(20, min_area // (scale * scale)))
    # Scale back up and tighten on full-res alpha
    full_boxes = [
        (b[0] * scale, b[1] * scale, min(img.width, b[2] * scale), min(img.height, b[3] * scale))
        for b in raw_boxes
    ]
    full_boxes = [tighten_box(alpha, b, pad=2) for b in full_boxes]
    full_boxes = merge_overlapping_or_close(full_boxes, gap=merge_gap)
    full_boxes = [tighten_box(alpha, b, pad=4) for b in full_boxes]
    # Filter tiny stray specks (< 24px in both dims)
    full_boxes = [b for b in full_boxes if (b[2] - b[0]) >= 24 or (b[3] - b[1]) >= 24]

    rows = sort_boxes_into_rows(full_boxes)
    sheet_out = out_dir / sheet_name
    sheet_out.mkdir(parents=True, exist_ok=True)
    entries: dict[str, dict] = {}
    for r_idx, row in enumerate(rows):
        for c_idx, box in enumerate(row):
            if row_names and r_idx < len(row_names) and c_idx < len(row_names[r_idx]):
                name = row_names[r_idx][c_idx]
            else:
                name = f"{sheet_name}_r{r_idx}_c{c_idx}"
            crop = img.crop(box)
            rel_path = f"{sheet_name}/{name}.png"
            crop.save(out_dir / rel_path)
            entries[name] = {
                "path": f"res://gofai/sliced/{rel_path}",
                "w": crop.width,
                "h": crop.height,
                "sheet": sheet_name,
                "row": r_idx,
                "col": c_idx,
                "bbox": list(box),
            }
    print(f"  [{sheet_name}] detected {len(rows)} rows, {len(entries)} sprites: {[len(r) for r in rows]}")
    return entries


PLANCHE_3_NAMES = [
    ["boss_crt_calm", "boss_crt_calc", "boss_crt_angry", "boss_crt_destroyed"],
    ["boss_arm_left", "boss_arm_right", "boss_arm_guard", "boss_arm_parry", "boss_arm_shock", "boss_arm_dmg1", "boss_arm_dmg2"],
    ["drone_idle", "drone_spin1", "drone_spin2", "drone_spin3", "drone_shield", "drone_fire", "drone_hit", "drone_explode"],
    ["turret_idle", "turret_active", "turret_overload", "turret_beam_pair", "turret_cracked", "turret_broken", "turret_rubble"],
    ["proj_green", "proj_amber", "proj_fireball", "proj_ember", "proj_spark_sm", "proj_spark_lg", "proj_ring_green", "proj_ring_amber"],
    ["enemy_paddle_and", "enemy_paddle_or", "enemy_paddle_mag", "enemy_paddle_fire", "enemy_paddle_shield", "enemy_paddle_tilt"],
    ["mod_ifthen", "mod_tree", "mod_circuit", "mod_beacon_green", "mod_beacon_amber", "mod_tape", "mod_cap_green", "mod_cap_amber"],
    ["vfx_bolt_line", "vfx_bolt_ring", "vfx_target_green", "vfx_target_amber", "vfx_burst", "vfx_debris", "vfx_explosion", "vfx_scatter"],
]

# Planche 5 sits on a 256px module grid (2048/8 = 256) with 4 tall 2-row walls in top-left.
PLANCHE_5_CELLS: list[tuple[str, tuple[int, int, int, int]]] = [
    # Tall vertical logic walls (rows 0-1, cols 0-5 roughly)
    ("obs_wall_and", (0, 0, 280, 512)),
    ("obs_wall_or", (320, 0, 680, 512)),
    ("obs_wall_not", (710, 0, 1050, 512)),
    ("obs_wall_xor_barrier", (1070, 0, 1500, 512)),
    # Top-right 2x2 energy orbs
    ("obs_orb_tube_amber", (1536, 0, 1792, 256)),
    ("obs_orb_node_green", (1792, 0, 2048, 256)),
    ("obs_orb_wave_amber", (1536, 256, 1792, 512)),
    ("obs_orb_plasma_green", (1792, 256, 2048, 512)),
    # Row 2 (y 512..768): tube bumpers OFF + green logic bumpers
    ("obs_tube_v_off", (0, 512, 256, 768)),
    ("obs_tube_h_off", (256, 512, 512, 768)),
    ("obs_tube_l_off", (512, 512, 768, 768)),
    ("obs_tube_t_off", (768, 512, 1024, 768)),
    ("obs_bumper_if_green", (1024, 512, 1280, 768)),
    ("obs_bumper_then_green", (1280, 512, 1536, 768)),
    ("obs_bumper_and_green", (1536, 512, 1792, 768)),
    ("obs_bumper_xor_green", (1792, 512, 2048, 768)),
    # Row 3 (y 768..1024): tube bumpers ON + amber logic bumpers
    ("obs_tube_v_on", (0, 768, 256, 1024)),
    ("obs_tube_h_on", (256, 768, 512, 1024)),
    ("obs_tube_l_on", (512, 768, 768, 1024)),
    ("obs_tube_t_on", (768, 768, 1024, 1024)),
    ("obs_bumper_and_amber", (1024, 768, 1280, 1024)),
    ("obs_bumper_then_amber", (1280, 768, 1536, 1024)),
    ("obs_bumper_gate_amber", (1536, 768, 1792, 1024)),
    ("obs_bumper_xor_amber", (1792, 768, 2048, 1024)),
    # Row 4 (y 1024..1280): 45-deg deflectors + rotating gears
    ("obs_deflector_ur", (0, 1024, 256, 1280)),
    ("obs_deflector_ur2", (256, 1024, 512, 1280)),
    ("obs_deflector_ul", (512, 1024, 768, 1280)),
    ("obs_deflector_ul2", (768, 1024, 1024, 1280)),
    ("obs_gear_green_0", (1024, 1024, 1280, 1280)),
    ("obs_gear_amber_0", (1280, 1024, 1536, 1280)),
    ("obs_gear_off_0", (1536, 1024, 1792, 1280)),
    ("obs_gear_amber_1", (1792, 1024, 2048, 1280)),
    # Row 5 (y 1280..1536): 45-deg deflectors down + rotating gears
    ("obs_deflector_dr", (0, 1280, 256, 1536)),
    ("obs_deflector_dr2", (256, 1280, 512, 1536)),
    ("obs_deflector_dl", (512, 1280, 768, 1536)),
    ("obs_deflector_dl2", (768, 1280, 1024, 1536)),
    ("obs_gear_green_1", (1024, 1280, 1280, 1536)),
    ("obs_gear_amber_2", (1280, 1280, 1536, 1536)),
    ("obs_gear_green_2", (1536, 1280, 1792, 1536)),
    ("obs_gear_amber_3", (1792, 1280, 2048, 1536)),
    # Row 6 (y 1536..1792): green lasers, floor plates, teleporters
    ("obs_laser_emitter_green_r", (0, 1536, 256, 1792)),
    ("obs_laser_beam_h_green", (256, 1536, 512, 1792)),
    ("obs_laser_beam_v_green", (512, 1536, 768, 1792)),
    ("obs_laser_emitter_green_l", (768, 1536, 1024, 1792)),
    ("obs_floor_idle", (1024, 1536, 1280, 1792)),
    ("obs_floor_alert", (1280, 1536, 1536, 1792)),
    ("obs_teleporter_idle", (1536, 1536, 1792, 1792)),
    ("obs_teleporter_green", (1792, 1536, 2048, 1792)),
    # Row 7 (y 1792..2048): amber lasers, active floor plates, teleporters
    ("obs_laser_emitter_amber_r", (0, 1792, 256, 2048)),
    ("obs_laser_beam_h_amber", (256, 1792, 512, 2048)),
    ("obs_laser_beam_v_amber", (512, 1792, 768, 2048)),
    ("obs_laser_emitter_amber_l", (768, 1792, 1024, 2048)),
    ("obs_floor_active_0", (1024, 1792, 1280, 2048)),
    ("obs_floor_active_1", (1280, 1792, 1536, 2048)),
    ("obs_teleporter_green2", (1536, 1792, 1792, 2048)),
    ("obs_teleporter_amber", (1792, 1792, 2048, 2048)),
]

PLANCHE_8_NAMES = [
    ["hud_hp_bar", "hud_score_frame"],
    ["hud_overdrive_bar", "hud_combo_frame"],
    ["hud_metronome_track"],
    ["hud_frame_wide", "hud_frame_med1", "hud_frame_med2"],
    ["hud_led_green", "hud_led_red", "hud_heart_green", "hud_battery_seg", "hud_led_green2", "hud_led_red2", "hud_heart_red", "hud_battery_fill"],
    ["hud_mini_bar", "hud_speaker", "badge_perfect", "badge_sync"],
    ["badge_miss", "hud_signal_bars", "badge_overclock", "badge_bpm"],
]


def main() -> None:
    SLICED_DIR.mkdir(parents=True, exist_ok=True)
    manifest: dict[str, dict] = {}

    # 1) Regular 4x4 sheets
    for sheet_name in ["planche_1", "planche_2", "planche_4", "planche_6", "planche_7"]:
        path = GOFAI_DIR / f"{sheet_name}.png"
        img = Image.open(path).convert("RGBA")
        entries = slice_grid_4x4(sheet_name, img, SLICED_DIR)
        manifest.update(entries)
        print(f"  [{sheet_name}] sliced 16 grid sprites")

    # 2) Irregular sheets (3, 5, 8)
    img3 = Image.open(GOFAI_DIR / "planche_3.png").convert("RGBA")
    manifest.update(slice_irregular("planche_3", img3, SLICED_DIR, dilate_px=14, merge_gap=10, row_names=PLANCHE_3_NAMES))

    img5 = Image.open(GOFAI_DIR / "planche_5.png").convert("RGBA")
    alpha5 = np.array(img5.getchannel("A"))
    sheet5_out = SLICED_DIR / "planche_5"
    sheet5_out.mkdir(parents=True, exist_ok=True)
    for name, region in PLANCHE_5_CELLS:
        tight = tighten_box(alpha5, region, pad=4)
        crop = img5.crop(tight)
        rel_path = f"planche_5/{name}.png"
        crop.save(SLICED_DIR / rel_path)
        manifest[name] = {
            "path": f"res://gofai/sliced/{rel_path}",
            "w": crop.width,
            "h": crop.height,
            "sheet": "planche_5",
            "bbox": list(tight),
        }
    print(f"  [planche_5] sliced {len(PLANCHE_5_CELLS)} obstacle sprites")

    img8 = Image.open(GOFAI_DIR / "planche_8.png").convert("RGBA")
    manifest.update(slice_irregular("planche_8", img8, SLICED_DIR, dilate_px=8, merge_gap=6, row_names=PLANCHE_8_NAMES))

    manifest_path = SLICED_DIR / "manifest.json"
    manifest_path.write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    print(f"Done! Wrote {len(manifest)} sprites and {manifest_path}")


if __name__ == "__main__":
    main()
