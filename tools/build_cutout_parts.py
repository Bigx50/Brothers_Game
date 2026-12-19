#!/usr/bin/env python3
"""Slice Streets of Rage 4 painted modular rig parts, weapons, wisps & shop art into game/art/.

Uses outer-border flood-fill white-keying so interior whites (helmets, eyes, teeth, sneaker soles,
white jacket stripes) stay 100% opaque while exterior background becomes crisp alpha=0.

Usage:
    python3 tools/build_cutout_parts.py
    python3 tools/build_cutout_parts.py --check
"""

from __future__ import annotations

import argparse
import math
import sys
from collections import deque
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
SRC_DIR = ROOT / "docs" / "art_refs" / "rigs"
RIGS_DIR = ROOT / "game" / "art" / "rigs"
WEAPONS_DIR = ROOT / "game" / "art" / "weapons"
WISPS_DIR = ROOT / "game" / "art" / "wisps"
SHARED_DIR = ROOT / "game" / "art" / "shared"
UI_DIR = ROOT / "game" / "art" / "ui"
VFX_DIR = ROOT / "game" / "art" / "vfx"

ACTORS = (
    "long",
    "pachai",
    "anong",
    "phouma",
    "bamboo_stalker",
    "boar_bruiser",
    "sling_imp",
    "forest_troll",
)

# Normalized target max bounding box (width, height) per part for brothers/minions vs boss
PART_NAMES = ("head", "torso", "arm_front", "arm_back", "legs_a", "legs_b")
SPLIT_LEG_PARTS = ("pelvis", "thigh_front", "shin_front", "thigh_back", "shin_back")
ALL_PART_NAMES = PART_NAMES + SPLIT_LEG_PARTS
PART_GRID = {
    "head": (0, 0),
    "torso": (0, 1),
    "arm_front": (0, 2),
    "arm_back": (1, 0),
    "legs_a": (1, 1),
    "legs_b": (1, 2),
}

# Uniform scale calibration: scale all 6 parts of an actor by the same ratio derived from torso height
# so head, torso, arms, fists, and legs maintain their exact artist-drawn proportions!
ACTOR_TARGET_TORSO_H: dict[str, float] = {
    "long": 102.0,
    "pachai": 106.0,
    "anong": 108.0,
    "phouma": 114.0,
    "bamboo_stalker": 106.0,
    "boar_bruiser": 118.0,
    "sling_imp": 72.0,
    "forest_troll": 215.0,
}

WEAPON_CELLS: dict[str, tuple[float, float, float, float]] = {
    "bare_fists": (0.00, 0.00, 0.42, 0.28),
    "bamboo_bo": (0.42, 0.00, 1.00, 0.26),
    "silver_blade": (0.50, 0.27, 1.00, 0.48),
    "iron_mace": (0.00, 0.48, 0.49, 0.72),
    "jade_tonfa": (0.50, 0.48, 1.00, 0.72),
    "troll_root_club": (0.50, 0.72, 1.00, 1.00),
}

WISP_GRID: dict[str, tuple[int, int]] = {
    "gold_dragon": (0, 0),
    "emerald_gale": (0, 1),
    "azure_blaze": (0, 2),
    "crimson_stone": (1, 0),
}


def remove_tiny_specks(img: Image.Image, min_pixels: int = 80) -> Image.Image:
    """Keep only the primary opaque silhouette (and large close pieces) so neighboring cell edges never bleed in."""
    w, h = img.size
    px = img.load()
    visited = bytearray(w * h)
    comps: list[list[tuple[int, int]]] = []
    for y in range(h):
        for x in range(w):
            idx = y * w + x
            if visited[idx] or px[x, y][3] == 0:
                continue
            comp: list[tuple[int, int]] = []
            q: deque[tuple[int, int]] = deque([(x, y)])
            visited[idx] = 1
            while q:
                cx, cy = q.popleft()
                comp.append((cx, cy))
                for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
                    if 0 <= nx < w and 0 <= ny < h:
                        nidx = ny * w + nx
                        if not visited[nidx] and px[nx, ny][3] > 0:
                            visited[nidx] = 1
                            q.append((nx, ny))
            comps.append(comp)
    if not comps:
        return img
    largest = max(len(c) for c in comps)
    keep_thresh = max(min_pixels, int(largest * 0.08))
    for comp in comps:
        if len(comp) < keep_thresh:
            for cx, cy in comp:
                px[cx, cy] = (0, 0, 0, 0)
    return img


