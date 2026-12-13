#!/usr/bin/env python3
"""Slice moto sprite sheets (moto/arc1.png, moto/arc2.png, moto/newchar.png)
into clean transparent PNGs under assets/moto/ for MotoTransitionView.
"""

from pathlib import Path
from PIL import Image
import numpy as np

ROOT = Path(__file__).resolve().parent.parent
MOTO_DIR = ROOT / "moto"
OUT_DIR = ROOT / "assets" / "moto"
OUT_DIR.mkdir(parents=True, exist_ok=True)


def trim_alpha(im: Image.Image, pad: int = 2, alpha_thresh: int = 12) -> Image.Image:
    arr = np.array(im)
    mask = arr[:, :, 3] > alpha_thresh
    if not np.any(mask):
        return im
    ys, xs = np.where(mask)
    y0 = max(0, int(ys.min()) - pad)
    y1 = min(arr.shape[0], int(ys.max()) + 1 + pad)
    x0 = max(0, int(xs.min()) - pad)
    x1 = min(arr.shape[1], int(xs.max()) + 1 + pad)
    return im.crop((x0, y0, x1, y1))


def remove_gantry_road(im: Image.Image, road_top_ratio: float = 0.56, inner_left: float = 0.24, inner_right: float = 0.76) -> Image.Image:
    """Clear the static road trapezoid drawn inside the lower middle of gantry sprites
    with soft 8px edge feathering so the dynamic perspective road runs cleanly underneath."""
    arr = np.array(im).copy()
    h, w, _ = arr.shape
    y_start = int(h * road_top_ratio)
    feather = 8.0
    for y in range(y_start, h):
        t = (y - y_start) / max(1, (h - y_start))
        xl = w * (inner_left - t * 0.11)
        xr = w * (inner_right + t * 0.11)
        xs = np.arange(w, dtype=np.float32)
        # Smooth alpha mask: 1 outside [xl, xr], 0 inside, feathered over `feather` px
        left_keep = np.clip((xl - xs) / feather, 0.0, 1.0)
        right_keep = np.clip((xs - xr) / feather, 0.0, 1.0)
        keep = np.maximum(left_keep, right_keep)
        # Also feather bottom 10% slightly so gantry bases sit softly on shoulders
        if y > int(h * 0.90):
            bt = 1.0 - (y - h * 0.90) / max(1.0, h * 0.10)
            keep = keep * np.clip(bt, 0.25, 1.0)
        arr[y, :, 3] = (arr[y, :, 3].astype(np.float32) * keep).astype(np.uint8)
    # Soft bottom feather (10%) so roadside props blend smoothly into the sandy earth
    bot_start = int(h * 0.88)
    for y in range(bot_start, h):
        bt = 1.0 - (y - bot_start) / max(1.0, h - bot_start)
        arr[y, :, 3] = (arr[y, :, 3].astype(np.float32) * bt).astype(np.uint8)
    return Image.fromarray(arr)


