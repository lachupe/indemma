import json, sys
import numpy as np
from PIL import Image
d, scale, variants, names = sys.argv[1], sys.argv[2], sys.argv[3].split(","), sys.argv[4].split(",")
LUMA = np.array([0.2126, 0.7152, 0.0722])
s = float(scale)


def peaks(a):
    a = a @ LUMA
    n = a.shape[0]
    f = np.fft.fft2(a - a.mean(), (2 * n, 2 * n))
    y, x = np.meshgrid(np.fft.fftfreq(2 * n, s), np.fft.fftfreq(2 * n, s), indexing="ij")
    f = f * (1 - np.exp(-(x * x + y * y) * 40))
    c = np.fft.ifft2(np.abs(f) ** 2).real
    one = np.fft.fft2(np.ones((n, n)), (2 * n, 2 * n))
    c = c / np.maximum(np.fft.ifft2(np.abs(one) ** 2).real, 1)
    c = c / c[0, 0]
    out = {}
    for p in (3.2, 8.0, 8.0435, 13.0, 16.0, 17.6):
        k = p / s
        i = int(round(k))
        out[p] = round(float(np.mean([c[i, 0], c[0, i]])), 3)
    return out


for name in names:
    old = np.asarray(Image.open("%s/%s_%s_old_noway.png" % (d, name, scale))).astype(float)
    print(name, "today", peaks(old))
    for v in variants:
        new = np.asarray(Image.open("%s/%s_%s_%s_noway.png" % (d, name, scale, v))).astype(float)
        print(name, v, "picture", peaks(new), "difference", peaks(new - old))
