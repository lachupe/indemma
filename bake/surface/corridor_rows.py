import numpy as np

from bake.shared.ctx import point_cell


def corridor_rows(C):
    """corridors.bin's rows [a, b, width, grade, end a's floor, end b's floor, bend, steep, [x, y, z, ...]] as the surface solve made them (the
    line's z is the solve's profile): bake/paint/paint_stage.py sets the floors and the line's z from the final land."""
    corridors = []
    for r in C.corridors:
        step = max(1, len(r["seg"]) // 8)
        seg = r["seg"][::step].astype(np.float64)
        prof = r["prof"][::step]
        flat = []
        for (x, y), v in zip(seg, prof):
            cx, cy = point_cell(x, y)
            flat.extend([round(cx, 3), round(cy, 3), round(float(v), 3)])
        corridors.append([r["a"], r["b"], r["width"], r["g_walk"], round(r["ha"], 3), round(r["hb"], 3), r["bend"], r["steep"], flat])
    return corridors