def build_seamless_skyline(panels: list[Image.Image], out_name: str, overlap: int = 72) -> None:
    """Cross-fade a list of panoramic panels into a single horizontally loopable skyline
    with soft top & bottom alpha feathering so it melts seamlessly into the GPU sky & ground."""
    target_h = min(p.height for p in panels)
    resized = []
    for p in panels:
        w = int(round(p.width * (target_h / p.height)))
        resized.append(np.array(p.resize((w, target_h), Image.Resampling.LANCZOS)).astype(np.float32))

    # Build total width with overlap between each pair AND wrap-around overlap
    total_w = sum(a.shape[1] - overlap for a in resized)
    canvas = np.zeros((target_h, total_w, 4), dtype=np.float32)
    weights = np.zeros((target_h, total_w, 1), dtype=np.float32)

    x_cursor = 0
    for arr in resized:
        pw = arr.shape[1]
        # Horizontal feather ramp at left & right edges of each panel
        ramp = np.ones((1, pw, 1), dtype=np.float32)
        fade = np.linspace(0.0, 1.0, overlap, dtype=np.float32).reshape(1, overlap, 1)
        ramp[:, :overlap, :] = fade
        ramp[:, -overlap:, :] = fade[:, ::-1, :]

        # Place with circular wrap-around
        idx = (np.arange(pw) + x_cursor) % total_w
        canvas[:, idx, :] += arr * ramp
        weights[:, idx, :] += ramp
        x_cursor += pw - overlap

    merged = np.clip(canvas / np.maximum(weights, 1e-4), 0, 255)

    # Soft vertical feather at top (18%) and bottom (12%) so sky & ground fuse seamlessly
    y_norm = np.linspace(0.0, 1.0, target_h, dtype=np.float32).reshape(target_h, 1)
    top_fade = np.clip(y_norm / 0.18, 0.0, 1.0)
    bot_fade = np.clip((1.0 - y_norm) / 0.12, 0.0, 1.0)
    v_mask = np.minimum(top_fade, bot_fade)
    merged[:, :, 3] *= v_mask

    out = Image.fromarray(merged.astype(np.uint8))
    out_path = OUT_DIR / f"{out_name}.png"
    out.save(out_path, optimize=True)
    print(f"Saved {out_path.name:28s} ({out.width:4d}x{out.height:4d}) [seamless skyline]")


def remove_road_strip(im: Image.Image, side: str) -> Image.Image:
    """Cleanly remove the angled grey road triangle at the bottom corner of Arc 1 roadside props."""
    arr = np.array(im).copy()
    h, w, _ = arr.shape
    y_start = int(h * 0.48)
    for y in range(y_start, h):
        t = (y - y_start) / max(1, (h - y_start))
        if side == "right":
            cut_x = int(w * (0.84 - t * 0.56))
            for x in range(max(0, cut_x), w):
                fade = min(1.0, (x - cut_x) / 14.0)
                arr[y, x, 3] = int(arr[y, x, 3] * (1.0 - fade))
        elif side == "left":
            cut_x = int(w * (0.16 + t * 0.56))
            for x in range(0, min(w, cut_x)):
                fade = min(1.0, (cut_x - x) / 14.0)
                arr[y, x, 3] = int(arr[y, x, 3] * (1.0 - fade))
    # Soft bottom feather (10%) so roadside props blend smoothly into the sandy earth
    bot_start = int(h * 0.88)
    for y in range(bot_start, h):
        bt = 1.0 - (y - bot_start) / max(1.0, h - bot_start)
        arr[y, :, 3] = (arr[y, :, 3].astype(np.float32) * bt).astype(np.uint8)
    return Image.fromarray(arr)


def save_crop(sheet: Image.Image, box: tuple[int, int, int, int], name: str, max_w: int = 0, post=None) -> None:
    crop = sheet.crop(box)
    if post is not None:
        crop = post(crop)
    crop = trim_alpha(crop, pad=2)
    if max_w > 0 and crop.width > max_w:
        new_h = max(1, int(round(crop.height * (max_w / crop.width))))
        crop = crop.resize((max_w, new_h), Image.Resampling.LANCZOS)
    out_path = OUT_DIR / f"{name}.png"
    crop.save(out_path, optimize=True)
    print(f"Saved {out_path.name:28s} ({crop.width:4d}x{crop.height:4d})")


