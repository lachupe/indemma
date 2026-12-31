import os, sys, unittest

os.environ.update(OMP_NUM_THREADS="1", OPENBLAS_NUM_THREADS="1", MUME_BAKE_CALL_CACHE="off")
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import numpy as np

from bake.cave_shell import field as F, formations, isles, mesh as M, openings, rooms as R, step as S
from bake.cave_shell import mouths as open_mouths


def covers(f, x, h, y):
    px, py, got = np.array([x]), np.array([y]), []
    cave = [o for o in f.place.rooms.values() if o.storey == f.storey and o.shell]
    for k, o in f.place.rooms.items():
        if o.shell or o in f.place.voids or o.storey < f.storey:
            continue
        (cx, cy), (hx, hy) = o.centre, o.half
        if abs(x - cx) < hx + M.DECLARED_NEAR and abs(y - cy) < hy + M.DECLARED_NEAR:
            over = any(M.stacked(o, c) for c in cave)
            got.append("built %s storey %d rect %s %s%s" % (k, o.storey, (cx - hx, cy - hy, cx + hx, cy + hy), "over a cave room" if over else "beside",
                                                            "" if o.storey == f.storey or not over else " (not excused)"))
    lines = list(getattr(f, "openings", [])) + [s for _a, s, _b, _c in F.closing_rows(f.place, f.storey)] + open_mouths.lines(f)
    if lines and f.near_lines(px, py, lines)[0] < M.DECLARED_NEAR:
        got.append("way side or jamb line")
    if f.shaft(px, py)[0] < M.DECLARED_NEAR:
        got.append("void column")
    for slab in M.over_rock(f)[0]:
        if slab.open and slab.x0 - M.DECLARED_NEAR < x < slab.x1 + M.DECLARED_NEAR and slab.y0 - M.DECLARED_NEAR < y < slab.y1 + M.DECLARED_NEAR:
            got.append("open slab %s" % ((slab.x0, slab.y0, slab.x1, slab.y1),))
    if openings.ends(isles.of(f), isles.floor_of(f), px, py, np.array([h]))[0]:
        got.append("declared opening of openings.ends")
    return got


class Probe(unittest.TestCase):
    def test_holes(self):
        prep = S.frame_prep(R.frame_inputs("space:moria", "data/world/edges.json.gz"))
        for storey, spots in prep["spots"]:
            if storey != 0:
                continue
            place = S.placed(prep["place"], spots)
            cuts = M.brow_cuts(F.StoreyField(place, storey))
            f0 = S.storey_field(place, storey, cuts)
            f = S.storey_field(place, storey, cuts, formations.aprons(F.StoreyField(place, storey), {r.id: formations.room_pieces(f0, r) for r in f0.members}))
            parts = S.built_parts(f, f.place, storey)
            holes, folds = M.loose_edges(f, parts)
            out = ["CHECK holes %d folds %d" % (len(holes), len(folds))]
            out += ["CHECK hole %s covers %s" % (np.round(m, 2).tolist(), covers(f, m[0], m[1], -m[2])) for m in holes[:30]]
            real = M.declared
            M.declared = lambda f, px, py: np.zeros(np.shape(px), bool)
            every, _ = M.loose_edges(f, parts)
            M.declared = real
            cave = [o for o in f.place.rooms.values() if o.storey == storey and o.shell]
            above = [o for o in f.place.rooms.values() if o.storey > storey and not o.shell and o not in f.place.voids]
            strict = []
            saved = {id(o): o.storey for o in above}
            for m in every:
                c = covers(f, m[0], m[1], -m[2])
                if c and all(s.startswith("built") and " storey %d " % storey not in s for s in c):
                    strict.append("CHECK excused-by-above %s covers %s" % (np.round(m, 2).tolist(), c))
            out.append("CHECK lone edges before any excuse %d, excused only by a built room above %d" % (len(every), len(strict)))
            out += strict[:30]
            sys.stderr.write("\n" + "\n".join(out) + "\n")
