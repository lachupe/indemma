"""The two archways of FIX.534 in the stone of Rivendell and of the Grey Havens, each at three levels of detail.

`gate-small`: the low small arch of a lane through a wall, 1.8 m clear and 2.4 m high. `gate-carved`: the carved arch of
a stair, 1.7 m clear and 3.6 m high with a broad ring of carving. Both stand as the kit's `gate` does: 4.4 x 4.15 x 1.4 on the
wall's middle line, so no side moves when a kit takes them. The near level is the doorway of `rivendell_doors.py` on another
arch, the middle level the same with coarser arcs, the far level one slab with a pointed hole.

    $BLENDER_BIN -b --factory-startup -P tools/blender/rivendell_arches.py -- --finish havens --out DIR [--part NAME]
"""

import contextlib
import math
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import closed_solids as C  # noqa: E402
import elven_gates as E  # noqa: E402
import rivendell_doors as D  # noqa: E402
import rivendell_parts as R  # noqa: E402

SMALL = {"CLEAR": 0.9, "SPRING": 1.75, "CROWN": 2.4}
CARVED = {"CLEAR": 0.85, "SPRING": 1.9, "CROWN": 3.3}
BROAD = 1.25
MIDDLE_STEPS = 2
FAR_STEPS = 2


@contextlib.contextmanager
def shaped(clear, spring, crown, broad=1.0, steps=None):
    names = ("CLEAR", "SPRING", "CROWN", "ARCH", "RING", "WIDE", "STEPS")
    kept = {name: getattr(D, name) for name in names}
    D.CLEAR, D.SPRING, D.CROWN = clear, spring, crown
    D.ARCH = E.Pointed(clear, spring, crown)
    D.RING = tuple((out * broad, z) for out, z in kept["RING"])
    D.WIDE = kept["WIDE"] * broad
    D.STEPS = steps or kept["STEPS"]
    try:
        yield
    finally:
        for name, value in kept.items():
            setattr(D, name, value)


def far_slab(clear, spring, crown, steps):
    arch = E.Pointed(clear, spring, crown)
    points = [arch.at(i / steps) for i in range(steps + 1)]
    path = [(-clear, 0.0)] + [(-x, y) for x, y in points] + [(x, y) for x, y in points[-2::-1]] + [(clear, 0.0)]
    deep, high, wide = D.DEEP, C.HIGH, D.END
    slab = C.Solid(wide=2 * wide)
    outline = [(-wide, 0.0), *path, (wide, 0.0), (wide, high), (-wide, high)]
    for z in (-deep, deep):
        slab.fill(outline, lambda x, y, z=z: (x, y, z))
    for a, b in zip(path, path[1:], strict=False):
        slab.band([(0, (a[0], a[1], -deep)), (1, (a[0], a[1], deep))], [(0, (b[0], b[1], -deep)), (1, (b[0], b[1], deep))], (0.95, 0.95))
    for x in (-wide, wide):
        slab.fill([(-deep, 0.0), (deep, 0.0), (deep, high), (-deep, high)], lambda z, y, x=x: (x, y, z))
    slab.fill([(-wide, -deep), (wide, -deep), (wide, deep), (-wide, deep)], lambda x, z: (x, high, z))
    for low, top in ((-wide, -clear), (clear, wide)):
        slab.fill([(low, -deep), (top, -deep), (top, deep), (low, deep)], lambda x, z: (x, 0.0, z))
    return slab


def built(shape, level):
    def make(part):
        if level == "far":
            C.laid(part, far_slab(shape["CLEAR"], shape["SPRING"], shape["CROWN"], FAR_STEPS))
            return
        with shaped(shape["CLEAR"], shape["SPRING"], shape["CROWN"], shape.get("broad", 1.0), MIDDLE_STEPS if level == "middle" else None):
            C.laid(part, D.doorway())
    return make


def sheeted(level):
    def sheet(gate, finish):
        return D.stone_sheet(gate, finish, () if level == "far" else ("vine", "bow", "frieze"))
    return sheet


SHAPES = {"gate-small": SMALL, "gate-carved": dict(CARVED, broad=BROAD)}
LEVELS = {"": "near", "-mid": "middle", "-far": "far"}
PARTS = {name + tail: (built(shape, level), sheeted(level)) for name, shape in SHAPES.items() for tail, level in LEVELS.items()}
FINISHED = {"rivendell": tuple(name + tail for name in ("gate-carved",) for tail in LEVELS), "havens": tuple(name + tail for name in ("gate-small",) for tail in LEVELS)}
FINISHED["rivendell"] += tuple("gate-small" + tail for tail in LEVELS)
FINISHED["havens"] += tuple("gate-carved" + tail for tail in LEVELS)


if __name__ == "__main__":
    R.run(PARTS, FINISHED, "Models the low small arch and the carved arch of Rivendell and of the Grey Havens, three levels each (docs/current/house-parts.md)")