def flood_key_white(img: Image.Image, threshold: int = 236, feather: int = 24) -> Image.Image:
    """Flood-fill remove exterior white background while preserving interior whites cleanly."""
    rgba = img.convert("RGBA")
    w, h = rgba.size
    px = rgba.load()

    def is_bg(r: int, g: int, b: int) -> bool:
        return r >= threshold and g >= threshold and b >= threshold

    visited = bytearray(w * h)
    q: deque[tuple[int, int]] = deque()

    # Seed all 4 border edges
    for x in range(w):
        for y in (0, h - 1):
            r, g, b, _ = px[x, y]
            if is_bg(r, g, b):
                idx = y * w + x
                if not visited[idx]:
                    visited[idx] = 1
                    q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            r, g, b, _ = px[x, y]
            if is_bg(r, g, b):
                idx = y * w + x
                if not visited[idx]:
                    visited[idx] = 1
                    q.append((x, y))

    while q:
        x, y = q.popleft()
        px[x, y] = (0, 0, 0, 0)
        for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
            if 0 <= nx < w and 0 <= ny < h:
                idx = ny * w + nx
                if not visited[idx]:
                    r, g, b, _ = px[nx, ny]
                    if is_bg(r, g, b):
                        visited[idx] = 1
                        q.append((nx, ny))

    # Soft anti-aliased edge cleanup on 1px halo pixels bordering transparent bg
    soft_thresh = threshold - feather
    edge_updates: list[tuple[int, int, tuple[int, int, int, int]]] = []
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            if px[x - 1, y][3] == 0 or px[x + 1, y][3] == 0 or px[x, y - 1][3] == 0 or px[x, y + 1][3] == 0:
                lum = (r + g + b) // 3
                sat = max(r, g, b) - min(r, g, b)
                if lum >= soft_thresh and sat <= 24:
                    alpha = int(255 * max(0.0, 1.0 - (lum - soft_thresh) / max(1, feather)))
                    edge_updates.append((x, y, (r, g, b, alpha)))
    for x, y, col in edge_updates:
        px[x, y] = col

    return remove_tiny_specks(rgba, min_pixels=80)


def scale_by_factor(img: Image.Image, factor: float, pad: int = 4) -> Image.Image:
    bbox = img.getbbox()
    if bbox is None:
        return img
    cropped = img.crop(bbox)
    cw, ch = cropped.size
    nw = max(8, int(round(cw * factor)))
    nh = max(8, int(round(ch * factor)))
    resized = cropped.resize((nw, nh), Image.Resampling.LANCZOS)
    out = Image.new("RGBA", (nw + pad * 2, nh + pad * 2), (0, 0, 0, 0))
    out.paste(resized, (pad, pad))
    return out


def trim_and_fit(img: Image.Image, max_w: int, max_h: int, pad: int = 4) -> Image.Image:
    bbox = img.getbbox()
    if bbox is None:
        return img
    cropped = img.crop(bbox)
    cw, ch = cropped.size
    scale = min(max_w / float(max(1, cw)), max_h / float(max(1, ch)))
    nw = max(8, int(round(cw * scale)))
    nh = max(8, int(round(ch * scale)))
    resized = cropped.resize((nw, nh), Image.Resampling.LANCZOS)
    out = Image.new("RGBA", (nw + pad * 2, nh + pad * 2), (0, 0, 0, 0))
    out.paste(resized, (pad, pad))
    return out


