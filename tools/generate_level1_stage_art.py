#!/usr/bin/env python3
"""Process painted Stage 1 Bamboo Hollow parallax masters + generate cel props, hazards & VFX sprites.

Uses painted masters in docs/art_refs/stage1/ (Track A) with clean white-key alpha extraction,
seamless horizontal cross-fade tiling, and proper Image.alpha_composite blending.

Usage:
    python3 tools/generate_level1_stage_art.py
    python3 tools/generate_level1_stage_art.py --check
"""

from __future__ import annotations

import argparse
import math
import sys
from collections import deque
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SRC_DIR = ROOT / "docs" / "art_refs" / "stage1"
STAGE_DIR = ROOT / "game" / "art" / "stages" / "stage_01_bamboo"
PROPS_DIR = ROOT / "game" / "art" / "props" / "stage_01"
SHARED_DIR = ROOT / "game" / "art" / "shared"
VFX_DIR = ROOT / "game" / "art" / "vfx"

INK = (30, 25, 24, 255)                 # #1E1918
BAMBOO_NEAR = (90, 125, 67, 255)        # #5A7D43
SOIL_SHADOW = (122, 67, 46, 255)        # #7A432E
TIMBER_VILLAGE = (107, 76, 53, 255)     # #6B4C35
PAJ_RED = (201, 59, 59, 255)            # #C93B3B
PAJ_TEAL = (46, 139, 132, 255)          # #2E8B84
CREAM = (244, 236, 216, 255)


def make_seamless_horizontal(img: Image.Image, blend_w: int = 120) -> Image.Image:
    """Smoothstep cosine cross-fade left/right seam so Parallax2D repeat_size tiles seamlessly."""
    rgba = img.convert("RGBA")
    w, h = rgba.size
    out = rgba.copy()
    left_strip = rgba.crop((0, 0, blend_w, h))
    right_strip = rgba.crop((w - blend_w, 0, w, h))
    mask = Image.new("L", (blend_w, h), 0)
    md = ImageDraw.Draw(mask)
    for x in range(blend_w):
        t = x / max(1.0, float(blend_w - 1))
        smooth = 0.5 - 0.5 * math.cos(math.pi * t)
        md.line((x, 0, x, h), fill=int(round(255.0 * smooth)))
    blended_right = Image.composite(left_strip, right_strip, mask)
    out.paste(blended_right, (w - blend_w, 0))
    return out


def feather_trail_top_edge(img: Image.Image, base_feather: int = 34) -> Image.Image:
    """Apply an organic undulating alpha feather to the top edge of laterite_trail_ground.png."""
    rgba = img.convert("RGBA")
    w, h = rgba.size
    px = rgba.load()
    for x in range(w):
        # Seamless periodic undulation across 1920px width
        ang1 = (x / float(w)) * math.tau * 5.0
        ang2 = (x / float(w)) * math.tau * 13.0
        local_feather = max(16.0, base_feather + math.sin(ang1) * 7.5 + math.cos(ang2) * 3.5)
        max_y = min(h, int(math.ceil(local_feather)) + 2)
        for y in range(max_y):
            r, g, b, a = px[x, y]
            if y < local_feather:
                t = y / local_feather
                smooth = t * t * (3.0 - 2.0 * t)
                px[x, y] = (r, g, b, int(round(a * smooth)))
    return rgba


def key_out_white_bg(img: Image.Image, flood_only: bool = True, threshold: int = 236) -> Image.Image:
    """Remove solid white (#FFFFFF) background cleanly with soft anti-aliased edge alpha."""
    rgba = img.convert("RGBA")
    w, h = rgba.size
    px = rgba.load()

    def is_white(c: tuple[int, int, int, int]) -> bool:
        return c[0] >= threshold and c[1] >= threshold and c[2] >= threshold

    if flood_only:
        visited = bytearray(w * h)
        q: deque[tuple[int, int]] = deque()
        for x in range(w):
            if is_white(px[x, 0]):
                visited[x] = 1
                q.append((x, 0))
        while q:
            x, y = q.popleft()
            px[x, y] = (0, 0, 0, 0)
            for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                if 0 <= nx < w and 0 <= ny < h:
                    idx = ny * w + nx
                    if not visited[idx] and is_white(px[nx, ny]):
                        visited[idx] = 1
                        q.append((nx, ny))
    else:
        for y in range(h):
            for x in range(w):
                r, g, b, a = px[x, y]
                lum = (r + g + b) // 3
                sat = max(r, g, b) - min(r, g, b)
                if lum >= threshold and sat <= 24:
                    px[x, y] = (0, 0, 0, 0)
                elif lum >= threshold - 26 and sat <= 28:
                    # Soft edge transition to avoid white halo fringe
                    alpha = int(255 * (1.0 - (lum - (threshold - 26)) / 26.0))
                    px[x, y] = (r, g, b, max(0, min(255, alpha)))
    return rgba


