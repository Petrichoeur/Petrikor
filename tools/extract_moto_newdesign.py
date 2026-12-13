#!/usr/bin/env python3
"""Extract clean, zero-bleed RGBA sprites from moto/newdesign/plan1.png .. plan6.png
into assets/moto/newdesign/ using exact transparent-gutter band detection.
"""

from __future__ import annotations

from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC_DIR = ROOT / "moto" / "newdesign"
OUT_DIR = ROOT / "assets" / "moto" / "newdesign"


def clean_alpha(im: Image.Image, alpha_thresh: int = 12) -> Image.Image:
    arr = np.array(im.convert("RGBA"))
    arr[arr[:, :, 3] < alpha_thresh, 3] = 0
    return Image.fromarray(arr, "RGBA")


def find_clean_bands(proj: np.ndarray, expected: int, min_gap: int = 18) -> list[tuple[int, int]]:
    nz = proj > 0
    edges = np.diff(nz.astype(int))
    starts = np.where(edges == 1)[0] + 1
    ends = np.where(edges == -1)[0] + 1
    if nz[0]:
        starts = np.r_[0, starts]
    if nz[-1]:
        ends = np.r_[ends, len(nz)]
    raw = [(int(s), int(e)) for s, e in zip(starts, ends) if e - s > 6]
    # Merge tiny internal gaps inside a single sprite (e.g. detached spark/dot)
    merged: list[tuple[int, int]] = []
    for s, e in raw:
        if merged and s - merged[-1][1] <= min_gap:
            merged[-1] = (merged[-1][0], e)
        else:
            merged.append((s, e))
    # If still more than expected, merge closest adjacent pairs until len == expected
    while len(merged) > expected:
        gaps = [merged[i + 1][0] - merged[i][1] for i in range(len(merged) - 1)]
        idx = int(np.argmin(gaps))
        merged[idx] = (merged[idx][0], merged[idx + 1][1])
        merged.pop(idx + 1)
    assert len(merged) == expected, f"Expected {expected} bands, got {len(merged)}: {merged}"
    return merged


def crop_tight(im: Image.Image, pad: int = 4) -> Image.Image:
    arr = np.array(im)
    ys, xs = np.where(arr[:, :, 3] > 14)
    if len(xs) == 0:
        return im
    x0 = max(0, int(xs.min()) - pad)
    y0 = max(0, int(ys.min()) - pad)
    x1 = min(im.width, int(xs.max()) + 1 + pad)
    y1 = min(im.height, int(ys.max()) + 1 + pad)
    return im.crop((x0, y0, x1, y1))


def fit_max(im: Image.Image, max_dim: int) -> Image.Image:
    w, h = im.size
    if max(w, h) <= max_dim:
        return im
    scale = max_dim / float(max(w, h))
    return im.resize((max(1, int(round(w * scale))), max(1, int(round(h * scale)))), Image.Resampling.LANCZOS)


def slice_by_gutters(path: Path, rows: int, cols: int) -> list[list[Image.Image]]:
    im = clean_alpha(Image.open(path))
    a = np.array(im)[:, :, 3] > 20
    row_bands = find_clean_bands(a.sum(axis=1), rows, min_gap=6)
    col_bands = find_clean_bands(a.sum(axis=0), cols, min_gap=20)
    grid: list[list[Image.Image]] = []
    for y0, y1 in row_bands:
        row_imgs: list[Image.Image] = []
        for x0, x1 in col_bands:
            row_imgs.append(im.crop((max(0, x0 - 3), max(0, y0 - 3), min(im.width, x1 + 3), min(im.height, y1 + 3))))
        grid.append(row_imgs)
    return grid


def extract_plan1() -> int:
    names = [
        ["bike_neutral", "bike_left_1", "bike_left_2", "bike_left_3", "bike_left_drift", "bike_left_recover"],
        ["bike_neutral_2", "bike_right_1", "bike_right_2", "bike_right_3", "bike_right_drift", "bike_right_recover"],
        ["bike_land", "bike_jump", "bike_boost", "bike_brake", "bike_victory_both", "bike_victory"],
        ["bike_left_alt", "bike_left_drift_b", "bike_right_alt", "bike_right_drift_b", "bike_skid", "bike_overdrive"],
    ]
    grid = slice_by_gutters(SRC_DIR / "plan1.png", 4, 6)
    count = 0
    ref_h = float(grid[0][0].height)
    target_h = 330.0
    for r in range(4):
        for c in range(6):
            cell = crop_tight(grid[r][c], pad=6)
            scale = target_h / max(1.0, ref_h)
            nw = max(1, int(round(cell.width * scale)))
            nh = max(1, int(round(cell.height * scale)))
            cell.resize((nw, nh), Image.Resampling.LANCZOS).save(OUT_DIR / f"{names[r][c]}.png")
            count += 1
    return count