def generate_comic_smears() -> None:
    VFX_DIR.mkdir(parents=True, exist_ok=True)
    palettes = {
        "gold": ((255, 214, 48, 235), (255, 248, 200, 245)),
        "green": ((62, 230, 120, 235), (220, 255, 224, 245)),
        "blue": ((56, 168, 255, 235), (218, 244, 255, 245)),
        "red": ((255, 72, 62, 235), (255, 228, 204, 245)),
        "amber": ((255, 146, 36, 235), (255, 240, 196, 245)),
    }
    ink = (30, 25, 24, 255)
    for name, (core, hi) in palettes.items():
        img = Image.new("RGBA", (440, 360), (0, 0, 0, 0))
        glow = Image.new("RGBA", (440, 360), (0, 0, 0, 0))
        ImageDraw.Draw(glow).arc((34, 24, 396, 336), -78, 72, fill=(core[0], core[1], core[2], 105), width=68)
        img = Image.alpha_composite(img, glow)
        d = ImageDraw.Draw(img)
        d.arc((44, 32, 386, 328), -74, 68, fill=ink, width=48)
        d.arc((44, 32, 386, 328), -74, 68, fill=core, width=38)
        hi_layer = Image.new("RGBA", (440, 360), (0, 0, 0, 0))
        ImageDraw.Draw(hi_layer).arc((56, 44, 374, 316), -64, 58, fill=hi, width=16)
        img = Image.alpha_composite(img, hi_layer)
        img.resize((220, 180), Image.Resampling.LANCZOS).save(VFX_DIR / f"smear_{name}.png")


def generate_title_highlands_bg() -> None:
    """Composite a 1920x1080 painted golden-hour Highland panorama from Stage 1's painted parallax masters."""
    stage_dir = ROOT / "game" / "art" / "stages" / "stage_01_bamboo"
    UI_DIR.mkdir(parents=True, exist_ok=True)
    canvas = Image.new("RGBA", (1920, 1080), (18, 22, 32, 255))
    layers = (
        ("sky_highlands.png", 0),
        ("karst_mountains_mist.png", 0),
        ("village_terraces_bg.png", 0),
        ("bamboo_grove_mid.png", 0),
        ("laterite_trail_ground.png", 560),
        ("sunbeam_shafts.png", 0),
        ("bamboo_canopy_fg.png", 720),
    )
    for fname, y_off in layers:
        p = stage_dir / fname
        if not p.exists():
            continue
        with Image.open(p) as im:
            rgba = im.convert("RGBA")
            if fname == "laterite_trail_ground.png":
                # Smoothly feather the top 26px so the mossy ridge blends naturally with the village & bamboo bases
                w_l, h_l = rgba.size
                r, g, b, a = rgba.split()
                a_px = a.load()
                feather_h = 26
                for yy in range(min(feather_h, h_l)):
                    mul = (yy / float(feather_h)) ** 1.4
                    for xx in range(w_l):
                        a_px[xx, yy] = int(a_px[xx, yy] * mul)
                rgba = Image.merge("RGBA", (r, g, b, a))
            elif fname == "sunbeam_shafts.png":
                # Soften sunbeam intensity slightly so UI text remains ultra-legible
                r, g, b, a = rgba.split()
                a = a.point(lambda v: int(v * 0.72))
                rgba = Image.merge("RGBA", (r, g, b, a))
            canvas.alpha_composite(rgba, (0, y_off))

    # Subtle comic-book edge vignette (warm deep indigo/charcoal) for UI contrast
    vig = Image.new("RGBA", (1920, 1080), (0, 0, 0, 0))
    vd = ImageDraw.Draw(vig)
    for step in range(28):
        t = step / 27.0
        alpha = int(115 * (1.0 - t) ** 2.1)
        pad_x = int(step * 18)
        pad_y = int(step * 12)
        vd.rectangle(
            (pad_x, pad_y, 1919 - pad_x, 1079 - pad_y),
            outline=(14, 16, 26, alpha),
            width=18,
        )
    canvas = Image.alpha_composite(canvas, vig)
    canvas.convert("RGB").save(UI_DIR / "title_highlands_bg.png", optimize=True)


def _centroid_x_band(img: Image.Image, y_min: int, y_max: int, fallback: float) -> float:
    w, h = img.size
    px = img.load()
    xs: list[int] = []
    for y in range(max(0, y_min), min(h, y_max + 1)):
        for x in range(w):
            if px[x, y][3] > 24:
                xs.append(x)
    return (sum(xs) / float(len(xs))) if xs else fallback


