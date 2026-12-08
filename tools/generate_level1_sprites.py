#!/usr/bin/env python3
"""Deterministic cel-shaded 12 FPS sprite sheet generator for BROTHERS Level 1.

Reads game/art/animation_manifest.json and exports production-grid PNG sheets:
  - 4 Playable Brothers (320x320 cells): game/art/characters/{long,pachai,anong,phouma}/
  - 3 Level 1 Minions (320x320 cells): game/art/enemies/{bamboo_stalker,boar_bruiser,sling_imp}/
  - Forest Troll Boss (560x560 cells): game/art/bosses/forest_troll/
  - Shared sprites: game/art/shared/{ground_shadow,player_ring,metal_pipe,egg_roll,proj_forest_stone}.png

Usage:
    python3 tools/generate_level1_sprites.py
    python3 tools/generate_level1_sprites.py --check
"""

from __future__ import annotations

import argparse
import json
import math
import sys
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
GAME_DIR = ROOT / "game"
MANIFEST_PATH = GAME_DIR / "art" / "animation_manifest.json"
SHARED_DIR = GAME_DIR / "art" / "shared"

INK = (30, 25, 24, 255)          # #1E1918 comic ink outline
RIM = (255, 230, 153, 220)       # #FFE699 warm rim highlight
SKIN = (236, 174, 120, 255)
SKIN_SHADE = (204, 138, 86, 255)
WHITE = (248, 246, 240, 255)
GOLD_FX = (255, 214, 48, 220)
AMBER_FX = (255, 140, 36, 230)
GREEN_FX = (62, 224, 114, 215)
BLUE_FX = (54, 156, 255, 220)
RED_FX = (255, 77, 77, 230)


def darken(rgba: tuple[int, int, int, int], factor: float = 0.76) -> tuple[int, int, int, int]:
    return (int(rgba[0] * factor), int(rgba[1] * factor), int(rgba[2] * factor), rgba[3])


def lighten(rgba: tuple[int, int, int, int], factor: float = 1.18) -> tuple[int, int, int, int]:
    return (min(255, int(rgba[0] * factor)), min(255, int(rgba[1] * factor)), min(255, int(rgba[2] * factor)), rgba[3])


class SupersampledCanvas:
    """2x supersampled RGBA drawing surface with true alpha compositing for translucent fills/strokes."""

    def __init__(self, width: int, height: int, scale: int = 2) -> None:
        self.target_size = (width, height)
        self.scale = scale
        self.img = Image.new("RGBA", (width * scale, height * scale), (0, 0, 0, 0))
        self._draw = ImageDraw.Draw(self.img)

    @staticmethod
    def _is_translucent(color: tuple[int, int, int, int] | None) -> bool:
        return color is not None and len(color) == 4 and 0 < color[3] < 255

    def _s_box(self, box: tuple[float, float, float, float]) -> tuple[float, float, float, float]:
        s = self.scale
        return (box[0] * s, box[1] * s, box[2] * s, box[3] * s)

    def _s_pts(self, pts: list[tuple[float, float]] | tuple[float, float, float, float]) -> object:
        s = self.scale
        if isinstance(pts, tuple) and len(pts) == 4 and isinstance(pts[0], (int, float)):
            return (pts[0] * s, pts[1] * s, pts[2] * s, pts[3] * s)
        return [(p[0] * s, p[1] * s) for p in pts]  # type: ignore[index]

    def _exec(self, translucent: bool, fn) -> None:
        if translucent:
            layer = Image.new("RGBA", self.img.size, (0, 0, 0, 0))
            fn(ImageDraw.Draw(layer))
            self.img = Image.alpha_composite(self.img, layer)
            self._draw = ImageDraw.Draw(self.img)
        else:
            fn(self._draw)

    def rounded_rectangle(self, box: tuple[float, float, float, float], radius: int = 0, fill=None, outline=None, width: int = 1) -> None:
        s = self.scale
        self._exec(
            self._is_translucent(fill) or self._is_translucent(outline),
            lambda dr: dr.rounded_rectangle(self._s_box(box), radius=radius * s, fill=fill, outline=outline, width=max(1, width * s)),
        )

    def rectangle(self, box: tuple[float, float, float, float], fill=None, outline=None, width: int = 1) -> None:
        s = self.scale
        self._exec(
            self._is_translucent(fill) or self._is_translucent(outline),
            lambda dr: dr.rectangle(self._s_box(box), fill=fill, outline=outline, width=max(1, width * s)),
        )

    def ellipse(self, box: tuple[float, float, float, float], fill=None, outline=None, width: int = 1) -> None:
        s = self.scale
        self._exec(
            self._is_translucent(fill) or self._is_translucent(outline),
            lambda dr: dr.ellipse(self._s_box(box), fill=fill, outline=outline, width=max(1, width * s)),
        )

    def arc(self, box: tuple[float, float, float, float], start: float, end: float, fill=None, width: int = 1) -> None:
        s = self.scale
        self._exec(
            self._is_translucent(fill),
            lambda dr: dr.arc(self._s_box(box), start, end, fill=fill, width=max(1, width * s)),
        )

    def pieslice(self, box: tuple[float, float, float, float], start: float, end: float, fill=None, outline=None, width: int = 1) -> None:
        s = self.scale
        self._exec(
            self._is_translucent(fill) or self._is_translucent(outline),
            lambda dr: dr.pieslice(self._s_box(box), start, end, fill=fill, outline=outline, width=max(1, width * s)),
        )

    def line(self, xy, fill=None, width: int = 1) -> None:
        s = self.scale
        self._exec(
            self._is_translucent(fill),
            lambda dr: dr.line(self._s_pts(xy), fill=fill, width=max(1, width * s)),
        )

    def polygon(self, xy, fill=None, outline=None, width: int = 2) -> None:
        s = self.scale
        self._exec(
            self._is_translucent(fill) or self._is_translucent(outline),
            lambda dr: dr.polygon(self._s_pts(xy), fill=fill, outline=outline, width=max(1, width * s)),
        )

    def finish(self) -> Image.Image:
        return self.img.resize(self.target_size, Image.Resampling.LANCZOS)


