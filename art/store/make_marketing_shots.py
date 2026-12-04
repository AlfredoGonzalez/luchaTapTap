#!/usr/bin/env python3
"""Builds captioned Play Store screenshots into screenshots_marketing/{es,en}/.

Run from anywhere: python3 art/store/make_marketing_shots.py
Colors come from lib/core/palette.dart; font is PressStart2P.
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
FONT = ROOT / "assets/fonts/PressStart2P-Regular.ttf"

INK = (0x1B, 0x12, 0x30)
NIGHT_PURPLE = (0x2E, 0x1F, 0x4A)
SLATE = (0x4A, 0x3B, 0x6B)
LUCHA_RED = (0xC8, 0x28, 0x3A)
MARIGOLD = (0xFF, 0xB6, 0x27)
SUN_YELLOW = (0xFF, 0xE0, 0x66)
WHITE = (0xFF, 0xFF, 0xFF)

W, H = 1170, 2340
SHOT_SCALE = (2, 3)           # 2/3 -> 780x1560 phone panel
PX = 6                        # caption font pixel size multiple (font 8px design)
FONT_SIZE = 8 * 9             # 56 px = 7x the 8px grid, stays crisp
LINE_GAP = 28

# (source file, ES caption lines, EN caption lines, highlighted line index)
SHOTS = [
    ("01_title", ["TOCA Y PELEA"], ["TAP AND FIGHT"], 0),
    ("02_arena", ["TOCA Y PELEA"], ["TAP AND FIGHT"], 0),
    ("03_kick", ["REMATA CON", "LA PATADA"], ["LAND THE", "FINISHING KICK"], 1),
    ("04_boss", ["VENCE A", "LOS JEFES"], ["BEAT THE", "BOSSES"], 1),
    ("05_masks", ["COLECCIONA", "MÁSCARAS"], ["COLLECT", "MASKS"], 1),
    ("06_talents", ["TALENTOS", "PERMANENTES"], ["PERMANENT", "TALENTS"], 1),
    ("07_goals", ["METAS Y PREMIOS", "DIARIOS"], ["DAILY GOALS", "AND REWARDS"], 0),
    ("08_skills", ["HABILIDADES", "ESPECIALES"], ["SPECIAL", "SKILLS"], 1),
]
# Output order: title screen first, then the rest (title screen caption differs).
SHOTS[0] = ("01_title", ["LUCHA TAP, TAP!"], ["LUCHA TAP, TAP!"], 0)


def text_w(draw, s, font):
    return draw.textlength(s, font=font)


def build(lang):
    out_dir = HERE / "screenshots_marketing" / lang
    out_dir.mkdir(parents=True, exist_ok=True)
    for i, (name, es, en, hi) in enumerate(SHOTS):
        lines = es if lang == "es" else en
        # marketing_src/ holds recaptures that replace a weak store screenshot.
        src = HERE / "marketing_src" / lang / f"{name}.png"
        if not src.exists():
            src = HERE / "screenshots" / lang / f"{name}.png"
        shot = Image.open(src).convert("RGB")
        n, d = SHOT_SCALE
        sw, sh = shot.width * n // d, shot.height * n // d
        shot = shot.resize((sw, sh), Image.NEAREST)

        img = Image.new("RGB", (W, H), INK)
        dr = ImageDraw.Draw(img)
        # Stripe band behind the caption (flat, pixel-aligned).
        cap_h = H - sh - 90
        dr.rectangle([0, 0, W, cap_h], fill=NIGHT_PURPLE)
        dr.rectangle([0, cap_h, W, cap_h + 12], fill=LUCHA_RED)

        # Pick the largest font size (multiple of 8) that fits the width.
        size = FONT_SIZE
        while True:
            font = ImageFont.truetype(str(FONT), size)
            if max(text_w(dr, s, font) for s in lines) <= W - 120 or size <= 24:
                break
            size -= 8
        total = len(lines) * size + (len(lines) - 1) * LINE_GAP
        y = (cap_h - total) // 2
        for k, s in enumerate(lines):
            x = (W - int(text_w(dr, s, font))) // 2
            col = SUN_YELLOW if k == hi else WHITE
            dr.text((x + 6, y + 6), s, font=font, fill=INK)   # hard shadow
            dr.text((x, y), s, font=font, fill=col)
            y += size + LINE_GAP

        # Phone frame + screenshot.
        sx, sy = (W - sw) // 2, H - sh - 60
        dr.rectangle([sx - 18, sy - 18, sx + sw + 17, sy + sh + 17], fill=MARIGOLD)
        dr.rectangle([sx - 6, sy - 6, sx + sw + 5, sy + sh + 5], fill=INK)
        img.paste(shot, (sx, sy))
        # Disable AA already: PIL text via truetype is antialiased -> snap to 2 colors.
        img.save(out_dir / f"{i + 1:02d}_{name.split('_', 1)[1]}.png", optimize=True)


if __name__ == "__main__":
    for lg in ("es", "en"):
        build(lg)
    print("done")
