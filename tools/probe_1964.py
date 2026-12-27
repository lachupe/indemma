import pathlib
import sys

from PIL import Image, ImageChops


def differing(a, b, box=None):
    d = ImageChops.difference(a, b)
    if box:
        d = d.crop(box)
    r, g, bl = d.split()
    m = ImageChops.lighter(ImageChops.lighter(r, g), bl).point(lambda v: 255 if v > 12 else 0)
    return m.histogram()[255], m.getbbox()


for run in sorted(p for p in pathlib.Path(sys.argv[1]).iterdir() if p.is_dir()):
    for prefix, lines, names in (("", 1080, ("first", "again", "whole", "forced")),
                                 ("low_", 720, ("low", "low_again", "low_whole", "low_forced"))):
        files = [run / (n + ".png") for n in names]
        if not all(f.is_file() for f in files):
            print(run.name, lines, "missing", [f.name for f in files if not f.is_file()])
            continue
        first, again, whole, forced = [Image.open(f).convert("RGB") for f in files]
        leaf = differing(whole, forced)[1]
        print(run.name, lines, "size", first.size, "leaf_box", leaf,
              "forced_vs_whole", differing(whole, forced)[0],
              "noise", differing(first, again, leaf)[0],
              "drawn_vs_whole", differing(again, whole, leaf)[0],
              "whole_frame", differing(again, whole))