def process_painted_layers() -> None:
    # 1. Sky (1920x720 seamless with wide 240px cosine cross-fade)
    with Image.open(SRC_DIR / "sky_highlands_src.jpg") as src:
        sky = make_seamless_horizontal(src.resize((1920, 720), Image.Resampling.LANCZOS), 240)
        sky.save(STAGE_DIR / "sky_highlands.png")

    # 2. Misty Laos/Thailand Karst Mountains (1920x720 cutout)
    with Image.open(SRC_DIR / "karst_mountains_src.jpg") as src:
        karst = key_out_white_bg(src.resize((1920, 720), Image.Resampling.LANCZOS), flood_only=True, threshold=236)
        karst = make_seamless_horizontal(karst, 150)
        karst.save(STAGE_DIR / "karst_mountains_mist.png")

    # 3. Hmong Highland Timber Village Terraces (1920x720 cutout)
    with Image.open(SRC_DIR / "hmong_village_src.jpg") as src:
        vil = key_out_white_bg(src.resize((1920, 720), Image.Resampling.LANCZOS), flood_only=True, threshold=236)
        vil = make_seamless_horizontal(vil, 140)
        vil.save(STAGE_DIR / "village_terraces_bg.png")

    # 4. Cool-Sage Organic Bamboo Grove Mid (1920x740 full white-key cutout — crisp stalks, no ghosting)
    with Image.open(SRC_DIR / "bamboo_grove_src.jpg") as src:
        mid = key_out_white_bg(src.resize((1920, 740), Image.Resampling.LANCZOS), flood_only=False, threshold=234)
        mid.save(STAGE_DIR / "bamboo_grove_mid.png")

        # 5. Foreground Framing Silhouettes (1920x360 dark lush fronds framing bottom lip & outer corners)
        fg_src = mid.crop((0, 0, 1920, 360)).resize((1920, 360), Image.Resampling.LANCZOS)
        fg = Image.new("RGBA", (1920, 360), (0, 0, 0, 0))
        fpx = fg_src.load()
        opx = fg.load()
        for y in range(360):
            # Smooth vertical fade-in near bottom edge so center combat lane stays 100% readable
            lip_fade = max(0.0, min(1.0, (y - 210) / 110.0))
            for x in range(1920):
                corner_fade = max(0.0, 1.0 - x / 220.0) if x < 220 else (max(0.0, (x - 1700) / 220.0) if x > 1700 else 0.0)
                mask_w = max(lip_fade, corner_fade * max(0.0, (y - 60) / 260.0))
                a = fpx[x, y][3]
                if a > 25 and mask_w > 0.02:
                    opx[x, y] = (16, 30, 22, int(min(225, a * mask_w * 0.94)))
        fg = fg.filter(ImageFilter.GaussianBlur(radius=1.6))
        fg.save(STAGE_DIR / "bamboo_canopy_fg.png")

    # 6. Hand-painted Red-Ochre Laterite Trail Ground (1920x520 seamless + organic top feather)
    with Image.open(SRC_DIR / "laterite_trail_src.jpg") as src:
        trail = make_seamless_horizontal(src.resize((1920, 520), Image.Resampling.LANCZOS), 160)
        trail = feather_trail_top_edge(trail, base_feather=36)
        trail.save(STAGE_DIR / "laterite_trail_ground.png")