def build_arc2_skyline_cutout(skyline_path: Path, out_name: str) -> None:
    """Remove the dark upper sky from arc2_skyline.png using top-down flood-fill
    on dark-navy sky pixels so giant horizon lyrics can rise BEHIND the glowing
    cyberpunk skyscrapers in true 3D depth parallax!"""
    from scipy import ndimage
    im = Image.open(skyline_path).convert("RGBA")
    arr = np.array(im).astype(np.float32)
    h, w, _ = arr.shape
    r, g, b, a = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2], arr[:, :, 3]
    # Dark sky pixels: low luminance and not bright cyan/neon glow
    lum = 0.299 * r + 0.587 * g + 0.114 * b
    is_sky_color = (lum < 48.0) & (b < 88.0) & (g < 64.0)
    # Only flood-fill regions connected to the top sky border (top 8% of image)
    labeled, _ = ndimage.label(is_sky_color)
    top_labels = set(np.unique(labeled[:max(4, int(h * 0.08)), :])) - {0}
    sky_mask = np.isin(labeled, list(top_labels))
    # Never cut below 72% height (keep all city base & fog intact)
    sky_mask[int(h * 0.72):, :] = False
    # Soft 2px feather on building rooftops
    soft_sky = ndimage.gaussian_filter(sky_mask.astype(np.float32), sigma=1.1)
    arr[:, :, 3] = np.clip(a * (1.0 - soft_sky), 0, 255)
    out = Image.fromarray(arr.astype(np.uint8))
    out_path = OUT_DIR / f"{out_name}.png"
    out.save(out_path, optimize=True)
    print(f"Saved {out_path.name:28s} ({out.width:4d}x{out.height:4d}) [skyline tower cutout]")


def extract_character() -> None:
    # moto/newchar.png (Frame A) + moto/newchar2.png (Frame B) for fluid animated cape & wheel motion!
    cols = [(0, 540), (540, 1080), (1080, 1640), (1640, 2170), (2170, 2720)]
    rows = [(0, 515), (515, 1025), (1025, 1530)]
    names = [
        ["moto_center", "moto_left_1", "moto_left_2", "moto_left_3", "moto_left_drift"],
        ["moto_center_2", "moto_right_1", "moto_right_2", "moto_right_3", "moto_right_drift"],
        ["moto_land", "moto_jump", "moto_boost", "moto_brake", "moto_victory"],
    ]
    for src_name, suffix in [("newchar.png", ""), ("newchar2.png", "_b")]:
        src_path = MOTO_DIR / src_name
        if not src_path.exists():
            continue
        sheet = Image.open(src_path).convert("RGBA")
        for r_idx, (y0, y1) in enumerate(rows):
            for c_idx, (x0, x1) in enumerate(cols):
                save_crop(sheet, (x0, y0, x1, y1), names[r_idx][c_idx] + suffix, max_w=420)


def extract_arc1() -> None:
    sheet = Image.open(MOTO_DIR / "arc1.png").convert("RGBA")
    # Row 1: obstacles & pickups (right half)
    save_crop(sheet, (1590, 60, 1795, 165), "arc1_oil", max_w=240)
    save_crop(sheet, (1795, 60, 2005, 165), "arc1_sludge", max_w=240)
    save_crop(sheet, (2005, 60, 2220, 165), "arc1_debris", max_w=240)
    save_crop(sheet, (1590, 170, 1805, 280), "arc1_mud", max_w=240)
    save_crop(sheet, (1805, 170, 2005, 280), "arc1_plate", max_w=240)
    save_crop(sheet, (2005, 170, 2225, 285), "arc1_pothole", max_w=240)
    save_crop(sheet, (2225, 85, 2470, 265), "arc1_boost", max_w=260)
    save_crop(sheet, (2475, 65, 2685, 280), "arc1_cube", max_w=240)

    # Row 2: 3 industrial gantries (remove inner road trapezoid)
    save_crop(sheet, (40, 290, 910, 775), "arc1_gantry_1", max_w=760,
              post=lambda im: remove_gantry_road(im, 0.56, 0.25, 0.75))
    save_crop(sheet, (945, 345, 1785, 775), "arc1_gantry_2", max_w=760,
              post=lambda im: remove_gantry_road(im, 0.52, 0.25, 0.75))
    save_crop(sheet, (1845, 330, 2680, 775), "arc1_gantry_3", max_w=760,
              post=lambda im: remove_gantry_road(im, 0.52, 0.24, 0.76))

    # Row 3: roadside props
    save_crop(sheet, (40, 835, 550, 1180), "arc1_prop_bucket", max_w=420,
              post=lambda im: remove_road_strip(im, "right"))
    save_crop(sheet, (565, 790, 1135, 1180), "arc1_prop_refinery", max_w=460,
              post=lambda im: remove_road_strip(im, "right"))
    save_crop(sheet, (1095, 845, 1635, 1190), "arc1_prop_scrap", max_w=440)
    save_crop(sheet, (1605, 835, 2150, 1180), "arc1_prop_tanks", max_w=460,
              post=lambda im: remove_road_strip(im, "left"))
    save_crop(sheet, (2170, 825, 2680, 1180), "arc1_prop_pipes", max_w=440,
              post=lambda im: remove_road_strip(im, "left"))

    # Row 4: panoramic backdrops & silhouettes
    save_crop(sheet, (48, 1218, 906, 1496), "arc1_bg_mine", max_w=960)
    save_crop(sheet, (926, 1218, 1790, 1496), "arc1_bg_refinery", max_w=960)
    save_crop(sheet, (1808, 1218, 2674, 1496), "arc1_bg_silhouettes", max_w=960)
    p1 = trim_alpha(sheet.crop((48, 1218, 906, 1496)), pad=0)
    p2 = trim_alpha(sheet.crop((926, 1218, 1790, 1496)), pad=0)
    build_seamless_skyline([p1, p2], "arc1_skyline", overlap=84)


