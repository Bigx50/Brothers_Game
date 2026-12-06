#!/usr/bin/env python3
"""Generate Level 1 (Bamboo Hollow) Hmong Southeast Asian highland parallax & prop PNGs.

Uses exact Section 2.1 palette tokens from docs/plans/level1_art_animation_plan.md
with dark charcoal-brown #1E1918 comic ink outlines (never pure #000000).

Usage:
    python3 tools/generate_level1_stage_art.py
    python3 tools/generate_level1_stage_art.py --check
"""

from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
STAGE_DIR = ROOT / "game" / "art" / "stages" / "stage_01_bamboo"
PROPS_DIR = ROOT / "game" / "art" / "props" / "stage_01"

# Section 2.1 Level 1 Color Palette Tokens
INK = (30, 25, 24, 255)                 # #1E1918
SKY_ZENITH = (91, 155, 213, 255)        # #5B9BD5
SKY_HORIZON = (224, 232, 206, 255)
MOUNTAIN_MIST = (142, 184, 178, 255)    # #8EB8B2
MOUNTAIN_FAR = (114, 158, 154, 255)
BAMBOO_FAR = (63, 106, 78, 255)         # #3F6A4E (cool sage/teal bias so PaChai pops)
BAMBOO_NEAR = (90, 125, 67, 255)        # #5A7D43
SOIL_LATERITE = (184, 111, 75, 255)     # #B86F4B
SOIL_SHADOW = (122, 67, 46, 255)        # #7A432E
TIMBER_VILLAGE = (107, 76, 53, 255)     # #6B4C35
SUNBEAM_GOLD = (255, 230, 153, 62)      # #FFE699 ~24% alpha
PAJ_RED = (201, 59, 59, 255)            # #C93B3B
PAJ_TEAL = (46, 139, 132, 255)          # #2E8B84
CREAM = (244, 236, 216, 255)


def lerp_col(a: tuple[int, int, int, int], b: tuple[int, int, int, int], t: float) -> tuple[int, int, int, int]:
    return (
        int(a[0] + (b[0] - a[0]) * t),
        int(a[1] + (b[1] - a[1]) * t),
        int(a[2] + (b[2] - a[2]) * t),
        255,
    )


def gen_sky_highlands() -> None:
    w, h = 1920, 720
    img = Image.new("RGBA", (w, h), SKY_ZENITH)
    d = ImageDraw.Draw(img)
    for y in range(h):
        t = y / float(h)
        d.line((0, y, w, y), fill=lerp_col(SKY_ZENITH, SKY_HORIZON, t * t * 0.85 + t * 0.15))
    # Warm golden-hour sun glow
    for r, a in ((220, 32), (140, 52), (72, 90)):
        d.ellipse((1520 - r, 150 - r, 1520 + r, 150 + r), fill=(255, 236, 172, a))
    # Soft cartoon highland clouds
    for cx, cy, rx, ry in ((280, 150, 150, 42), (760, 110, 180, 46), (1180, 175, 130, 36), (1710, 125, 140, 38)):
        d.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=(250, 248, 240, 195))
        d.ellipse((cx - rx * 0.6, cy - ry * 1.35, cx + rx * 0.45, cy + ry * 0.5), fill=(255, 252, 246, 210))
    img.save(STAGE_DIR / "sky_highlands.png")


def gen_karst_mountains() -> None:
    w, h = 1920, 720
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Far misty Laos/Thailand limestone karst peaks
    far_pts: list[tuple[float, float]] = [(0, h)]
    for x in range(0, w + 40, 40):
        peak = 260 + math.sin(x * 0.0055) * 95 + math.cos(x * 0.013) * 55
        far_pts.append((x, peak))
    far_pts.append((w, h))
    d.polygon(far_pts, fill=MOUNTAIN_FAR)

    # Nearer misty karst ridge with valley haze
    near_pts: list[tuple[float, float]] = [(0, h)]
    for x in range(0, w + 40, 40):
        peak = 365 + math.sin(x * 0.007 + 1.4) * 78 + math.cos(x * 0.017) * 40
        near_pts.append((x, peak))
    near_pts.append((w, h))
    d.polygon(near_pts, fill=MOUNTAIN_MIST)
    # Mist ribbon along base
    for y in range(470, h):
        a = int(min(115, (y - 470) * 0.5))
        d.line((0, y, w, y), fill=(210, 228, 220, a))
    img.save(STAGE_DIR / "karst_mountains_mist.png")