def gen_props_hazards_and_vfx() -> None:
    # Destructible Kawm Basket (3x1 sheet of 140x150, 2x supersampled)
    kb = Image.new("RGBA", (420, 150), (0, 0, 0, 0))
    kd = ImageDraw.Draw(kb)
    for fi, tilt in enumerate((0, 8)):
        ox = fi * 140 + 70 + tilt
        kd.polygon([(ox - 34, 42), (ox + 34, 42), (ox + 22, 134), (ox - 22, 134)], fill=(192, 148, 84, 255), outline=INK)
        for wy in range(56, 130, 16):
            kd.line((ox - 28, wy, ox + 28, wy), fill=TIMBER_VILLAGE, width=3)
        kd.rectangle((ox - 36, 36, ox + 36, 48), fill=TIMBER_VILLAGE, outline=INK, width=3)
        kd.rectangle((ox - 30, 62, ox + 30, 72), fill=PAJ_RED, outline=INK, width=2)
        kd.rectangle((ox - 12, 63, ox + 12, 71), fill=PAJ_TEAL)
    ox = 2 * 140 + 70
    for sx, sy, w_, h_ in ((-34, 114, 38, 12), (4, 122, 42, 12), (-16, 102, 34, 10)):
        kd.rectangle((ox + sx, sy, ox + sx + w_, sy + h_), fill=(186, 144, 82, 255), outline=INK, width=2)
    kb.save(PROPS_DIR / "kawm_basket_sheet.png")

    # Destructible Wood Crate (3x1 sheet of 140x150)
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

    # Zone 1 Landmark: Wooden Hmong Village Gateposts w/ Paj Ntaub Pennant
    vg = Image.new("RGBA", (360, 280), (0, 0, 0, 0))
    vd = ImageDraw.Draw(vg)
    vd.rectangle((36, 42, 66, 272), fill=TIMBER_VILLAGE, outline=INK, width=3)
    vd.rectangle((294, 42, 324, 272), fill=TIMBER_VILLAGE, outline=INK, width=3)
    vd.rectangle((20, 36, 340, 64), fill=TIMBER_VILLAGE, outline=INK, width=3)
    vd.rectangle((70, 64, 290, 102), fill=PAJ_RED, outline=INK, width=3)
    for gx in range(84, 278, 28):
        vd.polygon([(gx, 83), (gx + 10, 70), (gx + 20, 83), (gx + 10, 96)], fill=PAJ_TEAL, outline=CREAM)
    vg.save(PROPS_DIR / "village_gate_paj_ntaub.png")

    # Zone 2 Landmark: Mossy Stone Spirit Marker w/ Bamboo & Incense
    sm = Image.new("RGBA", (180, 220), (0, 0, 0, 0))
    smd = ImageDraw.Draw(sm)
    smd.rounded_rectangle((46, 56, 134, 206), radius=24, fill=(116, 124, 116, 255), outline=INK, width=3)
    smd.ellipse((40, 46, 126, 86), fill=BAMBOO_NEAR, outline=INK, width=3)
    smd.rectangle((66, 174, 114, 206), fill=TIMBER_VILLAGE, outline=INK, width=2)
    for ix in (78, 90, 102):
        smd.line((ix, 174, ix, 146), fill=PAJ_RED, width=3)
        smd.ellipse((ix - 3, 142, ix + 3, 148), fill=(255, 220, 120, 255))
    sm.save(PROPS_DIR / "spirit_marker.png")

    # Zone 3 Landmark: Weathered Timber Creek Footbridge
    br = Image.new("RGBA", (420, 420), (0, 0, 0, 0))
    bd = ImageDraw.Draw(br)
    bd.polygon([(140, 0), (290, 0), (245, 420), (95, 420)], fill=(72, 146, 162, 230), outline=INK)
    for wy in range(28, 400, 56):
        bd.line((150, wy, 230, wy + 12), fill=(190, 232, 238, 195), width=4)
    bd.rectangle((24, 52, 396, 372), fill=TIMBER_VILLAGE, outline=INK, width=4)
    for px in range(54, 384, 34):
        bd.line((px, 54, px, 370), fill=INK, width=3)
    bd.rectangle((20, 40, 400, 56), fill=(138, 102, 68, 255), outline=INK, width=3)
    bd.rectangle((20, 366, 400, 382), fill=(138, 102, 68, 255), outline=INK, width=3)
    br.save(PROPS_DIR / "timber_bridge.png")

    # Zone 4 Landmark: Circular Sunlit Boss Clearing Ring (alpha composited cleanly)
    cl = Image.new("RGBA", (760, 320), (0, 0, 0, 0))
    layer1 = Image.new("RGBA", (760, 320), (0, 0, 0, 0))
    ImageDraw.Draw(layer1).ellipse((18, 18, 742, 302), fill=(255, 230, 153, 52), outline=(122, 67, 46, 175), width=8)
    layer2 = Image.new("RGBA", (760, 320), (0, 0, 0, 0))
    ImageDraw.Draw(layer2).ellipse((86, 52, 674, 268), fill=(255, 236, 172, 42))
    cl = Image.alpha_composite(cl, layer1)
    cl = Image.alpha_composite(cl, layer2)
    cl.save(PROPS_DIR / "boss_clearing_ring.png")

    # Hazard 1: Falling Bamboo Snare Log (210x44)
    hb = Image.new("RGBA", (210, 44), (0, 0, 0, 0))
    hbd = ImageDraw.Draw(hb)
    hbd.rounded_rectangle((6, 8, 204, 36), radius=10, fill=(96, 140, 70, 255), outline=INK, width=3)
    for nx in (56, 110, 162):
        hbd.line((nx, 8, nx, 36), fill=INK, width=4)
    hbd.line((12, 14, 196, 14), fill=(198, 224, 146, 200), width=3)
    hb.save(SHARED_DIR / "hazard_bamboo_log.png")

    # Hazard 2: Rolling Mossy Creek Log (84x84 circular cross-section)
    rl = Image.new("RGBA", (84, 84), (0, 0, 0, 0))
    rld = ImageDraw.Draw(rl)
    rld.ellipse((6, 6, 78, 78), fill=TIMBER_VILLAGE, outline=INK, width=4)
    rld.ellipse((16, 16, 68, 68), fill=(168, 126, 82, 255), outline=INK, width=3)
    rld.ellipse((28, 28, 56, 56), outline=TIMBER_VILLAGE, width=3)
    rld.arc((8, 8, 76, 76), 190, 320, fill=BAMBOO_NEAR, width=7)
    rl.save(SHARED_DIR / "hazard_rolling_log.png")

    # Diagonal golden-hour sunbeams (properly alpha-composited)
    sb = Image.new("RGBA", (1920, 1080), (0, 0, 0, 0))
    for sx, top_w, bot_w, alpha in ((140, 180, 320, 42), (560, 220, 380, 48), (1060, 190, 340, 42), (1480, 240, 400, 50)):
        shaft = Image.new("RGBA", (1920, 1080), (0, 0, 0, 0))
        ImageDraw.Draw(shaft).polygon([(sx, 0), (sx + top_w, 0), (sx + bot_w + 340, 1080), (sx + 220, 1080)], fill=(255, 230, 153, alpha))
        sb = Image.alpha_composite(sb, shaft)
    sb.save(STAGE_DIR / "sunbeam_shafts.png")

    # Particle textures
    pl = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    pld = ImageDraw.Draw(pl)
    pld.ellipse((4, 4, 28, 28), fill=(255, 230, 153, 80))
    pld.polygon([(6, 18), (18, 6), (26, 14), (14, 26)], fill=(255, 236, 170, 235), outline=(122, 92, 38, 180))
    pl.save(SHARED_DIR / "particle_pollen_leaf.png")

    smk = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    smkd = ImageDraw.Draw(smk)
    smkd.ellipse((4, 4, 44, 44), fill=(242, 244, 240, 72))
    smkd.ellipse((10, 10, 38, 38), fill=(248, 249, 246, 140))
    smkd.ellipse((15, 14, 33, 32), fill=(255, 255, 252, 185))
    smk.save(SHARED_DIR / "particle_smoke_puff.png")

    # Sprite-backed cel VFX sheets in game/art/vfx/
    VFX_DIR.mkdir(parents=True, exist_ok=True)
    # 1. Hit Spark 4-frame sheet (4x1 of 140x140)
    hs = Image.new("RGBA", (560, 140), (0, 0, 0, 0))
    hsd = ImageDraw.Draw(hs)
    for fi in range(4):
        cx, cy = fi * 140 + 70, 70
        rad = 26 + fi * 12
        inner = rad * (0.45 if fi < 2 else 0.62)
        alpha = int(255 * (1.0 - fi * 0.22))
        pts = []
        for i in range(16):
            ang = math.tau * i / 16.0 + fi * 0.14
            r = rad * (1.22 if i % 4 == 0 else 1.0) if i % 2 == 0 else inner
            pts.append((cx + math.cos(ang) * r, cy + math.sin(ang) * r))
        hsd.polygon(pts, fill=(255, 140, 36, alpha), outline=(30, 25, 24, alpha))
        if fi < 3:
            hsd.ellipse((cx - inner * 0.72, cy - inner * 0.72, cx + inner * 0.72, cy + inner * 0.72), fill=(255, 244, 184, alpha))
    hs.save(VFX_DIR / "hit_spark_sheet.png")

    # 2. Dust Puff 5-frame sheet (5x1 of 140x100)
    dp = Image.new("RGBA", (700, 100), (0, 0, 0, 0))
    dpd = ImageDraw.Draw(dp)
    for fi in range(5):
        cx, cy = fi * 140 + 70, 68
        spread = 10 + fi * 10
        rad = max(7, 20 - fi * 2)
        alpha = int(235 * (1.0 - fi * 0.18))
        for ox, oy in ((-spread, -fi * 5), (spread, -fi * 5), (0, -6 - fi * 6)):
            dpd.ellipse((cx + ox - rad, cy + oy - rad, cx + ox + rad, cy + oy + rad), fill=(198, 134, 92, alpha), outline=(30, 25, 24, alpha), width=3)
            dpd.ellipse((cx + ox - rad * 0.65, cy + oy - rad * 0.75, cx + ox + rad * 0.55, cy + oy + rad * 0.35), fill=(240, 208, 168, alpha))
    dp.save(VFX_DIR / "dust_puff_sheet.png")

    # 3. Ground Crack sprite (220x100)
    gc = Image.new("RGBA", (220, 100), (0, 0, 0, 0))
    gcd = ImageDraw.Draw(gc)
    gcd.ellipse((54, 28, 166, 72), fill=(122, 67, 46, 195), outline=INK, width=3)
    gcd.ellipse((86, 40, 134, 60), fill=(30, 25, 24, 215))
    for tx, ty in ((204, 54), (16, 46), (176, 78), (40, 74), (168, 24), (50, 26)):
        mx, my = (110 + tx) // 2, (50 + ty) // 2 + (5 if tx > 110 else -5)
        gcd.line((110, 50, mx, my, tx, ty), fill=(122, 67, 46, 230), width=7)
        gcd.line((110, 50, mx, my, tx, ty), fill=INK, width=3)
    gc.save(VFX_DIR / "ground_crack.png")

    # 4. Smooth radial PointLight2D falloff texture (256x256)
    light_img = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    lpx = light_img.load()
    for y in range(256):
        dy = (y - 127.5) / 127.5
        for x in range(256):
            dx = (x - 127.5) / 127.5
            r = math.sqrt(dx * dx + dy * dy)
            if r < 1.0:
                falloff = (1.0 - r * r) ** 2.1
                v = int(round(255.0 * falloff))
                lpx[x, y] = (v, v, v, v)
    light_img.save(VFX_DIR / "light_radial_soft.png")

    # 5. Soft glowing golden sun-mote / firefly particle (24x24)
    mote = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
    mpx = mote.load()
    for y in range(24):
        dy = (y - 11.5) / 11.5
        for x in range(24):
            dx = (x - 11.5) / 11.5
            r = math.sqrt(dx * dx + dy * dy)
            if r < 1.0:
                core = max(0.0, 1.0 - r * 1.65)
                halo = (1.0 - r) ** 2.2
                a = int(round(255.0 * min(1.0, halo * 0.9 + core * 0.6)))
                rr = int(round(255.0))
                gg = int(round(234.0 + 21.0 * core))
                bb = int(round(145.0 + 95.0 * core))
                mpx[x, y] = (rr, gg, bb, a)
    mote.save(SHARED_DIR / "particle_sun_mote.png")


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
    expected_shared = (
        "particle_pollen_leaf.png",
        "particle_smoke_puff.png",
        "particle_sun_mote.png",
        "hazard_bamboo_log.png",
        "hazard_rolling_log.png",
    )
    expected_vfx = ("hit_spark_sheet.png", "dust_puff_sheet.png", "ground_crack.png", "light_radial_soft.png")

    if args.check:
        missing = [str(STAGE_DIR / f) for f in expected_stage if not (STAGE_DIR / f).exists()]
        missing += [str(PROPS_DIR / f) for f in expected_props if not (PROPS_DIR / f).exists()]
        missing += [str(SHARED_DIR / f) for f in expected_shared if not (SHARED_DIR / f).exists()]
        missing += [str(VFX_DIR / f) for f in expected_vfx if not (VFX_DIR / f).exists()]
        if missing:
            print("MISSING STAGE/VFX ART:", missing, file=sys.stderr)
            return 1
        print(f"OK: Verified {len(expected_stage)} Stage 1 layers, {len(expected_props)} props, {len(expected_shared)} shared/hazard sprites, and {len(expected_vfx)} VFX sheets.")
        return 0

    STAGE_DIR.mkdir(parents=True, exist_ok=True)
    PROPS_DIR.mkdir(parents=True, exist_ok=True)
    SHARED_DIR.mkdir(parents=True, exist_ok=True)
    VFX_DIR.mkdir(parents=True, exist_ok=True)
    process_painted_layers()
    gen_props_hazards_and_vfx()
    print(f"Processed painted Stage 1 layers into {STAGE_DIR} and generated props/hazards/VFX.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
