import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from places import NAMES
d, out, pick, names = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4].split(",")
T = 900
font = lambda n: ImageFont.truetype(next(p for p in ("/usr/share/fonts/TTF/DejaVuSans.ttf", "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf") if os.path.exists(p)), n)
ROWS = [("0.03125", 28.125, "close: 28 units across, as at the feet"), ("0.09375", 84.375, "middle: 84 units across, as in play"), ("0.25", 192.0, "far: 192 units across, as from the orbit")]
WHAT = {"spec2": "as first drafted (colour every 2 units)", "near2": "colour every 2 units", "near1": "colour every 1 unit",
        "live2": "colour every 2 units, spots and tree shade drawn live", "live1": "colour every 1 unit, spots and tree shade drawn live", "edgea1": "as live, colour read at a shifted place", "edgeb1": "shifted place, edges cut by noise", "edgec1": "edges broken into bays, rock cut from soil", "land1": "the same with package 2's material layers", "land2": "package 2's material layers, colour every 2 units"}


def crop(name, scale, kind, units, t=T):
    a = Image.open(os.path.join(d, "%s_%s_%s.png" % (name, scale, kind))).convert("RGB")
    n = int(round(units / float(scale)))
    c = a.width // 2
    a = a.crop((c - n // 2, c - n // 2, c - n // 2 + n, c - n // 2 + n))
    return a if n == t else a.resize((t, t), Image.LANCZOS)


def text(draw, at, words, size, colour=(235, 235, 235)):
    draw.text(at, words, font=font(size), fill=colour)


for name in names:
    im = Image.new("RGB", (3 * T + 40, 3 * (T + 50) + 130), (24, 24, 26))
    dr = ImageDraw.Draw(im)
    text(dr, (14, 12), "%s  %s" % (name, NAMES[name]), 34)
    for i, head in enumerate(("today", "new: " + WHAT[pick], "difference x8 (grey = the same)")):
        text(dr, (14 + i * (T + 10), 74), head, 26, (250, 214, 120))
    for j, (scale, units, words) in enumerate(ROWS):
        y = 130 + j * (T + 50)
        a, b = crop(name, scale, "old", units), crop(name, scale, pick, units)
        x = Image.fromarray(np.clip(128 + 8 * (np.asarray(b).astype(int) - np.asarray(a)), 0, 255).astype(np.uint8))
        for i, p in enumerate((a, b, x)):
            im.paste(p, (10 + i * (T + 10), y))
        text(dr, (14, y + T + 8), words, 24)
    im.save(os.path.join(out, "sheet_%s_%s.jpg" % (name, pick)), quality=93, subsampling=0)
    print("sheet", name, pick)
t = 760
im = Image.new("RGB", (4 * t + 60, len(names) * (t + 60) + 90), (24, 24, 26))
dr = ImageDraw.Draw(im)
for i, head in enumerate(("today", "new", "today, close", "new, close")):
    text(dr, (14 + i * (t + 10) + (20 if i > 1 else 0), 22), head, 36, (250, 214, 120))
for j, name in enumerate(names):
    y = 90 + j * (t + 60)
    for i, (scale, units, kind) in enumerate((("0.09375", 71.25, "old"), ("0.09375", 71.25, pick), ("0.03125", 23.75, "old"), ("0.03125", 23.75, pick))):
        im.paste(crop(name, scale, kind, units, t), (10 + i * (t + 10) + (20 if i > 1 else 0), y))
    text(dr, (14, y + t + 10), "%s  %s" % (name, NAMES[name]), 28)
im.save(os.path.join(out, "overview_%s.jpg" % pick), quality=92, subsampling=0)
