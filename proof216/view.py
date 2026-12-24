import sys
from PIL import Image
d, out, crop = sys.argv[1], sys.argv[2], [int(x) for x in sys.argv[3].split(",")]
files = sys.argv[4:]
ims = [Image.open("%s/%s.png" % (d, f)).convert("RGB").crop(crop) for f in files]
W, H = ims[0].size
im = Image.new("RGB", (W * len(ims), H))
for i, x in enumerate(ims):
    im.paste(x, (i * W, 0))
im.save(out)
