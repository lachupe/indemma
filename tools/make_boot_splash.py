#!/usr/bin/env python3
"""Draws the boot splash (project.godot, application/boot_splash/image): "Indemma" (ADR 0192, FEAT.441) and "Starting…" on the clear
colour, in the HUD's colours (src/runtime/hud/hud_style.gd), shown centred at its own size from the first moment the window is
up until the first frame. The user, 2026-09-30: "The very first window is just saying 'godot' for quite a while."

    python3 tools/make_boot_splash.py        (writes assets/boot/splash.png; needs Pillow and the DejaVu fonts)

assets/boot/ carries a .gdignore: the engine reads the file raw at boot, so it needs no import and no .import file.
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "boot" / "splash.png"
SIZE = (640, 360)
# project.godot's default_clear_color (0.035, 0.045, 0.065), which the boot splash's bg_color repeats.
GROUND = (9, 11, 17)
TITLE = (230, 209, 148)   # HudStyle.TITLE
DIM = (158, 173, 184)     # HudStyle.DIM
EDGE = (64, 82, 97)       # HudStyle.EDGE
FONTS = Path("/usr/share/fonts/TTF")


def font(name: str, size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(str(FONTS / name), size)


def main() -> None:
    # RGBA: the renderer takes no RGB8 texture and would convert it at boot, with a warning.
    image = Image.new("RGBA", SIZE, GROUND + (255,))
    draw = ImageDraw.Draw(image)
    middle = SIZE[0] / 2
    draw.text((middle, 150), "Indemma", fill=TITLE, font=font("DejaVuSerif-Bold.ttf", 76), anchor="ms")
    draw.line([(middle - 150, 178), (middle + 150, 178)], fill=EDGE, width=1)
    draw.text((middle, 215), "Starting…", fill=DIM, font=font("DejaVuSans.ttf", 24), anchor="ms")
    draw.text((middle, 250), "a 3D window on MUME", fill=EDGE, font=font("DejaVuSans.ttf", 15), anchor="ms")
    OUT.parent.mkdir(parents=True, exist_ok=True)
    image.save(OUT, optimize=True)
    print(OUT)


if __name__ == "__main__":
    main()