def _center_on_joint_x(img: Image.Image, joint_x: float, pad: int = 4) -> Image.Image:
    bbox = img.getbbox()
    if bbox is None:
        return img
    x0, y0, x1, y1 = bbox
    cropped = img.crop(bbox)
    cw, ch = cropped.size
    rel_jx = joint_x - x0
    half_w = max(int(math.ceil(rel_jx)), int(math.ceil(cw - rel_jx))) + pad
    out_w = max(8, half_w * 2)
    out_h = max(8, ch + pad * 2)
    out = Image.new("RGBA", (out_w, out_h), (0, 0, 0, 0))
    paste_x = int(round(half_w - rel_jx))
    out.paste(cropped, (paste_x, pad))
    return out


def _darken_rgba(img: Image.Image, factor: float = 0.92) -> Image.Image:
    rgba = img.convert("RGBA").copy()
    w, h = rgba.size
    px = rgba.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a > 0:
                px[x, y] = (int(r * factor), int(g * factor), int(b * factor), a)
    return rgba


def _split_leg_at_knee(leg_img: Image.Image, is_back: bool) -> tuple[Image.Image, Image.Image]:
    """Partition a single full leg into knee-capped thigh and shin centered on hip/knee pivots."""
    w, h = leg_img.size
    bbox = leg_img.getbbox()
    if bbox is None:
        empty = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
        return empty, empty
    x0, y0, x1, y1 = bbox
    lh = max(12, y1 - y0)
    knee_y = y0 + int(round(lh * 0.45))
    ov = max(6, int(round(lh * 0.085)))

    hip_cx = _centroid_x_band(leg_img, y0, y0 + max(4, int(lh * 0.16)), (x0 + x1) * 0.5)
    knee_cx = _centroid_x_band(leg_img, knee_y - 4, knee_y + 4, (x0 + x1) * 0.5)

    # Measure leg width near knee for rounded knee-cap radius
    px = leg_img.load()
    knee_xs = [x for x in range(w) if 0 <= knee_y < h and px[x, knee_y][3] > 24]
    knee_r = max(10.0, ((knee_xs[-1] - knee_xs[0]) * 0.55) if len(knee_xs) >= 2 else (x1 - x0) * 0.35)

    thigh = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    shin = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    tpx = thigh.load()
    spx = shin.load()

    for y in range(y0, y1):
        for x in range(x0, x1):
            col = px[x, y]
            if col[3] == 0:
                continue
            # Thigh includes everything above knee_y + rounded bottom cap down to knee_y + ov
            if y <= knee_y:
                tpx[x, y] = col
            elif y <= knee_y + ov:
                dist = math.hypot((x - knee_cx) / max(1.0, knee_r), (y - knee_y) / max(1.0, float(ov)))
                if dist <= 1.05:
                    tpx[x, y] = col
            # Shin includes everything below knee_y + rounded top cap up to knee_y - ov
            if y >= knee_y:
                spx[x, y] = col
            elif y >= knee_y - ov:
                dist = math.hypot((x - knee_cx) / max(1.0, knee_r), (knee_y - y) / max(1.0, float(ov)))
                if dist <= 1.05:
                    spx[x, y] = col

    thigh = remove_tiny_specks(thigh, min_pixels=24)
    shin = remove_tiny_specks(shin, min_pixels=24)
    if is_back:
        thigh = _darken_rgba(thigh, 0.91)
        shin = _darken_rgba(shin, 0.91)

    return _center_on_joint_x(thigh, hip_cx, pad=4), _center_on_joint_x(shin, knee_cx, pad=4)


