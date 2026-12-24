import os, sys
from PIL import Image, ImageDraw, ImageFont
from places import NAMES
d, out, names = sys.argv[1], sys.argv[2], sys.argv[3].split(",")
KINDS = (("old", "today"), ("live1", "new, soft edges"), ("edged1", "new, edges cut into bays"), ("edged5", "the same, colour every half unit"))
ROWS = (("0.03125", 24.0, "close: 24 units across"), ("0.09375", 66.0, "middle: 66 units across, as in play"), ("0.25", 192.0, "far: 192 units across"))
face = next(p for p in ("/usr/share/fonts/TTF/DejaVuSans.ttf", "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf") if os.path.exists(p))


def cut(name, scale, kind, units, t):
    a = Image.open(os.path.join(d, "%s_%s_%s.png" % (name, scale, kind))).convert("RGB")
    c, h = a.width / 2, units / float(scale) / 2
    return a.crop((int(c - h), int(c - h), int(c + h), int(c + h))).resize((t, t), Image.LANCZOS)


def page(rows, t, path, title):
    im = Image.new("RGB", (4 * (t + 10) + 10, len(rows) * (t + 46) + 110), (24, 24, 26))
    dr = ImageDraw.Draw(im)
    dr.text((14, 12), title, font=ImageFont.truetype(face, 30), fill=(235, 235, 235))
    for i, (_, head) in enumerate(KINDS):
        dr.text((14 + i * (t + 10), 66), head, font=ImageFont.truetype(face, 26), fill=(250, 214, 120))
    for j, (name, scale, units, words) in enumerate(rows):
        y = 110 + j * (t + 46)
        for i, (kind, _) in enumerate(KINDS):
            im.paste(cut(name, scale, kind, units, t), (10 + i * (t + 10), y))
        dr.text((14, y + t + 8), words, font=ImageFont.truetype(face, 22), fill=(235, 235, 235))
    im.save(os.path.join(out, path), quality=92, subsampling=0)


for name in names:
    page([(name, *row) for row in ROWS], 760, "sheet_%s_edge.jpg" % name, "%s  %s" % (name, NAMES[name]))
page([(name, "0.09375", 54.0, "%s  %s, 54 units across" % (name, NAMES[name])) for name in names], 700, "overview_edge.jpg", "Edges of the grounds and cliffs")