def extract_turbine_parts(cell: Image.Image) -> None:
    """Split plan2 R2C1 wind turbine into clean tower+nacelle base + flawless 3-blade spinning rotor."""
    tight = crop_tight(cell, pad=4)
    arr = np.array(tight)
    h, w = arr.shape[:2]
    hub_x = int(round(w * 0.51))
    hub_y = int(round(h * 0.39))
    mast_x = int(round(w * 0.435))

    # 1. Clean tower mast + nacelle body (keep mast + central nacelle, remove protruding outer blades)
    tower = arr.copy()
    yy, xx = np.ogrid[:h, :w]
    dist_hub = np.hypot(xx - hub_x, yy - hub_y)
    keep_mast = (yy >= hub_y + 12) & (np.abs(xx - mast_x) <= w * 0.135)
    keep_nacelle = (yy >= hub_y - int(h * 0.09)) & (yy <= hub_y + int(h * 0.08)) & (xx >= hub_x - int(w * 0.24)) & (xx <= hub_x + int(w * 0.08))
    tower[~(keep_mast | keep_nacelle), 3] = 0
    fit_max(Image.fromarray(tower, "RGBA"), 360).save(OUT_DIR / "a1_mid_turbine_base.png")

    # 2. Isolate the 100% unobstructed TOP blade + hub nose cone and replicate cleanly at 0/120/240 deg!
    top_blade = arr.copy()
    keep_blade = (yy <= hub_y + int(h * 0.03)) & (np.abs(xx - hub_x) <= w * 0.12)
    keep_nose = dist_hub <= w * 0.095
    top_blade[~(keep_blade | keep_nose), 3] = 0

    rad = int(hub_y) + 8
    sq = Image.new("RGBA", (rad * 2, rad * 2), (0, 0, 0, 0))
    single = Image.new("RGBA", (rad * 2, rad * 2), (0, 0, 0, 0))
    single.paste(Image.fromarray(top_blade, "RGBA"), (rad - hub_x, rad - hub_y))
    for angle in (0, 120, 240):
        rot = single.rotate(angle, resample=Image.Resampling.BICUBIC, center=(rad, rad))
        sq = Image.alpha_composite(sq, rot)
    # Re-composite clean hub nose cone on top center
    nose_arr = arr.copy()
    nose_arr[~keep_nose, 3] = 0
    nose_sq = Image.new("RGBA", (rad * 2, rad * 2), (0, 0, 0, 0))
    nose_sq.paste(Image.fromarray(nose_arr, "RGBA"), (rad - hub_x, rad - hub_y))
    sq = Image.alpha_composite(sq, nose_sq)
    fit_max(sq, 280).save(OUT_DIR / "a1_mid_turbine_blades.png")


def extract_4x4(plan_num: int, names: list[list[str]], max_dim: int = 360) -> int:
    grid = slice_by_gutters(SRC_DIR / f"plan{plan_num}.png", 4, 4)
    count = 0
    for r in range(4):
        for c in range(4):
            name = names[r][c]
            if not name:
                continue
            cell = crop_tight(grid[r][c], pad=4)
            if plan_num == 2 and r == 1 and c == 0:
                extract_turbine_parts(grid[r][c])
            fit_max(cell, max_dim).save(OUT_DIR / f"{name}.png")
            count += 1
    return count


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    total = 0
    total += extract_plan1()

    total += extract_4x4(2, [
        ["a1_far_pylon", "a1_far_crane", "a1_far_pipeline", "a1_far_chimney"],
        ["a1_mid_turbine", "a1_gantry", "a1_mid_scrap", "a1_mid_silos"],
        ["a1_near_sign", "a1_near_lamp", "a1_near_barrier", "a1_near_culvert"],
        ["a1_gnd_cracks", "a1_gnd_oil", "a1_gnd_rocks", "a1_gnd_pipe"],
    ], max_dim=380)

    total += extract_4x4(3, [
        ["a2_far_spire", "a2_far_antenna", "a2_far_holo", "a2_far_coolant"],
        ["a2_gantry_1", "a2_gantry_2", "a2_mid_transformer", "a2_mid_server"],
        ["a2_near_rail", "a2_near_lamp", "a2_near_barrier", "a2_near_signal"],
        ["a2_near_chevron", "a2_near_beacon", "a2_road_circuit", "a2_road_grate"],
    ], max_dim=380)

    total += extract_4x4(4, [
        ["item_nitro", "item_orb", "item_shield", "item_overdrive"],
        ["road_boost_pad", "road_ramp", "road_laser_barrier", "road_shock_strip"],
        ["obs_drone", "obs_crate", "obs_spikes", "obs_barricade"],
        ["bonus_2x", "bonus_repair", "bonus_battery", "bonus_datacube"],
    ], max_dim=340)

    total += extract_4x4(5, [
        ["badge_perfect", "badge_great", "badge_good", "badge_miss"],
        ["badge_x10", "badge_x25", "badge_x50", "badge_max_combo"],
        ["badge_overdrive", "badge_combo_break", "badge_synchro100", "badge_speed_up"],
        ["badge_kick", "badge_arpege", "badge_chicane", "badge_solo"],
    ], max_dim=340)

    total += extract_4x4(6, [
        ["vfx_burst_cyan", "vfx_burst_gold", "vfx_shockwave", "vfx_electric"],
        ["vfx_sparks_blue", "vfx_sparks_orange", "vfx_brake_smoke", "vfx_dust"],
        ["vfx_nitro_blue", "vfx_nitro_orange", "vfx_speed_lines", "vfx_sonic_rings"],
        ["vfx_eq_ring", "vfx_aura_blue", "vfx_glitch", "vfx_reticle"],
    ], max_dim=340)

    print(f"Extracted {total} zero-bleed sprites (+2 turbine parts) into {OUT_DIR}")


if __name__ == "__main__":
    main()