def draw_cel_rect(
    d: SupersampledCanvas,
    box: tuple[float, float, float, float],
    fill: tuple[int, int, int, int],
    radius: int = 8,
    outline_w: int = 3,
) -> None:
    x0, y0, x1, y1 = box
    if x1 <= x0 or y1 <= y0:
        return
    d.rounded_rectangle((x0, y0, x1, y1), radius=radius, fill=fill, outline=INK, width=outline_w)
    # 2-tone cel shadow along lower-left edge
    sh_w = max(4.0, (x1 - x0) * 0.30)
    d.rounded_rectangle(
        (x0 + outline_w, y0 + (y1 - y0) * 0.50, x0 + sh_w, y1 - outline_w),
        radius=max(2, radius // 2),
        fill=darken(fill, 0.76),
    )
    # Subtle warm top rim highlight (alpha-composited)
    if (x1 - x0) > radius * 2 + 4:
        d.line((x0 + radius, y0 + outline_w + 1.5, x1 - radius, y0 + outline_w + 1.5), fill=RIM, width=2)


def draw_cel_ellipse(
    d: SupersampledCanvas,
    cx: float,
    cy: float,
    rx: float,
    ry: float,
    fill: tuple[int, int, int, int],
    outline_w: int = 3,
) -> None:
    d.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=fill, outline=INK, width=outline_w)
    # Lower-left cel crescent shade
    d.arc((cx - rx + outline_w + 1, cy - ry + outline_w + 1, cx + rx - outline_w - 1, cy + ry - outline_w - 1), 65, 195, fill=darken(fill, 0.78), width=max(3, int(min(rx, ry) * 0.22)))
    d.arc((cx - rx + 3, cy - ry + 3, cx + rx - 3, cy + ry - 3), 215, 330, fill=RIM, width=2)


