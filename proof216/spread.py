import json, os, sys
import numpy as np
from measure_tools import load, soft, ways, LUMA
d, variants, names = sys.argv[1], sys.argv[2].split(","), sys.argv[3].split(",")
SURFACES = "unknown dirt grassy paved cobbles broken white_stone stony gravel rutted sand mud flagstones setts dwarven_tiles".split()
CONDITIONS = "kept worn overgrown ruined".split()
WINDOWS = {"0.03125": (0.1, 0.5, 2.0), "0.09375": (0.1, 0.5, 2.0, 8.0), "0.25": (0.5, 2.0, 8.0)}
table = {}
for name in names:
    facts = np.load(os.path.join(d, name + "_facts.npz"))
    roads = facts["roads"]
    variants = [v for v in sys.argv[2].split(",") if os.path.exists(os.path.join(d, "%s_0.25_%s.png" % (name, v)))]
    for scale, windows in WINDOWS.items():
        s = float(scale)
        old = load(d, "%s_%s_old" % (name, scale)) @ LUMA
        n = old.shape[0]
        dist, half, marked = ways(facts["paint"], n, s)
        core = marked & (half >= 0.3) & (dist < 0.75 * half)
        at = np.clip(np.floor(((np.arange(n) + 0.5) * s - n * s / 2) / 16 + 16.5).astype(int), 0, 32)
        cell = roads[at][:, at]
        for surface in np.unique(cell[..., 0][core]) if core.any() else []:
            pick = core & (cell[..., 0] == surface)
            if pick.sum() * s * s < 12:
                continue
            row = {"units2": round(float(pick.sum() * s * s), 1)}
            for u in windows:
                r = max(0, int(round(u / s / 4)))
                w = soft(core.astype(float), r) if r else core.astype(float)
                spread = lambda a: float(((soft(np.where(core, a, 0), r) if r else a) / np.maximum(w, 1e-3))[pick].std())
                now = spread(old)
                row["%g" % u] = {"today": round(now, 2)}
                for v in variants:
                    row["%g" % u][v] = round(spread(load(d, "%s_%s_%s" % (name, scale, v)) @ LUMA) / max(now, 1e-3), 3)
            row["mean"] = {"today": round(float(old[pick].mean()), 1), **{v: round(float((load(d, "%s_%s_%s" % (name, scale, v)) @ LUMA)[pick].mean()), 1) for v in variants}}
            table["%s %s %s" % (name, scale, SURFACES[surface])] = row
            print(name, scale, SURFACES[surface], json.dumps(row), flush=True)
json.dump(table, open(os.path.join(d, "spread.json"), "w"), indent=1)