def extract_split_legs(legs_img: Image.Image) -> dict[str, Image.Image]:
    """Split a painted legs_a silhouette into pelvis + front/back articulated thigh & shin pieces."""
    rgba = legs_img.convert("RGBA")
    w, h = rgba.size
    px = rgba.load()

    # Locate crotch apex (highest row with two distinct opaque spans separated by a >=3px transparent gap)
    crotch_y = int(round(h * 0.38))
    crotch_x = w // 2
    for y in range(int(h * 0.14), int(h * 0.74)):
        xs = [x for x in range(w) if px[x, y][3] > 24]
        if len(xs) < 6:
            continue
        x0, x1 = xs[0], xs[-1]
        # Find longest transparent run inside [x0+4, x1-4]
        best_run = (0, 0, 0)
        run_start = -1
        for x in range(x0 + 4, x1 - 3):
            if px[x, y][3] <= 24:
                if run_start < 0:
                    run_start = x
            else:
                if run_start >= 0:
                    run_len = x - run_start
                    if run_len > best_run[0]:
                        best_run = (run_len, run_start, x - 1)
                    run_start = -1
        if run_start >= 0:
            run_len = (x1 - 3) - run_start
            if run_len > best_run[0]:
                best_run = (run_len, run_start, x1 - 4)
        if best_run[0] >= 3:
            crotch_y = y
            crotch_x = (best_run[1] + best_run[2]) // 2
            break

    # Pelvis cap: waistband down cleanly over hips (capped at 36% height so baggy-pants actors keep full thighs)
    pelvis_cut = min(crotch_y, int(round(h * 0.36)))
    pelvis_ext = max(6, int(round(h * 0.08)))
    pelvis = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ppx = pelvis.load()
    for y in range(0, min(h, pelvis_cut + pelvis_ext)):
        for x in range(w):
            col = px[x, y]
            if col[3] == 0:
                continue
            if y < pelvis_cut:
                ppx[x, y] = col
            else:
                t = (y - pelvis_cut) / max(1.0, float(pelvis_ext))
                alpha_mul = max(0.0, 1.0 - t * 0.45)
                ppx[x, y] = (col[0], col[1], col[2], int(col[3] * alpha_mul))
    pelvis_out = _center_on_joint_x(remove_tiny_specks(pelvis, min_pixels=24), float(crotch_x), pad=4)

    # Track the transparent valley row-by-row from crotch_y downward to partition back (left) vs front (right) leg
    split_by_y: dict[int, float] = {}
    cur_split = float(crotch_x)
    for y in range(crotch_y, h):
        xs = [x for x in range(w) if px[x, y][3] > 24]
        if len(xs) >= 4:
            x0, x1 = xs[0], xs[-1]
            best_gap_mid = None
            best_gap_score = 1e9
            run_start = -1
            for x in range(x0 + 2, x1 - 1):
                if px[x, y][3] <= 24:
                    if run_start < 0:
                        run_start = x
                else:
                    if run_start >= 0:
                        mid = (run_start + x - 1) * 0.5
                        dist = abs(mid - cur_split)
                        if dist < best_gap_score and (x - run_start) >= 2:
                            best_gap_score = dist
                            best_gap_mid = mid
                        run_start = -1
            if best_gap_mid is not None and best_gap_score < w * 0.25:
                cur_split = cur_split * 0.4 + best_gap_mid * 0.6
        split_by_y[y] = cur_split

    # Estimate hip socket centers for back (left) and front (right) legs just below crotch_y
    sample_y1 = min(h - 1, crotch_y + max(8, int(h * 0.14)))
    back_xs = [x for y in range(crotch_y, sample_y1) for x in range(int(split_by_y[y])) if px[x, y][3] > 24]
    front_xs = [x for y in range(crotch_y, sample_y1) for x in range(int(split_by_y[y]), w) if px[x, y][3] > 24]
    back_hip_x = (sum(back_xs) / float(len(back_xs))) if back_xs else (crotch_x * 0.55)
    front_hip_x = (sum(front_xs) / float(len(front_xs))) if front_xs else (crotch_x + (w - crotch_x) * 0.45)
    back_hip_r = max(14.0, ((max(back_xs) - min(back_xs)) * 0.62) if len(back_xs) >= 2 else w * 0.22)
    front_hip_r = max(14.0, ((max(front_xs) - min(front_xs)) * 0.62) if len(front_xs) >= 2 else w * 0.22)
    hip_top_y = max(int(round(h * 0.16)), min(crotch_y - max(12, int(round(h * 0.16))), pelvis_cut - 6))
    hip_up = max(12, crotch_y - hip_top_y)

    leg_back = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    leg_front = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    lbpx = leg_back.load()
    lfpx = leg_front.load()

    for y in range(hip_top_y, h):
        sx = split_by_y.get(y, float(crotch_x))
        for x in range(w):
            col = px[x, y]
            if col[3] == 0:
                continue
            if y >= crotch_y:
                if x < sx:
                    lbpx[x, y] = col
                else:
                    lfpx[x, y] = col
            else:
                if x <= crotch_x + 4 and math.hypot((x - back_hip_x) / back_hip_r, (crotch_y - y) / float(hip_up)) <= 1.12:
                    lbpx[x, y] = col
                if x >= crotch_x - 4 and math.hypot((x - front_hip_x) / front_hip_r, (crotch_y - y) / float(hip_up)) <= 1.12:
                    lfpx[x, y] = col

    leg_back = remove_tiny_specks(leg_back, min_pixels=28)
    leg_front = remove_tiny_specks(leg_front, min_pixels=28)

    thigh_b, shin_b = _split_leg_at_knee(leg_back, is_back=True)
    thigh_f, shin_f = _split_leg_at_knee(leg_front, is_back=False)
    return {
        "pelvis": pelvis_out,
        "thigh_front": thigh_f,
        "shin_front": shin_f,
        "thigh_back": thigh_b,
        "shin_back": shin_b,
    }


