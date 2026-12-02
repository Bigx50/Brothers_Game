#!/usr/bin/env python3
"""Crop 256x256 transparent expression portraits from docs/art_refs/*.png.

Generates:
    game/art/portraits/<brother>/{neutral,grit,hurt,laugh}.png  (primary Phase 1 path)
    game/assets/portraits/<brother>_{neutral,grit,hurt,laugh}.png  (legacy mirror)

Usage:
    python3 tools/crop_portraits.py
"""

from __future__ import annotations

from collections import deque
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
ART_REFS = ROOT / "docs" / "art_refs"
PRIMARY_OUT = ROOT / "game" / "art" / "portraits"
LEGACY_OUT = ROOT / "game" / "assets" / "portraits"
TARGET_SIZE = (256, 256)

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


def remove_outer_background(img: Image.Image, tolerance: int = 34) -> Image.Image:
    """Flood-fill outer flat sheet backdrop from corners into clean transparency."""
    rgba = img.convert("RGBA")
    w, h = rgba.size
    px = rgba.load()
    bg = px[0, 0]
    visited = bytearray(w * h)
    q: deque[tuple[int, int]] = deque()

    def close_to_bg(c: tuple[int, int, int, int]) -> bool:
        return (
            abs(c[0] - bg[0]) <= tolerance
            and abs(c[1] - bg[1]) <= tolerance
            and abs(c[2] - bg[2]) <= tolerance
        )

    for sx in (0, w - 1):
        for sy in range(h):
            if close_to_bg(px[sx, sy]):
                visited[sy * w + sx] = 1
                q.append((sx, sy))
    for sy in (0, h - 1):
        for sx in range(w):
            idx = sy * w + sx
            if not visited[idx] and close_to_bg(px[sx, sy]):
                visited[idx] = 1
                q.append((sx, sy))

    while q:
        x, y = q.popleft()
        px[x, y] = (0, 0, 0, 0)
        for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
            if 0 <= nx < w and 0 <= ny < h:
                idx = ny * w + nx
                if not visited[idx] and close_to_bg(px[nx, ny]):
                    visited[idx] = 1
                    q.append((nx, ny))
    return rgba


def make_transparent_portrait(img: Image.Image, box: tuple[int, int, int, int]) -> Image.Image:
    left, top, right, bottom = box
    cropped = img.crop((max(0, left), max(0, top), min(img.width, right), min(img.height, bottom)))
    clean = remove_outer_background(cropped)
    side = max(clean.width, clean.height)
    square = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    square.paste(clean, ((side - clean.width) // 2, (side - clean.height) // 2), clean)
    return square.resize(TARGET_SIZE, Image.Resampling.LANCZOS)


def main() -> int:
    LEGACY_OUT.mkdir(parents=True, exist_ok=True)
    generated = 0
    for brother, (filename, moods) in PORTRAIT_CROPS.items():
        src_path = ART_REFS / filename
        if not src_path.exists():
            raise FileNotFoundError(f"Missing art ref: {src_path}")
        out_dir = PRIMARY_OUT / brother
        out_dir.mkdir(parents=True, exist_ok=True)
        with Image.open(src_path) as sheet:
            for mood, box in moods.items():
                portrait = make_transparent_portrait(sheet, box)
                portrait.save(out_dir / f"{mood}.png")
                portrait.save(LEGACY_OUT / f"{brother}_{mood}.png")
                generated += 1
    print(f"Generated {generated} transparent 256x256 portraits in {PRIMARY_OUT} (mirrored to {LEGACY_OUT}).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
