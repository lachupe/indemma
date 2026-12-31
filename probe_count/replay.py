import json, os, sys, collections
from concurrent.futures import ProcessPoolExecutor, as_completed
from itertools import combinations
from pathlib import Path
here = Path(__file__).resolve().parent; root = here.parent; out_dir = Path(sys.argv[1]); out_dir.mkdir(parents=True, exist_ok=True)
os.environ.update(OMP_NUM_THREADS="1", OPENBLAS_NUM_THREADS="1", MUME_BAKE_CALL_CACHE="off"); sys.dont_write_bytecode = True; sys.path.insert(0, str(root)); os.chdir(root)
import numpy as np
from bake.cave_shell import rooms as R, step as S, mesh as M, secrets, packing, formations
from bake.cave_shell.field import StoreyField
from bake.tools import cave_shell_census as C


def crossed(raw, a, b):
    parts = packing.unpack_tile(raw)
    return any(C.segment_hits(a, b, v, np.asarray(t, np.int64).reshape(-1, 3)).any() for batch, (v, _n, t, _s) in parts.items() if batch not in (0, 5))


def one(frame):
    got = collections.Counter()
    prep = S.frame_prep(R.frame_inputs(frame, "data/world/edges.json.gz"))
    for storey, spots in prep["spots"]:
        place = S.placed(prep["place"], spots)
        place = S.room_data.seen_from(place, storey)
        level = collections.Counter(row[0] for row in place.secrets if place.rooms[row[0]].storey == storey)
        if not any(n > 1 for n in level.values()):
            continue
        cuts = M.brow_cuts(StoreyField(place, storey))
        f0 = S.storey_field(place, storey, cuts)
        aprons = formations.aprons(StoreyField(place, storey), {r.id: formations.room_pieces(f0, r) for r in f0.members})
        main = S.storey_field(place, storey, cuts, aprons)
        sets = secrets.wanted(place, storey, main)
        flat = {(row[0], row[2]): row[1] for row in place.secrets}
        made = {}

        def bake(some):
            if some not in made:
                made[some] = secrets.patches(place, storey, aprons, main, which=[some])
            return made[some][0][2] if made[some] else None

        for some in sets:
            new = len(some) > 1 and not set(some) & set(secrets.hidden_ways(place, storey))
            if not new:
                continue
            got["new joint patches"] += 1
            raw = bake(some)
            if raw is None:
                got["empty"] += 1
                continue
            got["bytes"] += len(raw)
            if len(some) != 2 or some[0][0] != some[1][0]:
                continue
            r = place.rooms[some[0][0]]
            eye = np.array([r.centre[0], r.floor + 1.2, -r.centre[1]])
            got["pairs"] += 1
            for way, other in (some, some[::-1]):
                x, y = R.side_point(r, flat[way])
                at = np.array([x, r.floor + 1.2, -y])
                got["openings"] += 1
                own, theirs = bake((way,)), bake((other,))
                got["shut by its own patch"] += bool(own is not None and crossed(own, eye, at))
                got["before: shut by the other patch"] += bool(theirs is not None and crossed(theirs, eye, at))
                got["after: shut by the joint patch"] += bool(crossed(raw, eye, at))
    return got


if __name__ == "__main__":
    frames = sorted(json.load(open(here / "frames.json")))
    total, failed = collections.Counter(), []
    with ProcessPoolExecutor(10) as pool:
        jobs = {pool.submit(one, frame): frame for frame in frames}
        for job in as_completed(jobs):
            try:
                total.update(job.result())
            except Exception as e:
                failed.append(repr(e)[:300])
    print(dict(total))
    print("frames", len(frames), "failed", len(failed), failed[:5])
    (out_dir / "slab.json").write_text(json.dumps({"total": total, "failed": failed}))
