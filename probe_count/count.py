import hashlib, json, os, sys, time, collections
from concurrent.futures import ProcessPoolExecutor, as_completed
from pathlib import Path
here = Path(__file__).resolve().parent; root = here.parent; out_dir = Path(sys.argv[1]); out_dir.mkdir(parents=True, exist_ok=True)
os.environ.update(OMP_NUM_THREADS="1", OPENBLAS_NUM_THREADS="1", MUME_BAKE_CALL_CACHE="off"); sys.dont_write_bytecode = True; sys.path.insert(0, str(root)); os.chdir(root)
import numpy as np
from bake.cave_shell import rooms as R, step as S, mesh as M, ways, formations
from bake.cave_shell.field import StoreyField

NEW = dict(opened=ways.opened, open_points=ways.open_points, lined=ways.lined, rim_loops=ways.rim_loops, declared=M.declared, on_side=ways.on_side)


def old_declared(f, px, py):
    out = NEW["declared"](f, px, py)
    for o in f.place.rooms.values():
        if o.storey > f.storey and not o.shell and o not in f.place.voids:
            (cx, cy), (hx, hy) = o.centre, o.half
            out |= (np.abs(px - cx) < hx + M.DECLARED_NEAR) & (np.abs(py - cy) < hy + M.DECLARED_NEAR)
    return out


def arm(old, chains):
    def rim(whole, cut, names, rects):
        got = NEW["rim_loops"](whole, cut, names, rects)
        chains["down" if "floor" in names else "up"] += sum(not closed for loops in got.values() for _l, closed in loops)
        return got
    ways.rim_loops = rim
    if old:
        ways.open_points = lambda parts, stops=(): set()
        ways.on_side = lambda p, o: np.ones(len(p), bool)
        ways.lined = lambda *a, voids=(), **kw: NEW["lined"](*a, voids=[None], **kw)
    else:
        ways.open_points, ways.lined, ways.on_side = NEW["open_points"], NEW["lined"], NEW["on_side"]


def digest(p):
    return {n: hashlib.sha256(b"".join(np.ascontiguousarray(z).tobytes() for z in q)).hexdigest()[:20] for n, q in p.items()}


def one(frame):
    rows = {}
    prep = S.frame_prep(R.frame_inputs(frame, "data/world/edges.json.gz"))
    for storey, spots in prep["spots"]:
        place = S.placed(prep["place"], spots)
        cuts = M.brow_cuts(StoreyField(place, storey))
        f0 = S.storey_field(place, storey, cuts)
        f = S.storey_field(place, storey, cuts, formations.aprons(StoreyField(place, storey), {r.id: formations.room_pieces(f0, r) for r in f0.members}))
        kept = {}

        def both(whole, place_, storey_):
            for name, old in (("before", True), ("after", False)):
                chains = collections.Counter()
                arm(old, chains)
                kept[name] = (NEW["opened"](whole, place_, storey_), chains)
            return kept["after"][0]

        ways.opened = both
        S.built_parts(f, f.place, storey)
        row = {}
        for name, (p, chains) in kept.items():
            M.declared = NEW["declared"]
            h, fo = M.loose_edges(f, p)
            row[name] = {"open_down": chains["down"], "open_up": chains["up"], "holes": len(h), "folds": len(fo), "digest": digest(p)}
            M.declared = old_declared
            h, fo = M.loose_edges(f, p)
            M.declared = NEW["declared"]
            row[name]["holes_old_check"] = len(h)
        rows["%s %d" % (frame, storey)] = row
    return rows


if __name__ == "__main__":
    frames = sorted(json.load(open(here / "frames.json")))
    t0 = time.time()
    rows, failed = {}, {}
    with ProcessPoolExecutor(10) as pool:
        jobs = {pool.submit(one, frame): frame for frame in frames}
        for n, job in enumerate(as_completed(jobs)):
            try:
                rows.update(job.result())
            except Exception as e:
                failed[jobs[job]] = repr(e)
            if n % 25 == 0 or n == len(jobs) - 1:
                total = {a: {k: sum(r[a][k] for r in rows.values()) for k in ("open_down", "open_up", "holes", "folds", "holes_old_check")} for a in ("before", "after")}
                changed = sorted(k for k, r in rows.items() if r["before"]["digest"] != r["after"]["digest"])
                holed = {a: sorted(k for k, r in rows.items() if r[a]["holes"]) for a in ("before", "after")}
                got = dict(frames_done=n + 1, frames=len(frames), storeys=len(rows), totals=total, changed=len(changed), changed_keys=changed,
                           holed=holed, failed=failed, seconds=round(time.time() - t0))
                (out_dir / "count.json").write_text(json.dumps(got, indent=1))
                print(n + 1, len(rows), total, "changed", len(changed), "failed", len(failed), round(time.time() - t0), flush=True)