def gen_village_terraces() -> None:
    w, h = 1920, 720
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Tiered green highland hills (terraced agriculture)
    for tier, (base_y, col) in enumerate(((430, (78, 126, 94, 255)), (500, (68, 114, 78, 255)), (565, (58, 102, 68, 255)))):
        pts: list[tuple[float, float]] = [(0, h)]
        for x in range(0, w + 40, 40):
            pts.append((x, base_y + math.sin(x * 0.0065 + tier * 1.6) * 28))
        pts.append((w, h))
        d.polygon(pts, fill=col)

    # Traditional Hmong split-wood timber highland homes + rising hearth smoke
    for hx, hy, sc in ((270, 465, 1.0), (540, 488, 0.85), (1080, 472, 1.05), (1490, 492, 0.9)):
        bw, bh = int(112 * sc), int(56 * sc)
        # Timber walls
        d.rectangle((hx, hy, hx + bw, hy + bh), fill=TIMBER_VILLAGE, outline=INK, width=2)
        for px in range(hx + 14, hx + bw, 14):
            d.line((px, hy, px, hy + bh), fill=(76, 52, 36, 255), width=2)
        # Sloped shingle/thatch roof
        d.polygon([(hx - 16, hy + 4), (hx + bw // 2, hy - int(36 * sc)), (hx + bw + 16, hy + 4)], fill=(86, 66, 48, 255), outline=INK)
        # Subtle paj ntaub red/teal banner under eaves
        d.rectangle((hx + 10, hy + 4, hx + bw - 10, hy + 11), fill=PAJ_RED)
        for dx in range(hx + 14, hx + bw - 14, 14):
            d.rectangle((dx, hy + 5, dx + 6, hy + 10), fill=PAJ_TEAL)
        # Gentle hearth smoke wisps
        for si in range(3):
            sx = hx + bw - 22 + si * 8
            sy = hy - int(44 * sc) - si * 24
            d.ellipse((sx - 12 - si * 4, sy - 9, sx + 12 + si * 4, sy + 9), fill=(238, 240, 236, 115 - si * 25))
    img.save(STAGE_DIR / "village_terraces_bg.png")


def gen_bamboo_mid() -> None:
    w, h = 1920, 740
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Cool sage/teal bamboo stalks (#3F6A4E) so green PaChai pops crisply!
    x = 24
    idx = 0
    while x < w:
        bw = 18 + (idx % 3) * 6
        col = BAMBOO_FAR if idx % 2 == 0 else (72, 118, 86, 255)
        d.rectangle((x, 0, x + bw, h), fill=col, outline=INK, width=2)
        for ny in range(70 + (idx % 3) * 20, h, 96):
            d.line((x - 2, ny, x + bw + 2, ny), fill=INK, width=3)
            # Bamboo leaves
            if (ny + idx) % 2 == 0:
                d.polygon([(x + bw, ny), (x + bw + 36, ny - 14), (x + bw + 26, ny + 4)], fill=(52, 92, 66, 235), outline=INK)
        x += 82 + ((idx * 41) % 68)
        idx += 1
    # Diagonal warm sunbeam shafts
    for sx in (260, 880, 1480):
        d.polygon([(sx, 0), (sx + 180, 0), (sx + 340, h), (sx + 120, h)], fill=SUNBEAM_GOLD)
    img.save(STAGE_DIR / "bamboo_grove_mid.png")


def gen_bamboo_fg() -> None:
    w, h = 1920, 360
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Out-of-focus dark foreground bamboo/fern silhouettes framing bottom corners
    dark_fern = (28, 46, 34, 215)
    for fx in (0, 190, 860, 1520, 1740):
        for k in range(4):
            bx = fx + k * 34
            d.polygon([(bx, h), (bx + 24, h - 180 - (k % 2) * 50), (bx + 46, h)], fill=dark_fern)
    img.save(STAGE_DIR / "bamboo_canopy_fg.png")


def gen_laterite_trail() -> None:
    # Seamless 1920x520 red-ochre highland laterite dirt path + upper/lower grass borders
    w, h = 1920, 520
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Upper mossy bank (#5A7D43 near bamboo edge)
    d.rectangle((0, 0, w, 72), fill=BAMBOO_NEAR)
    d.rectangle((0, 56, w, 78), fill=SOIL_SHADOW)
    # Main walkable red-ochre laterite path (#B86F4B)
    d.rectangle((0, 74, w, 444), fill=SOIL_LATERITE)
    # Subtle sunlit wheel/foot path highlight
    d.rectangle((0, 170, w, 348), fill=(198, 126, 86, 255))
    # Exposed roots, mossy stepping stones, trail depth shading
    for sx in range(90, w, 240):
        d.ellipse((sx, 94, sx + 56, 118), fill=(116, 118, 108, 255), outline=INK, width=2)
        d.ellipse((sx + 110, 386, sx + 180, 416), fill=SOIL_SHADOW)
        d.line((sx + 40, 72, sx + 74, 102), fill=TIMBER_VILLAGE, width=6)
    # Lower border edge & wild ferns
    d.rectangle((0, 440, w, 456), fill=SOIL_SHADOW)
    d.rectangle((0, 452, w, h), fill=(46, 74, 42, 255))
    d.line((0, 444, w, 444), fill=INK, width=4)
    img.save(STAGE_DIR / "laterite_trail_ground.png")


def gen_props_and_landmarks() -> None:
    # 1. Destructible Kawm Basket (2-frame wobble + 1 broken = 3x1 sheet of 140x150)
    kb = Image.new("RGBA", (420, 150), (0, 0, 0, 0))
    kd = ImageDraw.Draw(kb)
    for fi, tilt in enumerate((0, 8)):
        ox = fi * 140 + 70 + tilt
        kd.polygon([(ox - 34, 42), (ox + 34, 42), (ox + 22, 134), (ox - 22, 134)], fill=(186, 144, 82, 255), outline=INK)
        for wy in range(56, 130, 16):
            kd.line((ox - 28, wy, ox + 28, wy), fill=TIMBER_VILLAGE, width=3)
        kd.rectangle((ox - 36, 36, ox + 36, 48), fill=TIMBER_VILLAGE, outline=INK, width=3)
        # Subtle paj ntaub woven red/teal band
        kd.rectangle((ox - 30, 62, ox + 30, 72), fill=PAJ_RED, outline=INK, width=2)
        kd.rectangle((ox - 12, 63, ox + 12, 71), fill=PAJ_TEAL)
    # Frame 2: broken splinters
    ox = 2 * 140 + 70
    for sx, sy, w_, h_ in ((-34, 114, 38, 12), (4, 122, 42, 12), (-16, 102, 34, 10)):
        kd.rectangle((ox + sx, sy, ox + sx + w_, sy + h_), fill=(186, 144, 82, 255), outline=INK, width=2)
    kb.save(PROPS_DIR / "kawm_basket_sheet.png")

    # 2. Destructible Mountain Market Wood Crate (3x1 sheet of 140x150)
    wc = Image.new("RGBA", (420, 150), (0, 0, 0, 0))
    wd = ImageDraw.Draw(wc)
    for fi, tilt in enumerate((0, -8)):
        ox = fi * 140 + 70 + tilt
        wd.rectangle((ox - 42, 48, ox + 42, 136), fill=TIMBER_VILLAGE, outline=INK, width=3)
        wd.line((ox - 42, 48, ox + 42, 136), fill=INK, width=3)
        wd.line((ox + 42, 48, ox - 42, 136), fill=INK, width=3)
        wd.rectangle((ox - 36, 54, ox + 36, 130), outline=(146, 108, 72, 255), width=4)
    ox = 2 * 140 + 70
    for sx, sy, w_, h_ in ((-40, 116, 44, 12), (6, 120, 40, 12), (-12, 100, 36, 11)):
        wd.rectangle((ox + sx, sy, ox + sx + w_, sy + h_), fill=TIMBER_VILLAGE, outline=INK, width=2)
    wc.save(PROPS_DIR / "wood_crate_sheet.png")

    # 3. Zone 1 Landmark: Wooden Hmong Village Gateposts w/ Paj Ntaub Pennant Cloth (360x280)
    vg = Image.new("RGBA", (360, 280), (0, 0, 0, 0))
    vd = ImageDraw.Draw(vg)
    vd.rectangle((36, 42, 66, 272), fill=TIMBER_VILLAGE, outline=INK, width=3)
    vd.rectangle((294, 42, 324, 272), fill=TIMBER_VILLAGE, outline=INK, width=3)
    vd.rectangle((20, 36, 340, 64), fill=TIMBER_VILLAGE, outline=INK, width=3)
    # Geometric red/teal paj ntaub pennant banner
    vd.rectangle((70, 64, 290, 102), fill=PAJ_RED, outline=INK, width=3)
    for gx in range(84, 278, 28):
        vd.polygon([(gx, 83), (gx + 10, 70), (gx + 20, 83), (gx + 10, 96)], fill=PAJ_TEAL, outline=CREAM)
    vg.save(PROPS_DIR / "village_gate_paj_ntaub.png")

    # 4. Zone 2 Landmark: Mossy Stone Spirit Marker w/ Bamboo & Incense Offerings (180x220)
    sm = Image.new("RGBA", (180, 220), (0, 0, 0, 0))
    smd = ImageDraw.Draw(sm)
    smd.rounded_rectangle((46, 56, 134, 206), radius=24, fill=(116, 124, 116, 255), outline=INK, width=3)
    smd.ellipse((40, 46, 126, 86), fill=BAMBOO_NEAR, outline=INK, width=3)
    smd.rectangle((66, 174, 114, 206), fill=TIMBER_VILLAGE, outline=INK, width=2)
    for ix in (78, 90, 102):
        smd.line((ix, 174, ix, 146), fill=PAJ_RED, width=3)
        smd.ellipse((ix - 3, 142, ix + 3, 148), fill=(255, 220, 120, 255))
    sm.save(PROPS_DIR / "spirit_marker.png")

    # 5. Zone 3 Landmark: Weathered Timber Creek Footbridge (420x420)
    br = Image.new("RGBA", (420, 420), (0, 0, 0, 0))
    bd = ImageDraw.Draw(br)
    # Mountain creek stream flowing beneath
    bd.polygon([(140, 0), (290, 0), (245, 420), (95, 420)], fill=(72, 146, 162, 230), outline=INK)
    for wy in range(28, 400, 56):
        bd.line((150, wy, 230, wy + 12), fill=(190, 232, 238, 180), width=4)
    # Timber bridge planks spanning across creek
    bd.rectangle((24, 52, 396, 372), fill=TIMBER_VILLAGE, outline=INK, width=4)
    for px in range(54, 384, 34):
        bd.line((px, 54, px, 370), fill=INK, width=3)
    # Low rope & timber side rails
    bd.rectangle((20, 40, 400, 56), fill=(138, 102, 68, 255), outline=INK, width=3)
    bd.rectangle((20, 366, 400, 382), fill=(138, 102, 68, 255), outline=INK, width=3)
    br.save(PROPS_DIR / "timber_bridge.png")

    # 6. Zone 4 Landmark: Sunlit Bamboo-Ring Boss Clearing Decal (760x320)
    cl = Image.new("RGBA", (760, 320), (0, 0, 0, 0))
    cd = ImageDraw.Draw(cl)
    cd.ellipse((18, 18, 742, 302), fill=(255, 230, 153, 52), outline=(122, 67, 46, 175), width=8)
    cd.ellipse((86, 52, 674, 268), fill=(255, 236, 172, 42))
    cl.save(PROPS_DIR / "boss_clearing_ring.png")


def gen_atmosphere_textures() -> None:
    shared_dir = ROOT / "game" / "art" / "shared"
    shared_dir.mkdir(parents=True, exist_ok=True)

    # Diagonal golden-hour canopy sunbeam shafts (#FFE699 at ~20% opacity)
    sb = Image.new("RGBA", (1920, 1080), (0, 0, 0, 0))
    sbd = ImageDraw.Draw(sb)
    for sx, top_w, bot_w, alpha in (
        (140, 180, 320, 44),
        (560, 220, 380, 52),
        (1060, 190, 340, 46),
        (1480, 240, 400, 54),
    ):
        sbd.polygon(
            [(sx, 0), (sx + top_w, 0), (sx + bot_w + 340, 1080), (sx + 220, 1080)],
            fill=(255, 230, 153, alpha),
        )
    sb.save(STAGE_DIR / "sunbeam_shafts.png")

    # Soft golden pollen / bamboo leaf particle sprite (32x32)
    pl = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    pld = ImageDraw.Draw(pl)
    pld.ellipse((4, 4, 28, 28), fill=(255, 230, 153, 85))
    pld.polygon([(6, 18), (18, 6), (26, 14), (14, 26)], fill=(255, 236, 170, 235), outline=(122, 92, 38, 180))
    pl.save(shared_dir / "particle_pollen_leaf.png")

    # Soft circular hearth smoke puff sprite (48x48)
    sm = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    smd = ImageDraw.Draw(sm)
    smd.ellipse((4, 4, 44, 44), fill=(242, 244, 240, 72))
    smd.ellipse((10, 10, 38, 38), fill=(248, 249, 246, 140))
    smd.ellipse((15, 14, 33, 32), fill=(255, 255, 252, 185))
    sm.save(shared_dir / "particle_smoke_puff.png")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()

    expected_stage = (
        "sky_highlands.png",
        "karst_mountains_mist.png",
        "village_terraces_bg.png",
        "bamboo_grove_mid.png",
        "bamboo_canopy_fg.png",
        "laterite_trail_ground.png",
        "sunbeam_shafts.png",
    )
    expected_props = (
        "kawm_basket_sheet.png",
        "wood_crate_sheet.png",
        "village_gate_paj_ntaub.png",
        "spirit_marker.png",
        "timber_bridge.png",
        "boss_clearing_ring.png",
    )
    shared_dir = ROOT / "game" / "art" / "shared"
    expected_particles = ("particle_pollen_leaf.png", "particle_smoke_puff.png")

    if args.check:
        missing = [str(STAGE_DIR / f) for f in expected_stage if not (STAGE_DIR / f).exists()]
        missing += [str(PROPS_DIR / f) for f in expected_props if not (PROPS_DIR / f).exists()]
        missing += [str(shared_dir / f) for f in expected_particles if not (shared_dir / f).exists()]
        if missing:
            print("MISSING STAGE ART:", missing, file=sys.stderr)
            return 1
        print(f"OK: Verified {len(expected_stage)} Stage 1 layers + {len(expected_props)} highland props + {len(expected_particles)} particle sprites.")
        return 0

    STAGE_DIR.mkdir(parents=True, exist_ok=True)
    PROPS_DIR.mkdir(parents=True, exist_ok=True)
    gen_sky_highlands()
    gen_karst_mountains()
    gen_village_terraces()
    gen_bamboo_mid()
    gen_bamboo_fg()
    gen_laterite_trail()
    gen_props_and_landmarks()
    gen_atmosphere_textures()
    print(f"Generated Stage 1 Bamboo Hollow parallax art in {STAGE_DIR} and highland props in {PROPS_DIR}.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