def draw_smear_arc(
    d: SupersampledCanvas,
    cx: float,
    cy: float,
    rx: float,
    ry: float,
    color: tuple[int, int, int, int],
    start_deg: int = -75,
    end_deg: int = 70,
    width: int = 18,
) -> None:
    # Soft outer translucent glow + bold cel-inked smear core
    glow_col = (color[0], color[1], color[2], 95)
    d.arc((cx - rx - 3, cy - ry - 3, cx + rx + 3, cy + ry + 3), start_deg - 4, end_deg + 4, fill=glow_col, width=width + 10)
    d.arc((cx - rx, cy - ry, cx + rx, cy + ry), start_deg, end_deg, fill=INK, width=width + 4)
    d.arc((cx - rx, cy - ry, cx + rx, cy + ry), start_deg, end_deg, fill=color, width=width)
    d.arc((cx - rx + 4, cy - ry + 4, cx + rx - 4, cy + ry - 4), start_deg + 8, end_deg - 8, fill=(255, 250, 215, 225), width=max(4, width // 3))


BROTHER_PALETTES: dict[str, dict[str, tuple[int, int, int, int] | float]] = {
    "long": {
        "primary": (245, 183, 0, 255),     # #F5B700
        "secondary": (31, 36, 45, 255),    # #1F242D
        "pants": (34, 54, 96, 255),
        "shoe": (245, 183, 0, 255),
        "glove": (236, 174, 120, 255),
        "fx": GOLD_FX,
        "width_scale": 0.96,
        "height_scale": 0.98,
    },
    "pachai": {
        "primary": (40, 180, 70, 255),     # #28B446
        "secondary": (244, 242, 234, 255), # #F4F2EA
        "pants": (118, 110, 82, 255),
        "shoe": (40, 180, 70, 255),
        "glove": (38, 40, 46, 255),
        "fx": GREEN_FX,
        "width_scale": 1.0,
        "height_scale": 1.02,
    },
    "anong": {
        "primary": (30, 100, 216, 255),    # #1E64D8
        "secondary": (44, 166, 164, 255),  # #2CA6A4
        "pants": (30, 34, 46, 255),
        "shoe": (30, 100, 216, 255),
        "glove": (30, 100, 216, 255),
        "fx": BLUE_FX,
        "width_scale": 0.98,
        "height_scale": 1.03,
    },
    "phouma": {
        "primary": (217, 43, 43, 255),     # #D92B2B
        "secondary": (85, 92, 59, 255),    # #555C3B camo
        "pants": (46, 48, 56, 255),
        "shoe": (217, 43, 43, 255),
        "glove": (217, 43, 43, 255),
        "fx": AMBER_FX,
        "width_scale": 1.24,
        "height_scale": 1.04,
    },
}


def compute_brother_pose(clip: str, frame: int, total: int) -> dict[str, float | bool]:
    t = frame / max(1, total - 1) if total > 1 else 0.0
    pose: dict[str, float | bool] = {
        "lean": 0.0, "bob": 0.0, "stride": 0.0, "punch_x": 0.0, "punch_y": 0.0,
        "kick_x": 0.0, "smear": False, "special_aura": False, "pipe": False,
        "lying": False, "air_tumble": False, "tapping_glasses": False, "hurt": False,
        "scarf_wave": math.sin(t * math.tau) * 14.0,
    }
    if clip == "idle":
        pose["bob"] = math.sin(t * math.tau) * 3.5
    elif clip == "walk":
        pose["stride"] = math.sin(t * math.tau) * 26.0
        pose["bob"] = -abs(math.cos(t * math.tau)) * 6.0
        pose["lean"] = 8.0
    elif clip in ("jump_rise", "jump_fall"):
        pose["bob"] = -18.0 if clip == "jump_rise" else -6.0
        pose["stride"] = 16.0
    elif clip in ("attack_1", "attack_2", "attack_3", "attack_4", "air_attack", "pipe_attack"):
        active = (frame in (1, 2) if clip in ("attack_1", "attack_2", "air_attack") else frame in (2, 3, 4))
        pose["lean"] = 18.0 if active else -8.0
        pose["punch_x"] = 62.0 if active else -10.0
        pose["punch_y"] = -12.0 if clip == "attack_3" else 0.0
        pose["kick_x"] = 58.0 if (clip in ("attack_4", "air_attack") and active) else 0.0
        pose["smear"] = active
        pose["pipe"] = (clip == "pipe_attack")
    elif clip in ("special_1", "special_2"):
        active = 2 <= frame <= max(3, total - 3)
        pose["lean"] = 24.0 if active else -10.0
        pose["punch_x"] = 76.0 if active else -8.0
        pose["smear"] = active
        pose["special_aura"] = True
    elif clip in ("grab_hold", "grab_throw"):
        pose["lean"] = 14.0 if clip == "grab_hold" else (-14.0 if frame < 2 else 26.0)
        pose["punch_x"] = 36.0 if clip == "grab_hold" else (68.0 if frame >= 2 else -18.0)
        pose["smear"] = (clip == "grab_throw" and frame in (2, 3))
    elif clip == "hurt_light":
        pose["lean"] = -20.0
        pose["hurt"] = True
    elif clip == "knockdown_air":
        pose["air_tumble"] = True
        pose["hurt"] = True
    elif clip == "knockdown_ground":
        pose["lying"] = True
        pose["hurt"] = True
    elif clip == "getup":
        pose["bob"] = (1.0 - t) * 32.0
        pose["tapping_glasses"] = True
    return pose


def draw_brother_frame(brother: str, clip: str, frame: int, total: int) -> Image.Image:
    d = SupersampledCanvas(320, 320, scale=2)
    pal = BROTHER_PALETTES[brother]
    primary = pal["primary"]
    secondary = pal["secondary"]
    pants = pal["pants"]
    shoe = pal["shoe"]
    glove = pal["glove"]
    fx = pal["fx"]
    ws = float(pal["width_scale"])
    hs = float(pal["height_scale"])
    pose = compute_brother_pose(clip, frame, total)

    cx = 160.0 + float(pose["lean"]) * 0.45
    foot_y = 294.0 + float(pose["bob"])

    if bool(pose["lying"]):
        # Grounded knockdown pose (Phouma's glasses stay visibly on!)
        draw_cel_rect(d, (72, 240, 178, 286), primary, radius=14)
        draw_cel_rect(d, (170, 248, 248, 284), pants, radius=10)
        draw_cel_ellipse(d, 72, 250, 26, 24, SKIN)
        _draw_brother_headgear(d, brother, 72, 250, True, False)
        return d.finish()

    if bool(pose["air_tumble"]):
        # Mid-air tumble pose
        draw_cel_rect(d, (112, 134, 198, 206), primary, radius=14)
        draw_cel_rect(d, (160, 178, 224, 214), pants, radius=10)
        draw_cel_ellipse(d, 118, 126, 26, 25, SKIN)
        _draw_brother_headgear(d, brother, 118, 126, True, False)
        return d.finish()

    # Special aura behind character
    if bool(pose["special_aura"]):
        if brother == "pachai":
            draw_smear_arc(d, cx, foot_y - 105, 118, 52, GREEN_FX, 0, 355, width=20)
        elif brother == "long":
            draw_smear_arc(d, cx + 14, foot_y - 115, 114, 78, GOLD_FX, -80, 80, width=24)
        elif brother == "anong":
            draw_smear_arc(d, cx + 42, foot_y - 122, 112, 46, BLUE_FX, -55, 55, width=22)
            draw_smear_arc(d, cx + 52, foot_y - 122, 92, 34, AMBER_FX, -45, 45, width=12)
        elif brother == "phouma":
            draw_smear_arc(d, cx, foot_y - 26, 124, 34, AMBER_FX, 15, 345, width=18)

    # Legs & chunky cartoon sneakers
    stride = float(pose["stride"])
    kick_x = float(pose["kick_x"])
    leg_top = foot_y - 84.0 * hs
    draw_cel_rect(d, (cx - 28 * ws - stride * 0.5, leg_top, cx - 4 * ws - stride * 0.5, foot_y - 18), pants, radius=8)
    draw_cel_rect(d, (cx - 34 * ws - stride * 0.5, foot_y - 24, cx + 4 * ws - stride * 0.5, foot_y), shoe, radius=8)
    if kick_x > 10.0:
        draw_cel_rect(d, (cx + 4, leg_top + 6, cx + 42 + kick_x, leg_top + 34), pants, radius=8)
        draw_cel_rect(d, (cx + 34 + kick_x, leg_top + 2, cx + 70 + kick_x, leg_top + 36), shoe, radius=9)
    else:
        draw_cel_rect(d, (cx + 4 * ws + stride * 0.5, leg_top, cx + 28 * ws + stride * 0.5, foot_y - 18), pants, radius=8)
        draw_cel_rect(d, (cx + 2 * ws + stride * 0.5, foot_y - 24, cx + 40 * ws + stride * 0.5, foot_y), shoe, radius=8)

    # Torso (~92px tall)
    torso_w = 72.0 * ws
    torso_h = 90.0 * hs
    torso_top = leg_top - torso_h + 6
    torso_x0 = cx - torso_w * 0.5
    torso_x1 = cx + torso_w * 0.5
    draw_cel_rect(d, (torso_x0, torso_top, torso_x1, leg_top + 8), primary, radius=14)

    # Character-specific torso anchors
    if brother == "long":
        # Open black tee + gold chest star patch
        draw_cel_rect(d, (cx - 12, torso_top + 4, cx + 10, leg_top + 6), secondary, radius=4, outline_w=2)
        d.polygon([
            (cx + 18, torso_top + 18), (cx + 22, torso_top + 27), (cx + 31, torso_top + 27),
            (cx + 24, torso_top + 33), (cx + 27, torso_top + 42), (cx + 18, torso_top + 36),
            (cx + 9, torso_top + 42), (cx + 12, torso_top + 33), (cx + 5, torso_top + 27),
            (cx + 14, torso_top + 27),
        ], fill=primary, outline=INK)
    elif brother == "pachai":
        # Fluttering green neck scarf trailing behind
        wave = float(pose["scarf_wave"])
        d.polygon([
            (cx - 18, torso_top + 2),
            (cx - 64, torso_top + 10 + wave),
            (cx - 56, torso_top + 28 + wave),
            (cx - 14, torso_top + 18),
        ], fill=darken(primary, 0.88), outline=INK)
        draw_cel_rect(d, (cx - 28, torso_top - 4, cx + 28, torso_top + 16), darken(primary, 0.9), radius=7)
    elif brother == "anong":
        # Open blue zip hoodie + black tee + double gold chain w/ pendant
        draw_cel_rect(d, (cx - 14, torso_top + 4, cx + 14, leg_top + 6), (26, 28, 34, 255), radius=4, outline_w=2)
        d.line((cx - 14, torso_top + 4, cx - 14, leg_top + 6), fill=WHITE, width=3)
        d.line((cx + 14, torso_top + 4, cx + 14, leg_top + 6), fill=WHITE, width=3)
        chain_bob = math.sin((frame / max(1, total)) * math.tau) * 4.0
        d.arc((cx - 12, torso_top + 4, cx + 12, torso_top + 32 + chain_bob), 10, 170, fill=GOLD_FX, width=3)
        d.rectangle((cx - 4, torso_top + 28 + chain_bob, cx + 4, torso_top + 40 + chain_bob), fill=GOLD_FX, outline=INK, width=2)
    elif brother == "phouma":
        # Dark charcoal hoodie ("armor belly") + white jacket arm stripe
        draw_cel_rect(d, (cx - 24, torso_top + 6, cx + 22, leg_top + 8), (52, 54, 62, 255), radius=10, outline_w=2)
        d.line((torso_x0 + 8, torso_top + 10, torso_x0 + 8, leg_top + 4), fill=WHITE, width=5)

    # Head (~56px diameter)
    head_y = torso_top - 30.0
    head_x = cx + float(pose["lean"]) * 0.25
    draw_cel_ellipse(d, head_x, head_y, 28, 27, SKIN)
    # Eyes & expression
    eye_y = head_y - 2
    if bool(pose["hurt"]):
        d.line((head_x + 2, eye_y - 4, head_x + 10, eye_y + 2), fill=INK, width=3)
        d.line((head_x + 12, eye_y - 4, head_x + 20, eye_y + 2), fill=INK, width=3)
    else:
        d.ellipse((head_x + 2, eye_y - 4, head_x + 9, eye_y + 4), fill=INK)
        d.ellipse((head_x + 13, eye_y - 4, head_x + 20, eye_y + 4), fill=INK)
        d.arc((head_x + 2, head_y + 4, head_x + 19, head_y + 16), 15, 165, fill=INK, width=3)

    _draw_brother_headgear(d, brother, head_x, head_y, bool(pose["hurt"]), bool(pose["tapping_glasses"]))

    # Front striking arm + fist (Anong gets +25% reach extension!)
    reach_extra = 22.0 if brother == "anong" else 0.0
    punch_x = float(pose["punch_x"])
    fist_x = cx + 32.0 * ws + (punch_x + reach_extra if punch_x > 10.0 else punch_x * 0.5)
    fist_y = torso_top + 32.0 + float(pose["punch_y"])
    if bool(pose["tapping_glasses"]) and brother == "phouma":
        fist_x = head_x + 24.0
        fist_y = head_y - 2.0

    # Arm bridge
    d.line((cx + 16 * ws, torso_top + 28, fist_x, fist_y), fill=INK, width=18)
    d.line((cx + 16 * ws, torso_top + 28, fist_x, fist_y), fill=primary if brother != "pachai" else SKIN, width=12)
    draw_cel_ellipse(d, fist_x, fist_y, 16 if brother == "phouma" else 13, 14 if brother == "phouma" else 12, glove)

    if bool(pose["pipe"]):
        d.line((fist_x, fist_y, fist_x + 76, fist_y - 16), fill=INK, width=14)
        d.line((fist_x, fist_y, fist_x + 76, fist_y - 16), fill=(198, 208, 220, 255), width=8)
        d.line((fist_x + 4, fist_y - 2, fist_x + 72, fist_y - 17), fill=WHITE, width=2)

    if bool(pose["smear"]):
        smear_x = fist_x - 16 if kick_x <= 10.0 else cx + 32 + kick_x
        smear_y = fist_y if kick_x <= 10.0 else leg_top + 18
        draw_smear_arc(d, smear_x, smear_y, 46, 36, fx, -75, 75, width=16)

    return d.finish()


def _draw_brother_headgear(
    d: SupersampledCanvas,
    brother: str,
    hx: float,
    hy: float,
    is_hurt: bool,
    tapping_glasses: bool,
) -> None:
    if brother == "long":
        d.pieslice((hx - 30, hy - 31, hx + 30, hy + 5), 180, 360, fill=(31, 36, 45, 255), outline=INK, width=3)
        draw_cel_rect(d, (hx - 4, hy - 16, hx + 38, hy - 8), (31, 36, 45, 255), radius=3)
    elif brother == "pachai":
        d.pieslice((hx - 32, hy - 33, hx + 32, hy + 10), 170, 370, fill=(244, 242, 234, 255), outline=INK, width=3)
        draw_cel_rect(d, (hx - 16, hy - 28, hx + 24, hy - 11), (176, 102, 42, 255), radius=5)
        draw_cel_rect(d, (hx - 10, hy - 25, hx + 18, hy - 14), (48, 52, 58, 255), radius=3, outline_w=2)
    elif brother == "anong":
        d.pieslice((hx - 30, hy - 31, hx + 30, hy + 5), 180, 360, fill=(30, 34, 42, 255), outline=INK, width=3)
        draw_cel_rect(d, (hx - 4, hy - 16, hx + 38, hy - 8), (44, 166, 164, 255), radius=3)
        # Gold hoop earring on his LEFT ear (far-right edge in right-facing 3/4 view; right ear bare)
        d.ellipse((hx + 20, hy + 4, hx + 29, hy + 13), outline=GOLD_FX, width=3)
    elif brother == "phouma":
        # Camo bucket hat
        draw_cel_rect(d, (hx - 26, hy - 36, hx + 26, hy - 15), (85, 92, 59, 255), radius=8)
        draw_cel_rect(d, (hx - 34, hy - 19, hx + 34, hy - 10), (85, 92, 59, 255), radius=4)
        # Thick black glasses — ALWAYS visibly on across idle, hurt, knockdown, getup!
        d.rectangle((hx - 2, hy - 9, hx + 11, hy + 3), fill=(225, 240, 255, 110), outline=(22, 26, 36, 255), width=3)
        d.rectangle((hx + 13, hy - 9, hx + 26, hy + 3), fill=(225, 240, 255, 110), outline=(22, 26, 36, 255), width=3)
        d.line((hx + 11, hy - 3, hx + 13, hy - 3), fill=(22, 26, 36, 255), width=3)
        if tapping_glasses:
            d.line((hx + 16, hy - 6, hx + 23, hy - 1), fill=WHITE, width=2)


def draw_minion_frame(minion: str, clip: str, frame: int, total: int) -> Image.Image:
    d = SupersampledCanvas(320, 320, scale=2)
    t = frame / max(1, total - 1) if total > 1 else 0.0
    cx = 160.0
    foot_y = 294.0

    if clip == "defeat_poof":
        # Swirling bamboo leaves dissolve
        for i in range(7):
            ang = t * math.tau + i * (math.tau / 7.0)
            r = 22.0 + t * 76.0
            lx = cx + math.cos(ang) * r
            ly = 185.0 + math.sin(ang) * r * 0.7 - t * 30.0
            d.ellipse((lx - 14, ly - 7, lx + 14, ly + 7), fill=(90, 152, 74, int(255 * (1.0 - t * 0.75))), outline=INK, width=2)
        return d.finish()

    if clip == "knockdown_air":
        col = (48, 56, 98, 255) if minion == "bamboo_stalker" else ((84, 62, 92, 255) if minion == "boar_bruiser" else (86, 134, 68, 255))
        draw_cel_rect(d, (108, 138, 206, 204), col, radius=16)
        draw_cel_ellipse(d, 112, 132, 24, 22, col)
        return d.finish()

    bob = math.sin(t * math.tau) * 5.0 if clip in ("idle", "walk", "hop_move") else 0.0
    if clip == "hop_move":
        bob = -abs(math.sin(t * math.pi)) * 34.0
    stride = math.sin(t * math.tau) * 20.0 if clip in ("walk", "hop_move") else 0.0

    if minion == "bamboo_stalker":
        # Wiry spirit-bandit w/ conical woven bamboo hat, dark indigo tunic, split-bamboo staff, amber eyes
        indigo = (46, 54, 96, 255)
        hat_gold = (196, 162, 86, 255)
        draw_cel_rect(d, (cx - 22 - stride * 0.4, foot_y - 76, cx - 4 - stride * 0.4, foot_y), (184, 168, 138, 255), radius=6)
        draw_cel_rect(d, (cx + 4 + stride * 0.4, foot_y - 76, cx + 22 + stride * 0.4, foot_y), (184, 168, 138, 255), radius=6)
        draw_cel_rect(d, (cx - 28, foot_y - 166 + bob, cx + 28, foot_y - 70 + bob), indigo, radius=12)
        # Shadowed head + glowing amber eyes
        head_y = foot_y - 190 + bob
        draw_cel_ellipse(d, cx, head_y, 22, 20, (36, 32, 42, 255))
        d.ellipse((cx + 2, head_y - 4, cx + 10, head_y + 3), fill=(255, 196, 42, 255))
        d.ellipse((cx + 12, head_y - 4, cx + 20, head_y + 3), fill=(255, 196, 42, 255))
        # Conical bamboo hat
        d.polygon([(cx - 56, head_y - 8), (cx, head_y - 44), (cx + 56, head_y - 8)], fill=hat_gold, outline=INK)
        d.line((cx - 56, head_y - 8, cx + 56, head_y - 8), fill=INK, width=4)
        # Split-bamboo staff
        poke = 64.0 if (clip == "attack_staff_poke" and frame in (2, 3)) else (-16.0 if clip == "attack_staff_poke" and frame < 2 else 12.0)
        d.line((cx - 32 + poke, foot_y - 122 + bob, cx + 82 + poke, foot_y - 128 + bob), fill=INK, width=14)
        d.line((cx - 32 + poke, foot_y - 122 + bob, cx + 82 + poke, foot_y - 128 + bob), fill=(116, 158, 76, 255), width=8)
        if clip == "attack_staff_poke" and frame in (2, 3):
            draw_smear_arc(d, cx + 74, foot_y - 128, 38, 24, GOLD_FX, -50, 50, width=12)

    elif minion == "boar_bruiser":
        # Stocky purple-charcoal brute, carved wooden wild-boar mask, moss shoulders, heavy rope belt
        brute = (82, 66, 94, 255)
        moss = (86, 126, 62, 255)
        lean = 26.0 if (clip == "attack_shoulder_charge" and frame in (3, 4)) else (-12.0 if clip == "attack_shoulder_charge" and frame < 3 else 0.0)
        bx = cx + lean * 0.5
        draw_cel_rect(d, (bx - 38 - stride * 0.4, foot_y - 78, bx - 8 - stride * 0.4, foot_y), darken(brute, 0.72), radius=10)
        draw_cel_rect(d, (bx + 8 + stride * 0.4, foot_y - 78, bx + 38 + stride * 0.4, foot_y), darken(brute, 0.72), radius=10)
        draw_cel_rect(d, (bx - 52, foot_y - 190 + bob, bx + 52, foot_y - 70 + bob), brute, radius=18)
        # Rope belt
        draw_cel_rect(d, (bx - 52, foot_y - 98 + bob, bx + 52, foot_y - 78 + bob), (176, 138, 84, 255), radius=6)
        # Moss shoulders
        draw_cel_ellipse(d, bx - 44, foot_y - 176 + bob, 24, 18, moss)
        draw_cel_ellipse(d, bx + 44, foot_y - 176 + bob, 24, 18, moss)
        # Carved wooden wild-boar mask + tusks
        hy = foot_y - 210 + bob
        draw_cel_rect(d, (bx - 30, hy - 26, bx + 34, hy + 22), (132, 86, 52, 255), radius=12)
        d.ellipse((bx + 2, hy - 12, bx + 12, hy - 2), fill=RED_FX)
        d.ellipse((bx + 16, hy - 12, bx + 26, hy - 2), fill=RED_FX)
        d.polygon([(bx + 12, hy + 16), (bx + 26, hy + 14), (bx + 24, hy - 4)], fill=WHITE, outline=INK)
        if clip in ("attack_shoulder_charge", "attack_haymaker") and frame in (3, 4):
            draw_smear_arc(d, bx + 58, foot_y - 140, 48, 42, RED_FX, -70, 70, width=18)

    else:
        # Highland Sling Imp: small mossy-green forest sprite, leafy ears, ragged brown loincloth, overhead sling
        imp_green = (96, 148, 72, 255)
        by = foot_y + bob
        draw_cel_rect(d, (cx - 18 - stride * 0.3, by - 44, cx - 4 - stride * 0.3, by), darken(imp_green, 0.8), radius=6)
        draw_cel_rect(d, (cx + 4 + stride * 0.3, by - 44, cx + 18 + stride * 0.3, by), darken(imp_green, 0.8), radius=6)
        draw_cel_rect(d, (cx - 24, by - 104, cx + 24, by - 38), imp_green, radius=14)
        draw_cel_rect(d, (cx - 24, by - 56, cx + 24, by - 36), (126, 82, 48, 255), radius=6)
        hy = by - 124
        draw_cel_ellipse(d, cx, hy, 24, 22, imp_green)
        # Leafy ears
        d.polygon([(cx - 20, hy - 6), (cx - 48, hy - 24), (cx - 26, hy + 6)], fill=(70, 126, 54, 255), outline=INK)
        d.polygon([(cx + 16, hy - 8), (cx + 42, hy - 26), (cx + 22, hy + 4)], fill=(70, 126, 54, 255), outline=INK)
        d.ellipse((cx + 2, hy - 6, cx + 11, hy + 3), fill=(255, 224, 62, 255), outline=INK)
        d.ellipse((cx + 13, hy - 6, cx + 22, hy + 3), fill=(255, 224, 62, 255), outline=INK)
        # Overhead spinning sling telegraph!
        if clip == "attack_sling_shot":
            ang = frame * 1.4
            sx = cx + math.cos(ang) * 44.0
            sy = hy - 34.0 + math.sin(ang) * 16.0
            d.line((cx + 12, hy - 14, sx, sy), fill=INK, width=5)
            draw_cel_ellipse(d, sx, sy, 10, 10, GOLD_FX if frame <= 3 else AMBER_FX, outline_w=2)

    return d.finish()


def draw_forest_troll_frame(clip: str, frame: int, total: int) -> Image.Image:
    """Render 560x560 Forest Troll Boss frame (~460px tall towering highland troll) via 2x supersampling."""
    d = SupersampledCanvas(560, 560, scale=2)
    t = frame / max(1, total - 1) if total > 1 else 0.0

    skin = (106, 122, 92, 255)      # mottled olive-slate stone/bark skin
    moss = (82, 134, 58, 255)       # tangled wild moss mane
    vine = (118, 90, 54, 255)       # bamboo-and-vine loincloth / club
    eye_col = (255, 198, 42, 255) if clip != "enrage_half_hp" else (255, 110, 24, 255)

    cx = 280.0
    foot_y = 524.0

    if clip == "defeat_collapse":
        # Drops club, wobbles back, falls flat onto back w/ comedic tongue-out & X-eyes swirl!
        if frame < 4:
            lean = -18.0 * frame
            draw_cel_rect(d, (cx - 88 + lean, 180, cx + 88 + lean, 410), skin, radius=36, outline_w=4)
            draw_cel_ellipse(d, cx + lean, 145, 58, 52, skin, outline_w=4)
        else:
            # Flat on back comedic KO
            draw_cel_rect(d, (96, 386, 396, 514), skin, radius=42, outline_w=4)
            draw_cel_rect(d, (290, 392, 392, 510), vine, radius=18, outline_w=4)
            draw_cel_ellipse(d, 104, 424, 56, 50, skin, outline_w=4)
            # Wild moss pillow
            draw_cel_ellipse(d, 74, 434, 34, 42, moss, outline_w=4)
            # Comedic X-eyes & tongue sticking out!
            d.line((88, 404, 104, 420), fill=INK, width=5)
            d.line((104, 404, 88, 420), fill=INK, width=5)
            d.line((114, 404, 130, 420), fill=INK, width=5)
            d.line((130, 404, 114, 420), fill=INK, width=5)
            draw_cel_ellipse(d, 138, 444, 16, 11, (234, 98, 126, 255), outline_w=3)
            # Dropped gnarled club beside him
            draw_cel_rect(d, (382, 470, 526, 516), vine, radius=14, outline_w=4)
        return d.finish()

    bob = math.sin(t * math.tau) * 8.0 if clip in ("idle", "walk_stomp", "state_dizzy") else 0.0
    if clip == "intro_drop":
        bob = -max(0.0, (3 - frame) * 44.0) if frame < 4 else (14.0 if frame == 4 else 0.0)
    stride = math.sin(t * math.tau) * 32.0 if clip in ("walk_stomp", "attack_bull_charge") else 0.0
    lean = 36.0 if (clip == "attack_bull_charge" and 4 <= frame <= 7) else (-24.0 if clip == "hurt_stagger" else 0.0)
    tx = cx + lean * 0.45

    # Massive stomping legs
    draw_cel_rect(d, (tx - 78 - stride * 0.4, foot_y - 146, tx - 14 - stride * 0.4, foot_y), darken(skin, 0.8), radius=20, outline_w=4)
    draw_cel_rect(d, (tx + 14 + stride * 0.4, foot_y - 146, tx + 78 + stride * 0.4, foot_y), darken(skin, 0.8), radius=20, outline_w=4)

    # Towering hulking torso (~225px tall)
    torso_top = foot_y - 356 + bob
    draw_cel_rect(d, (tx - 104, torso_top, tx + 104, foot_y - 132 + bob), skin, radius=42, outline_w=4)
    # Knotted bamboo-and-vine loincloth
    draw_cel_rect(d, (tx - 96, foot_y - 186 + bob, tx + 96, foot_y - 122 + bob), vine, radius=16, outline_w=4)
    # Wild tangled moss mane across massive shoulders
    for mx, my, mr in ((-86, torso_top + 22, 44), (-30, torso_top + 4, 48), (34, torso_top + 4, 48), (86, torso_top + 22, 44)):
        draw_cel_ellipse(d, tx + mx, my, mr, mr * 0.72, moss, outline_w=4)

    # Head + Twin Protruding Tusks
    hy = torso_top - 42
    hx = tx + lean * 0.25
    draw_cel_ellipse(d, hx, hy, 58, 52, skin, outline_w=4)
    draw_cel_ellipse(d, hx - 12, hy - 38, 46, 22, moss, outline_w=4)
    # Eyes
    d.ellipse((hx + 4, hy - 14, hx + 24, hy + 4), fill=eye_col, outline=INK, width=3)
    d.ellipse((hx + 28, hy - 14, hx + 48, hy + 4), fill=eye_col, outline=INK, width=3)
    # Twin protruding ivory tusks
    d.polygon([(hx + 8, hy + 34), (hx + 24, hy + 32), (hx + 18, hy + 2)], fill=WHITE, outline=INK)
    d.polygon([(hx + 34, hy + 34), (hx + 50, hy + 32), (hx + 46, hy + 2)], fill=WHITE, outline=INK)

    # Massive uprooted gnarled bamboo-root club
    if clip == "attack_club_slam" and frame < 4:
        # Raised high overhead anticipation
        d.line((tx + 66, torso_top + 38, tx + 42, 46), fill=INK, width=38)
        d.line((tx + 66, torso_top + 38, tx + 42, 46), fill=vine, width=28)
        draw_cel_ellipse(d, tx + 40, 48, 34, 28, moss, outline_w=4)
    elif clip == "attack_club_slam" and frame >= 4:
        # Violent downward smash into dirt
        d.line((tx + 70, torso_top + 64, tx + 210, foot_y - 18), fill=INK, width=42)
        d.line((tx + 70, torso_top + 64, tx + 210, foot_y - 18), fill=vine, width=32)
        if frame in (4, 5):
            draw_smear_arc(d, tx + 170, torso_top + 140, 118, 168, AMBER_FX, -70, 55, width=28)
    elif clip == "attack_club_sweep" and frame in (3, 4):
        d.line((tx + 54, torso_top + 96, tx + 240, torso_top + 92), fill=INK, width=40)
        d.line((tx + 54, torso_top + 96, tx + 240, torso_top + 92), fill=vine, width=30)
        draw_smear_arc(d, tx + 165, torso_top + 96, 130, 58, GOLD_FX, -60, 60, width=28)
    else:
        # Resting gnarled club held low
        d.line((tx + 74, torso_top + 88, tx + 158, foot_y - 46), fill=INK, width=36)
        d.line((tx + 74, torso_top + 88, tx + 158, foot_y - 46), fill=vine, width=26)

    # Extra comic VFX baked into specialized boss clips
    if clip == "state_dizzy":
        for si in range(3):
            ang = t * math.tau + si * (math.tau / 3.0)
            sx = hx + math.cos(ang) * 62.0
            sy = hy - 74.0 + math.sin(ang) * 18.0
            draw_cel_ellipse(d, sx, sy, 14, 14, GOLD_FX, outline_w=3)
    elif clip == "attack_bull_charge" and frame < 4:
        # Nostril steam puffs
        draw_cel_ellipse(d, hx + 68 + frame * 8, hy + 10 - frame * 6, 18, 14, WHITE, outline_w=3)
    elif clip == "enrage_half_hp":
        draw_smear_arc(d, tx, torso_top + 60, 154, 154, AMBER_FX, 0, 355, width=16)

    return d.finish()


def build_shared_sprites() -> None:
    SHARED_DIR.mkdir(parents=True, exist_ok=True)
    # 1. Ground shadow (160x64 smoothly feathered dark laterite-charcoal ellipse)
    sd = SupersampledCanvas(160, 64, scale=2)
    sd.ellipse((8, 8, 152, 56), fill=(44, 24, 18, 52))
    sd.ellipse((18, 13, 142, 51), fill=(36, 20, 15, 76))
    sd.ellipse((30, 18, 130, 46), fill=(26, 15, 12, 118))
    sd.finish().save(SHARED_DIR / "ground_shadow.png")

    # 2. Player ground ring (180x72 crisp white ring tinted per brother)
    rd = SupersampledCanvas(180, 72, scale=2)
    rd.ellipse((10, 8, 170, 64), outline=INK, width=9)
    rd.ellipse((10, 8, 170, 64), outline=(255, 255, 255, 225), width=5)
    rd.finish().save(SHARED_DIR / "player_ring.png")

    # 3. Metal pipe weapon sprite (128x48)
    pd = SupersampledCanvas(128, 48, scale=2)
    pd.line((14, 34, 114, 14), fill=INK, width=16)
    pd.line((14, 34, 114, 14), fill=(182, 196, 212, 255), width=10)
    pd.line((18, 31, 110, 12), fill=WHITE, width=3)
    pd.finish().save(SHARED_DIR / "metal_pipe.png")

    # 4. Crispy Egg Roll pickup (96x64)
    ed = SupersampledCanvas(96, 64, scale=2)
    ed.ellipse((12, 26, 84, 56), fill=(68, 138, 66, 255), outline=INK, width=3)
    draw_cel_rect(ed, (18, 18, 78, 44), (224, 146, 48, 255), radius=10)
    ed.line((28, 24, 68, 24), fill=RIM, width=3)
    ed.finish().save(SHARED_DIR / "egg_roll.png")

    # 5. Forest stone / glowing nut projectile for Highland Sling Imp (48x48)
    std = SupersampledCanvas(48, 48, scale=2)
    std.ellipse((4, 4, 44, 44), fill=(255, 200, 64, 95))
    draw_cel_ellipse(std, 24, 24, 13, 12, (164, 126, 78, 255), outline_w=3)
    std.ellipse((18, 16, 25, 22), fill=RIM)
    std.finish().save(SHARED_DIR / "proj_forest_stone.png")


def generate_all(check_only: bool = False) -> int:
    manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
    actors: dict = manifest["actors"]

    if check_only:
        missing: list[str] = []
        for actor_id, spec in actors.items():
            rel = spec["sheet_path"].replace("res://", "")
            path = GAME_DIR / rel
            if not path.exists():
                missing.append(str(path))
                continue
            cw, ch = spec["cell_size"]
            cols = int(spec["columns"])
            rows = max(int(c["row"]) for c in spec["clips"].values()) + 1
            with Image.open(path) as im:
                if im.size != (cw * cols, ch * rows):
                    missing.append(f"{path} wrong size {im.size} != {(cw * cols, ch * rows)}")
        for name in ("ground_shadow.png", "player_ring.png", "metal_pipe.png", "egg_roll.png", "proj_forest_stone.png"):
            if not (SHARED_DIR / name).exists():
                missing.append(str(SHARED_DIR / name))
        if missing:
            print("MISSING/INVALID SPRITES:", missing, file=sys.stderr)
            return 1
        print(f"OK: Verified {len(actors)} sprite sheets + 5 shared sprites against animation_manifest.json.")
        return 0

    build_shared_sprites()
    for actor_id, spec in actors.items():
        cw, ch = int(spec["cell_size"][0]), int(spec["cell_size"][1])
        cols = int(spec["columns"])
        rows = max(int(c["row"]) for c in spec["clips"].values()) + 1
        sheet = Image.new("RGBA", (cw * cols, ch * rows), (0, 0, 0, 0))
        category = spec["category"]

        for clip_name, clip_spec in spec["clips"].items():
            row = int(clip_spec["row"])
            start_col = int(clip_spec.get("start_col", 0))
            count = int(clip_spec["frames"])
            for fi in range(count):
                if category == "brother":
                    frame_img = draw_brother_frame(actor_id, clip_name, fi, count)
                elif category == "minion":
                    frame_img = draw_minion_frame(actor_id, clip_name, fi, count)
                else:
                    frame_img = draw_forest_troll_frame(clip_name, fi, count)
                sheet.paste(frame_img, ((start_col + fi) * cw, row * ch))

        out_path = GAME_DIR / spec["sheet_path"].replace("res://", "")
        out_path.parent.mkdir(parents=True, exist_ok=True)
        sheet.save(out_path)
        print(f"Generated {out_path} ({sheet.size[0]}x{sheet.size[1]}, {cols}x{rows} grid)")

    return 0


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    return generate_all(check_only=args.check)


if __name__ == "__main__":
    raise SystemExit(main())
