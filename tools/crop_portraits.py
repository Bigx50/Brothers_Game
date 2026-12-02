#!/usr/bin/env python3
"""Crop square 256x256 expression portraits from docs/art_refs/*.png.

Generates:
    game/assets/portraits/<brother>_{neutral,grit,hurt,laugh}.png

Usage:
    python3 tools/crop_portraits.py
"""

from __future__ import annotations

from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
ART_REFS = ROOT / "docs" / "art_refs"
OUT_DIR = ROOT / "game" / "assets" / "portraits"
TARGET_SIZE = (256, 256)

# Crop boxes (left, top, right, bottom) measured on 1024x576 reference sheets.
# Characters with 3 distinct portraits map the 4th mood to the closest expression.
PORTRAIT_CROPS: dict[str, tuple[str, dict[str, tuple[int, int, int, int]]]] = {
    "long": (
        "Long.png",
        {
            "neutral": (535, 182, 703, 398),
            "grit": (696, 182, 864, 398),
            "hurt": (854, 182, 1020, 398),
            "laugh": (535, 182, 703, 398),
        },
    ),
    "pachai": (
        "PaChai.png",
        {
            "neutral": (596, 46, 804, 272),
            "grit": (796, 46, 1004, 272),
            "hurt": (596, 286, 804, 514),
            "laugh": (796, 286, 1004, 514),
        },
    ),
    "anong": (
        "Anong.png",
        {
            "neutral": (740, 0, 962, 189),
            "grit": (740, 193, 962, 381),
            "hurt": (740, 193, 962, 381),
            "laugh": (740, 385, 962, 574),
        },
    ),
    "phouma": (
        "Phouma.png",
        {
            "neutral": (612, 52, 804, 268),
            "grit": (802, 52, 998, 268),
            "hurt": (612, 286, 804, 504),
            "laugh": (802, 286, 998, 504),
        },
    ),
}


def make_square_crop(img: Image.Image, box: tuple[int, int, int, int]) -> Image.Image:
    """Crop box, fit into a square canvas preserving background color, and resize to 256x256."""
    left, top, right, bottom = box
    left = max(0, left)
    top = max(0, top)
    right = min(img.width, right)
    bottom = min(img.height, bottom)
    cropped = img.crop((left, top, right, bottom)).convert("RGBA")

    # Sample top-left pixel as padding background so aspect squaring is seamless
    bg_color = cropped.getpixel((0, 0))
    side = max(cropped.width, cropped.height)
    square = Image.new("RGBA", (side, side), bg_color)
    offset = ((side - cropped.width) // 2, (side - cropped.height) // 2)
    square.paste(cropped, offset, cropped)
    resized = square.resize(TARGET_SIZE, Image.Resampling.LANCZOS)

    # Apply subtle rounded-corner mask for clean cartoon HUD badges
    mask = Image.new("L", TARGET_SIZE, 0)
    draw = ImageDraw.Draw(mask)
    draw.rounded_rectangle((4, 4, TARGET_SIZE[0] - 5, TARGET_SIZE[1] - 5), radius=28, fill=255)
    resized.putalpha(mask)
    return resized


def main() -> int:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    generated = 0
    for brother, (filename, moods) in PORTRAIT_CROPS.items():
        src_path = ART_REFS / filename
        if not src_path.exists():
            raise FileNotFoundError(f"Missing art ref: {src_path}")
        with Image.open(src_path) as sheet:
            for mood, box in moods.items():
                portrait = make_square_crop(sheet, box)
                out_path = OUT_DIR / f"{brother}_{mood}.png"
                portrait.save(out_path)
                generated += 1
    print(f"Generated {generated} expression portraits in {OUT_DIR}.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