def extract_arc2() -> None:
    # moto/arc2.png contains the Arc 2 neon cyberpunk city assets
    sheet = Image.open(MOTO_DIR / "arc2.png").convert("RGBA")
    # Row 1: boost, AI cube, plasma crack, glitch grid
    save_crop(sheet, (1615, 130, 1905, 355), "arc2_boost", max_w=260)
    save_crop(sheet, (1910, 95, 2120, 345), "arc2_cube", max_w=240)
    save_crop(sheet, (2125, 165, 2405, 355), "arc2_crack", max_w=260)
    save_crop(sheet, (2405, 165, 2680, 355), "arc2_glitch", max_w=260)

    # Row 2: 3 neon gantries (remove inner road trapezoid)
    save_crop(sheet, (50, 385, 900, 760), "arc2_gantry_1", max_w=760,
              post=lambda im: remove_gantry_road(im, 0.56, 0.24, 0.76))
    save_crop(sheet, (935, 420, 1785, 760), "arc2_gantry_2", max_w=760,
              post=lambda im: remove_gantry_road(im, 0.54, 0.24, 0.76))
    save_crop(sheet, (1815, 435, 2665, 760), "arc2_gantry_3", max_w=760,
              post=lambda im: remove_gantry_road(im, 0.54, 0.24, 0.76))

    # Row 3: roadside neon props
    save_crop(sheet, (60, 780, 410, 1115), "arc2_prop_cooler", max_w=360)
    save_crop(sheet, (430, 790, 855, 1115), "arc2_prop_billboard", max_w=420)
    save_crop(sheet, (885, 810, 1380, 1115), "arc2_prop_pylon", max_w=460)
    save_crop(sheet, (1400, 800, 1610, 1115), "arc2_prop_signals", max_w=260)
    save_crop(sheet, (1955, 835, 2665, 1115), "arc2_prop_servers", max_w=520)

    # Row 4: panoramic neon city skylines
    save_crop(sheet, (48, 1145, 912, 1496), "arc2_bg_city1", max_w=960)
    save_crop(sheet, (924, 1145, 1790, 1496), "arc2_bg_city2", max_w=960)
    save_crop(sheet, (1804, 1145, 2674, 1496), "arc2_bg_city3", max_w=960)
    c1 = trim_alpha(sheet.crop((48, 1145, 912, 1496)), pad=0)
    c2 = trim_alpha(sheet.crop((924, 1145, 1790, 1496)), pad=0)
    c3 = trim_alpha(sheet.crop((1804, 1145, 2674, 1496)), pad=0)
    build_seamless_skyline([c1, c2, c3], "arc2_skyline", overlap=84)
    build_arc2_skyline_cutout(OUT_DIR / "arc2_skyline.png", "arc2_skyline_cutout")


if __name__ == "__main__":
    extract_character()
    extract_arc1()
    extract_arc2()
    print("Done extracting moto assets.")