def build_all() -> None:
    # 1. Slice all 8 actor cutout part sheets using a uniform scale ratio per actor + split-limb legs
    for actor_id in ACTORS:
        src_path = SRC_DIR / f"{actor_id}_parts_src.jpg"
        out_dir = RIGS_DIR / actor_id
        out_dir.mkdir(parents=True, exist_ok=True)
        with Image.open(src_path) as im:
            w, h = im.size
            cw, ch = w / 3.0, h / 2.0
            keyed_parts: dict[str, Image.Image] = {}
            for part_name, (row, col) in PART_GRID.items():
                x0 = int(round(col * cw))
                y0 = int(round(row * ch))
                x1 = int(round((col + 1) * cw))
                y1 = int(round((row + 1) * ch))
                cell = im.crop((x0, y0, x1, y1))
                keyed_parts[part_name] = flood_key_white(cell, threshold=235, feather=24)

            torso_bbox = keyed_parts["torso"].getbbox()
            torso_raw_h = max(1, (torso_bbox[3] - torso_bbox[1]) if torso_bbox else 200)
            uniform_scale = ACTOR_TARGET_TORSO_H[actor_id] / float(torso_raw_h)
            scaled_parts: dict[str, Image.Image] = {}
            for part_name, keyed_img in keyed_parts.items():
                part_img = scale_by_factor(keyed_img, uniform_scale, pad=4)
                part_img.save(out_dir / f"{part_name}.png")
                scaled_parts[part_name] = part_img

            # Extract 5 articulated lower-body parts (pelvis + front/back thigh & shin) from scaled legs_a
            split_parts = extract_split_legs(scaled_parts["legs_a"])
            for sname, simg in split_parts.items():
                simg.save(out_dir / f"{sname}.png")
        print(f"Sliced 11 SoR4 split-limb rig parts (uniform scale {uniform_scale:.3f}) -> {out_dir}")

    # 2. Slice 6 permanent cel-shaded weapons
    WEAPONS_DIR.mkdir(parents=True, exist_ok=True)
    with Image.open(SRC_DIR / "weapons_src.jpg") as im:
        w, h = im.size
        for wid, (fx0, fy0, fx1, fy1) in WEAPON_CELLS.items():
            cell = im.crop((int(w * fx0), int(h * fy0), int(w * fx1), int(h * fy1)))
            keyed = flood_key_white(cell, threshold=235, feather=24)
            target_w = 170 if wid in ("bamboo_bo", "troll_root_club") else 135
            wp_img = trim_and_fit(keyed, target_w, 86, pad=4)
            wp_img.save(WEAPONS_DIR / f"{wid}.png")
    print(f"Sliced 6 SoR4 weapons -> {WEAPONS_DIR}")

    # 3. Slice 4 Elemental Martial Wisps + Gold Coin + Upgraded Egg Roll
    WISPS_DIR.mkdir(parents=True, exist_ok=True)
    SHARED_DIR.mkdir(parents=True, exist_ok=True)
    with Image.open(SRC_DIR / "wisps_coins_src.jpg") as im:
        w, h = im.size
        cw, ch = w / 3.0, h / 2.0
        for wisp_id, (row, col) in WISP_GRID.items():
            cell = im.crop((int(col * cw), int(row * ch), int((col + 1) * cw), int((row + 1) * ch)))
            keyed = flood_key_white(cell, threshold=236, feather=24)
            trim_and_fit(keyed, 84, 84, pad=4).save(WISPS_DIR / f"{wisp_id}.png")

        # Gold Coin (row 1, col 1)
        coin_cell = im.crop((int(1 * cw), int(1 * ch), int(2 * cw), int(2 * ch)))
        trim_and_fit(flood_key_white(coin_cell, threshold=236, feather=24), 56, 56, pad=3).save(SHARED_DIR / "gold_coin.png")

        # Crispy Egg Roll on Banana Leaf (row 1, col 2)
        egg_cell = im.crop((int(2 * cw), int(1 * ch), int(3 * cw), int(2 * ch)))
        trim_and_fit(flood_key_white(egg_cell, threshold=236, feather=24), 92, 72, pad=3).save(SHARED_DIR / "egg_roll.png")
    print(f"Sliced 4 Elemental Wisps + Gold Coin + Egg Roll -> {WISPS_DIR} / {SHARED_DIR}")

    # 4. Village Shop Backdrop & Title/Select Highland Panorama (1920x1080)
    UI_DIR.mkdir(parents=True, exist_ok=True)
    with Image.open(SRC_DIR / "village_shop_src.jpg") as im:
        im.resize((1920, 1080), Image.Resampling.LANCZOS).save(UI_DIR / "village_shop_bg.png")
    print(f"Saved Highland Village Shop backdrop -> {UI_DIR / 'village_shop_bg.png'}")
    generate_title_highlands_bg()
    print(f"Composited painted Highland UI panorama -> {UI_DIR / 'title_highlands_bg.png'}")

    # 5. Comic smear overlays
    generate_comic_smears()
    print(f"Generated 5 neon/gold comic smear overlays -> {VFX_DIR}")


