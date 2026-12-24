import json, os, sys
import numpy as np
from PIL import Image
from places import NAMES
d, scales, variants, names = sys.argv[1], sys.argv[2].split(","), sys.argv[3].split(","), sys.argv[4].split(",")
LUMA = np.array([0.2126, 0.7152, 0.0722])
load = lambda n: np.asarray(Image.open(os.path.join(d, n + ".png")).convert("RGB")).astype(np.float32)
have = lambda n: os.path.exists(os.path.join(d, n + ".png"))


def box(a, n):
    h, w = a.shape[0] // n * n, a.shape[1] // n * n
    return a[:h, :w].reshape(h // n, n, w // n, n, -1).mean((1, 3))


def soft(a, r):
    if r < 1:
        return a
    out = a.astype(np.float64)
    for axis in (0, 1):
        for _ in range(2):
            c = np.cumsum(np.concatenate([np.repeat(np.take(out, [0], axis), r + 1, axis), out, np.repeat(np.take(out, [-1], axis), r, axis)], axis), axis)
            n = out.shape[axis]
            out = (np.take(c, np.arange(2 * r + 1, 2 * r + 1 + n), axis) - np.take(c, np.arange(n), axis)) / (2 * r + 1)
    return out


def ways(paint, n, s):
    xz = (np.arange(n) + 0.5) * s - n * s / 2
    t = (xz / 16 + 48.5) * 8 - 0.5 - 256
    i = np.clip(np.floor(t).astype(int), 0, 254)
    f = t - i
    def read(pic):
        p = pic / 255.0
        a = p[i][:, i] * (1 - f)[None, :, None] + p[i][:, i + 1] * f[None, :, None]
        b = p[i + 1][:, i] * (1 - f)[None, :, None] + p[i + 1][:, i + 1] * f[None, :, None]
        return a * (1 - f)[:, None, None] + b * f[:, None, None]
    p, w = read(paint[0].astype(np.float32)), read(paint[1].astype(np.float32))
    offset = np.hypot(w[..., 0] * 255 - 128, w[..., 1] * 255 - 128) / 16
    half = np.maximum(w[..., 2] * 255 / 32, 0.05)
    dist = np.minimum(offset, p[..., 1] * 4 * np.maximum(half, 0.5))
    return dist, half, (p[..., 2] >= 0.45) & (w[..., 3] > 0.5)


def present(with_way, without, core, zone, s):
    diff = with_way - without
    r = max(1, int(round(3.0 / s)))
    w = soft(core.astype(np.float64), r)
    toward = np.stack([soft(np.where(core, diff[..., c], 0), r) / np.maximum(w, 1e-3) for c in range(3)], -1)
    size = (toward ** 2).sum(-1)
    share = (diff * toward).sum(-1) / np.maximum(size, 1e-6)
    return np.where(zone, soft(share, int(round(0.15 / s))), 0.0), np.sqrt(size)


def lines(delta, s, unit):
    k = unit / s
    lum = delta @ LUMA
    n = lum.shape[0]
    out = []
    for a in (lum, lum.T):
        step = np.abs(np.diff(a, axis=1)).mean(0)
        at = (np.arange(n - 1) + 1) * s - n * s / 2
        phase = (at - (8 if unit >= 16 else 0)) / unit
        on = np.abs(phase - np.round(phase)) * unit < s * 0.51
        if on.sum() < 2 or (~on).sum() < 8:
            return None
        local = soft(step[None], max(1, int(round(2 / s))))[0]
        out.append(float((step[on] / local[on]).mean()))
    return round(max(out), 3)


def pattern(old, new, s):
    lo, hi = max(1, int(round(0.25 / s))), int(round(2.0 / s))
    a, b = old @ LUMA, new @ LUMA
    a, b = (soft(x, lo if s < 0.2 else 0) - soft(x, hi) for x in (a, b))
    return dict(kept=round(float((a * b).sum() / (a * a).sum()), 3), match=round(float(np.corrcoef(a.ravel(), b.ravel())[0, 1]), 3), strength=round(float(b.std() / a.std()), 3))


table = {}
for name in names:
    paint = np.load(os.path.join(d, name + "_facts.npz"))["paint"]
    for scale in scales:
        s = float(scale)
        old = load("%s_%s_old" % (name, scale))
        bare = load("%s_%s_old_noway" % (name, scale))
        n = old.shape[0]
        k = int(round(16 / s))
        dist, half, marked = ways(paint, n, s)
        body = marked & (half >= 0.3)
        core, zone = body & (dist < 0.75 * half), body & (dist < 3 * half)
        thin = marked & (half < 0.55) & (half >= 0.3)
        there, seen = present(old, bare, core, zone, s)
        row = {}
        if n % k == 0 and name + "_0.03125_old.png" in os.listdir(d) and s > 0.04:
            fine = box(load(name + "_0.03125_old"), 512)
            m = fine.shape[0]
            coarse = box(old, k)
            c0 = (coarse.shape[0] - m) // 2
            gap = np.abs(coarse[c0:c0 + m, c0:c0 + m] - fine).max(-1)
            row["today against itself at 0.03125"] = dict(within2=round(float((gap <= 2).mean()), 3), most=round(float(gap.max()), 2))
        for v in variants:
            if not have("%s_%s_%s" % (name, scale, v)):
                continue
            new, none = load("%s_%s_%s" % (name, scale, v)), load("%s_%s_%s_noway" % (name, scale, v))
            a, b = box(old, k), box(new, k)
            worst = np.abs(a - b).max(-1)
            one = dict(cells=int(worst.size), within2=round(float((worst <= 2).mean()), 3), most=round(float(worst.max()), 2), bias=(b - a).mean((0, 1)).round(2).tolist())
            if core.sum() > 200:
                now, seen_now = present(new, none, core, zone, s)
                clear = zone & (seen > 4)
                x, y = (there > 0.5) & clear, (now > 0.5) & clear
                one["width"] = round(float(y.sum() / max(x.sum(), 1)), 3)
                by = []
                for j in range(n // k):
                    for i in range(n // k):
                        cut = np.s_[j * k:(j + 1) * k, i * k:(i + 1) * k]
                        if x[cut].sum() * s * s > 8:
                            by.append(y[cut].sum() / x[cut].sum())
                one["width by cell"] = [round(float(q), 3) for q in (min(by), np.median(by), max(by))] if by else None
                one["cells 95-105"] = round(float(np.mean([(0.95 <= q <= 1.05) for q in by])), 3) if by else None
                middle = body & (dist < np.maximum(0.5 * half, 0.75 * s))
                near = lambda q: soft(np.where(middle, q, 0), max(1, int(round(0.25 / s)))) / np.maximum(soft(middle.astype(float), max(1, int(round(0.25 / s)))), 1e-3)
                p_old, p_new = near(there), near(now)
                test = middle & (seen > 4)
                one["middle bare today and gone in the new"] = round(float((test & (p_old > 0.35) & (p_new < 0.2)).sum() / max(test.sum(), 1)), 4)
                one["middle bare in the new and gone today"] = round(float((test & (p_new > 0.35) & (p_old < 0.2)).sum() / max(test.sum(), 1)), 4)
                one["way strength"] = round(float(np.median(seen_now[test]) / max(np.median(seen[test]), 1e-3)), 3) if test.any() else None
                t = thin & (dist < 0.75 * half + 0.5 * s)
                if t.sum() > 50:
                    one["thin ways"] = dict(pixels=int(t.sum()), strength_old=round(float(seen[t].mean()), 1), strength_new=round(float(seen_now[t].mean()), 1),
                                            kept=round(float((now[t] > 0.35).mean() / max((there[t] > 0.35).mean(), 1e-3)), 3))
            one["lines"] = {u: lines(new - old, s, u) for u in (1, 2, 16)}
            one["lines new"] = {u: lines(new, s, u) for u in (1, 2, 16)}
            one["pattern"] = pattern(bare, none, s)
            row[v] = one
        row["lines today"] = {u: lines(old, s, u) for u in (1, 2, 16)}
        table["%s %s" % (name, scale)] = row
        print(name, scale, json.dumps(row), flush=True)
json.dump(table, open(os.path.join(d, "measured_%s.json" % "_".join(names)), "w"), indent=1)
