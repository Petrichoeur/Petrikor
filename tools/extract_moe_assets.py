#!/usr/bin/env python3
"""Extract clean, animation-aligned sprites from moe/ sprite sheets into assets/moe/.

Automatically distinguishes the 5-row VFX/HUD sheet from the 6-row Player sheet
regardless of filename order, cleans faint neutral keying dust, and preserves
uniform frame anchors within every animation row so sprites never jitter.
"""

import shutil
from pathlib import Path
from PIL import Image
import numpy as np

ROOT = Path(__file__).resolve().parent.parent
MOE_DIR = ROOT / "moe"
OUT_DIR = ROOT / "assets" / "moe"
MUSIC_DIR = ROOT / "assets" / "music"


def find_row_cuts(alpha: np.ndarray, expected_rows: int) -> list[int]:
    """Locate exact horizontal gutter midpoints separating `expected_rows` bands."""
    h, _ = alpha.shape
    row_cov = (alpha > 24).mean(axis=1)
    bands: list[tuple[int, int]] = []
    in_band = False
    y0 = 0
    for y, v in enumerate(row_cov):
        if v > 0.004 and not in_band:
            in_band = True
            y0 = y
        elif v <= 0.004 and in_band:
            in_band = False
            if y - y0 > 30:
                bands.append((y0, y))
    if in_band and h - y0 > 30:
        bands.append((y0, h))

    if len(bands) == expected_rows:
        cuts = [0]
        for i in range(expected_rows - 1):
            cuts.append((bands[i][1] + bands[i + 1][0]) // 2)
        cuts.append(h)
        return cuts

    return [int(round(r * h / expected_rows)) for r in range(expected_rows + 1)]


def clean_sheet(im: Image.Image) -> np.ndarray:
    """Suppress faint grey/white alpha keying haze while keeping neon cyan/purple glow."""
    arr = np.array(im.convert("RGBA")).copy()
    rgb = arr[:, :, :3].astype(np.int16)
    a = arr[:, :, 3]
    chroma = rgb.max(axis=2) - rgb.min(axis=2)
    # Remove near-invisible neutral dust; preserve colored glow halos
    dust = (a <= 12) & (chroma < 28)
    arr[dust, 3] = 0
    tiny = a <= 4
    arr[tiny, 3] = 0
    return arr


def slice_aligned_row(
    arr: np.ndarray,
    y0: int,
    y1: int,
    ncols: int,
    names: list[str],
    uniform_box: bool = True,
    pad: int = 4,
) -> None:
    """Slice `ncols` frames across width. When `uniform_box=True`, compute a shared
    bottom-center-aligned bounding box across all frames in the row so walk/shoot/explode
    cycles stay rock-steady without frame jitter."""
    _, w, _ = arr.shape
    col_w = w / float(ncols)
    cells: list[np.ndarray] = []
    bboxes: list[tuple[int, int, int, int]] = []

    for c in range(ncols):
        x0 = int(round(c * col_w))
        x1 = int(round((c + 1) * col_w))
        cell = arr[y0:y1, x0:x1]
        cells.append(cell)
        mask = cell[:, :, 3] > 14
        if np.any(mask):
            ys, xs = np.where(mask)
            bboxes.append((int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1))
        else:
            bboxes.append((0, 0, cell.shape[1], cell.shape[0]))

    if uniform_box:
        ux0 = max(0, min(b[0] for b in bboxes) - pad)
        uy0 = max(0, min(b[1] for b in bboxes) - pad)
        ux1 = min(cells[0].shape[1], max(b[2] for b in bboxes) + pad)
        uy1 = min(cells[0].shape[0], max(b[3] for b in bboxes) + pad)
        for c, cell in enumerate(cells):
            if c >= len(names):
                break
            crop = Image.fromarray(cell[uy0:uy1, ux0:ux1])
            crop.save(OUT_DIR / f"{names[c]}.png", optimize=True)
    else:
        for c, cell in enumerate(cells):
            if c >= len(names):
                break
            bx0, by0, bx1, by1 = bboxes[c]
            crop = Image.fromarray(
                cell[max(0, by0 - pad):min(cell.shape[0], by1 + pad),
                     max(0, bx0 - pad):min(cell.shape[1], bx1 + pad)]
            )
            crop.save(OUT_DIR / f"{names[c]}.png", optimize=True)


def detect_row_count(arr: np.ndarray) -> int:
    row_cov = (arr[:, :, 3] > 24).mean(axis=1)
    bands = 0
    in_b = False
    y0 = 0
    for y, v in enumerate(row_cov):
        if v > 0.004 and not in_b:
            in_b = True
            y0 = y
        elif v <= 0.004 and in_b:
            in_b = False
            if y - y0 > 30:
                bands += 1
    if in_b and len(row_cov) - y0 > 30:
        bands += 1
    return bands


def build_seamless_background(bg_src: Path, out_path: Path) -> None:
    """Create a 100% vertically seamless, widescreen-ready datacenter background
    from moe/background.jpeg (no horizontal cut seam, no black sidebars)."""
    im = Image.open(bg_src).convert("RGB")
    # Downscale cleanly to 1080x1920 before widening and seamless vertical looping
    core_w, core_h = 1080, 1440
    im = im.resize((core_w, core_h), Image.Resampling.LANCZOS)
    arr = np.array(im, dtype=np.float32)

    # 1. Eliminate vertical seam via cosine cross-fade over 220px splice
    blend = 220
    # Shift by half so the original top/bottom seam lands in the middle, then blend with flipped
    top_strip = arr[:blend]
    bot_strip = arr[core_h - blend:]
    # Overlap top & bottom cleanly so resulting height is (core_h - blend) and loops seamlessly
    t = np.linspace(0.0, 1.0, blend, dtype=np.float32)[:, None, None]
    w = 0.5 * (1.0 - np.cos(np.pi * t))
    seam = bot_strip * (1.0 - w) + top_strip * w
    looped = np.concatenate([arr[blend:core_h - blend], seam], axis=0)
    lh = looped.shape[0]

    # 2. Extend left & right server-rack wings to fill 16:9 widescreen (1920px wide)
    wing = 420
    # Mirror-tile outer server racks and darken gracefully toward outer screen edge
    left_src = looped[:, :wing]
    right_src = looped[:, core_w - wing:]
    left_wing = left_src[:, ::-1].copy()
    right_wing = right_src[:, ::-1].copy()
    # Gentle vignette darkening on the outer wings so center highway stays focal point
    lx = np.linspace(0.28, 0.88, wing, dtype=np.float32)[None, :, None]
    rx = np.linspace(0.88, 0.28, wing, dtype=np.float32)[None, :, None]
    left_wing *= lx
    right_wing *= rx
    # Smooth 40px horizontal seam blend between wing and core
    hb = 40
    hw = 0.5 * (1.0 - np.cos(np.pi * np.linspace(0.0, 1.0, hb, dtype=np.float32)))[None, :, None]
    full = np.concatenate([left_wing, looped, right_wing], axis=1)
    # Feather both vertical joins
    l_join = wing
    full[:, l_join - hb:l_join] = (
        full[:, l_join - hb:l_join] * (1.0 - hw) + looped[:, :hb] * hw
    )
    r_join = wing + core_w
    full[:, r_join:r_join + hb] = (
        looped[:, core_w - hb:] * (1.0 - hw) + full[:, r_join:r_join + hb] * hw
    )

    out_im = Image.fromarray(np.clip(full, 0, 255).astype(np.uint8), "RGB")
    out_im.save(out_path, optimize=True)


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    MUSIC_DIR.mkdir(parents=True, exist_ok=True)

    # Copy background and music into Godot assets
    bg_src = MOE_DIR / "background.jpeg"
    if bg_src.exists():
        shutil.copy2(bg_src, OUT_DIR / "background.jpeg")
        build_seamless_background(bg_src, OUT_DIR / "background_seamless.png")
    mp3_src = MOE_DIR / "mixofexpert.mp3"
    if mp3_src.exists():
        shutil.copy2(mp3_src, MUSIC_DIR / "mixofexpert.mp3")

    # Classify the 4 sheets robustly by structure
    p1 = clean_sheet(Image.open(MOE_DIR / "planche1.png"))
    p2 = clean_sheet(Image.open(MOE_DIR / "planche2.png"))
    p3 = clean_sheet(Image.open(MOE_DIR / "planche3.png"))
    p4 = clean_sheet(Image.open(MOE_DIR / "planche4.png"))

    player_arr = p3 if detect_row_count(p3) == 6 else p1
    vfx_arr = p1 if detect_row_count(p1) == 5 else p3

    # 1. Player sheet (6x6)
    py = find_row_cuts(player_arr[:, :, 3], 6)
    slice_aligned_row(player_arr, py[0], py[1], 6, [f"player_idle_{i}" for i in range(6)], True)
    slice_aligned_row(player_arr, py[1], py[2], 6, [
        "player_left_0", "player_left_1", "player_left_2",
        "player_right_0", "player_right_1", "player_right_2",
    ], True)
    slice_aligned_row(player_arr, py[2], py[3], 6, [f"player_shoot_{i}" for i in range(6)], True)
    slice_aligned_row(player_arr, py[3], py[4], 6, [f"player_reload_{i}" for i in range(6)], True)
    slice_aligned_row(player_arr, py[4], py[5], 6, [
        "player_shield_0", "player_shield_1", "player_shield_hit",
        "player_glitch_0", "player_glitch_1", "player_recover",
    ], True)
    slice_aligned_row(player_arr, py[5], py[6], 6, [
        "proj_single", "proj_good", "proj_perfect", "proj_overdrive", "proj_impact_0", "proj_impact_1",
    ], False)

    # 2. Enemies sheet (6 rows: 5,5,5,5,5,6)
    ey = find_row_cuts(p2[:, :, 3], 6)
    slice_aligned_row(p2, ey[0], ey[1], 5, [
        "boss_idle", "boss_charge", "boss_overcharge", "boss_laser", "boss_destroyed",
    ], True)
    slice_aligned_row(p2, ey[1], ey[2], 5, [
        "code_idle", "code_aura", "code_rain", "code_salvo", "code_glitch",
    ], True)
    slice_aligned_row(p2, ey[2], ey[3], 5, [
        "maths_idle", "maths_aura", "maths_charge", "maths_fan", "maths_shatter",
    ], True)
    slice_aligned_row(p2, ey[3], ey[4], 5, [
        "vision_idle", "vision_charge", "vision_telegraph", "vision_laser", "vision_broken",
    ], True)
    slice_aligned_row(p2, ey[4], ey[5], 5, [
        "lang_idle", "lang_fire", "audio_idle", "audio_wave", "audio_shock",
    ], True)
    slice_aligned_row(p2, ey[5], ey[6], 6, [f"drone_{i}" for i in range(6)], False)

    # 3. VFX / Enemy shots / Drops / HUD sheet (5x6)
    vy = find_row_cuts(vfx_arr[:, :, 3], 5)
    slice_aligned_row(vfx_arr, vy[0], vy[1], 6, [f"vfx_explode_{i}" for i in range(6)], True)
    slice_aligned_row(vfx_arr, vy[1], vy[2], 6, [f"vfx_impact_{i}" for i in range(6)], True)
    slice_aligned_row(vfx_arr, vy[2], vy[3], 6, [
        "eshot_code", "eshot_maths", "eshot_vision", "eshot_audio", "eshot_lang", "eshot_boss",
    ], False)
    slice_aligned_row(vfx_arr, vy[3], vy[4], 6, [
        "drop_coolant", "drop_shield", "drop_coin", "drop_mult", "drop_overdrive", "drop_heal",
    ], False)
    slice_aligned_row(vfx_arr, vy[4], vy[5], 6, [
        "hud_x2", "hud_wave_clear", "hud_bars", "hud_expert_defeated", "hud_1up", "hud_overheat",
    ], False)

    # 4. Bunkers, borders, floor tiles & beat props sheet (4x4)
    by = find_row_cuts(p4[:, :, 3], 4)
    slice_aligned_row(p4, by[0], by[1], 4, [f"bunker_{i}" for i in range(4)], True)
    slice_aligned_row(p4, by[1], by[2], 4, [f"pillar_{i}" for i in range(4)], False)
    slice_aligned_row(p4, by[2], by[3], 4, [f"tile_{i}" for i in range(4)], False)
    slice_aligned_row(p4, by[3], by[4], 4, [
        "beat_eq", "beat_subwoofer", "beat_pylon", "beat_beacon",
    ], False)

    count = len(list(OUT_DIR.glob("*.png")))
    print(f"Extracted {count} clean sprites into {OUT_DIR}")


if __name__ == "__main__":
    main()