def check_all() -> int:
    missing: list[str] = []
    for actor_id in ACTORS:
        for part_name in ALL_PART_NAMES:
            p = RIGS_DIR / actor_id / f"{part_name}.png"
            if not p.exists():
                missing.append(str(p))
    for wid in WEAPON_CELLS:
        p = WEAPONS_DIR / f"{wid}.png"
        if not p.exists():
            missing.append(str(p))
    for wisp_id in WISP_GRID:
        p = WISPS_DIR / f"{wisp_id}.png"
        if not p.exists():
            missing.append(str(p))
    for extra in (
        SHARED_DIR / "gold_coin.png",
        SHARED_DIR / "egg_roll.png",
        UI_DIR / "village_shop_bg.png",
        UI_DIR / "title_highlands_bg.png",
        VFX_DIR / "smear_gold.png",
        VFX_DIR / "smear_green.png",
        VFX_DIR / "smear_blue.png",
        VFX_DIR / "smear_red.png",
        VFX_DIR / "smear_amber.png",
    ):
        if not extra.exists():
            missing.append(str(extra))
    if missing:
        print("MISSING CUTOUT ASSETS:", missing, file=sys.stderr)
        return 1
    print(f"OK: Verified {len(ACTORS) * len(ALL_PART_NAMES)} rig parts, {len(WEAPON_CELLS)} weapons, {len(WISP_GRID)} wisps, 5 smears, coin, egg roll & UI backdrops.")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    if args.check:
        return check_all()
    build_all()
    return check_all()


if __name__ == "__main__":
    raise SystemExit(main())
