"""The two archways of FIX.534 in the stone of Rivendell and of the Grey Havens.

`gate-small`: the low small arch of a lane through a wall, 1.8 m clear and 2.4 m high. `gate-carved`: the carved arch of
a stair, 1.7 m clear and 3.3 m high with a broad ring of carving. Both stand as the kit's `gate` does: 4.4 x 4.15 x 1.4 on the
wall's middle line, so no side moves when a kit takes them. The near level is the doorway of `rivendell_doors.py` on another
arch. Distance levels are Godot's own: the import makes them (`meshes/generate_lods`, as for every kit part).

    $BLENDER_BIN -b --factory-startup -P tools/blender/rivendell_arches.py -- --finish havens --out DIR [--part NAME]
"""

import contextlib
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import closed_solids as C  # noqa: E402
import elven_gates as E  # noqa: E402
import rivendell_doors as D  # noqa: E402
import rivendell_parts as R  # noqa: E402

SMALL = {"CLEAR": 0.9, "SPRING": 1.5, "CROWN": 2.4}
CARVED = {"CLEAR": 0.85, "SPRING": 1.9, "CROWN": 3.3}
BROAD = 1.25


@contextlib.contextmanager
def shaped(clear, spring, crown, broad=1.0):
    names = ("CLEAR", "SPRING", "CROWN", "ARCH", "RING", "WIDE")
    kept = {name: getattr(D, name) for name in names}
    D.CLEAR, D.SPRING, D.CROWN = clear, spring, crown
    D.ARCH = E.Pointed(clear, spring, crown)
    D.RING = tuple((out * broad, z) for out, z in kept["RING"])
    D.WIDE = kept["WIDE"] * broad
    try:
        yield
    finally:
        for name, value in kept.items():
            setattr(D, name, value)


def built(shape):
    def make(part):
        with shaped(shape["CLEAR"], shape["SPRING"], shape["CROWN"], shape.get("broad", 1.0)):
            C.laid(part, D.doorway())
    return make


def sheet(gate, finish):
    return D.stone_sheet(gate, finish, ("vine", "bow", "frieze"))


SHAPES = {"gate-small": SMALL, "gate-carved": dict(CARVED, broad=BROAD)}
PARTS = {name: (built(shape), sheet) for name, shape in SHAPES.items()}
FINISHED = {"rivendell": ("gate-carved", "gate-small"), "havens": ("gate-small", "gate-carved")}


if __name__ == "__main__":
    R.run(PARTS, FINISHED, "Models the low small arch and the carved arch of Rivendell and of the Grey Havens (docs/current/house-parts.md)")
