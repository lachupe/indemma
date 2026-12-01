"""Landmark verdicts (FEAT.137 P1): the registry's facts (data/overlays/landmarks_hand.json, read through bake/hand_layers.py) measured on a
baked world folder. The verdicts change nothing; the `fall` facts (fall_facts()) are compiled into the story's solve and the water stage (P3).

  summit    the crown (the fine grid at the anchor) against the ring of points 0.75 < d <= radius cells round it
  above     floor(x) - floor(y) >= by          level   max - min of the floors within STORY_LEVEL_TOLERANCE
  fall      two reaches joined by a step the client draws as a curtain, dropping as asked (water.json)
  deck      a bridge deck standing `clear` over the highest water under its middle (heights.json fixed, water.bin)
  uses      the verdict statement_faults() already gives a hand statement (HS.n, LH.n, LK.n)
  label     none here (P5 chooses labels)

A fact verdict is present, wrong place, too small, flat, missing, unmeasured (a room the folder has no floor or plate for: a local space's)
or n/a. A landmark's verdict is the worst of its facts. A fault: a fact not present (n/a ignored); an `accepted` landmark's faults fail
--verify (bake/verify.py verify_landmarks), a `draft` landmark's are listed. An accepted landmark with an unmeasured fact is a fault too.

    python3 bake/landmarks.py WORLD_DIR [--registry FILE] [--json OUT] [--strict]
"""
from __future__ import annotations

import json
import math
import os
import sys

import numpy as np

PROJECT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if PROJECT not in sys.path:      # run as a script: the project on the path for `from bake import ...`
    sys.path.insert(0, PROJECT)
from bake.grid import FINE  # noqa: E402
from bake import water_model  # noqa: E402  (is_fall(): the one decision of which steps are curtains)
from bake.world_io import read_fine_grid, read_runs, runs_labels  # noqa: E402

SUMMIT_CROWN_SLACK = 0.05      # units: the crown may sit this far under the ring's highest point
SHORT = 0.05                   # units: a fact is broken where the land is more than this short of it
FLAT_PROMINENCE = 1.0          # units: under this a summit's mass is no hill at all
CROWN_RING_INNER = 0.75        # cells: the ring starts here (the crown's own shoulder is not the ring)
LEVEL_TOLERANCE = 0.3          # bake/story.py STORY_LEVEL_TOLERANCE (imported lazily by level_tolerance())
ORDER = ("missing", "wrong place", "too small", "flat", "unmeasured", "present")      # worst first; "n/a" is ignored


def level_tolerance():
    from bake.story import STORY_LEVEL_TOLERANCE
    return STORY_LEVEL_TOLERANCE


def result(verdict, got=None, wanted=None):
    return {"verdict": verdict, "got": got or {}, "wanted": wanted or {}}


def _bilinear(fine, box, east, north, per_cell=FINE):
    rows, columns = fine.shape
    fx = (east - box["west"] + 0.5) * per_cell - 0.5
    fy = (box["north"] + 0.5 - north) * per_cell - 0.5
    i0, j0 = int(math.floor(fx)), int(math.floor(fy))
    tx, ty = fx - i0, fy - j0
    i0, j0 = min(max(i0, 0), columns - 2), min(max(j0, 0), rows - 2)
    b = fine[j0:j0 + 2, i0:i0 + 2].astype(np.float64)
    return float((b[0, 0] * (1 - tx) + b[0, 1] * tx) * (1 - ty) + (b[1, 0] * (1 - tx) + b[1, 1] * tx) * ty)


def summit_verdict(fine, box, at, radius, by, per_cell=FINE):
    """`at` (east, north) in cells. crown: the grid there; ring: its points 0.75 < d <= radius cells."""
    east, north = float(at[0]), float(at[1])
    wanted = {"by": by, "radius": radius}
    crown = _bilinear(fine, box, east, north, per_cell)
    rows, columns = fine.shape
    fx = (east - box["west"] + 0.5) * per_cell - 0.5
    fy = (box["north"] + 0.5 - north) * per_cell - 0.5
    reach = int(math.ceil(radius * per_cell)) + 1
    i0, i1 = max(int(fx) - reach, 0), min(int(fx) + reach + 1, columns)
    j0, j1 = max(int(fy) - reach, 0), min(int(fy) + reach + 1, rows)
    if i0 >= i1 or j0 >= j1:
        return result("unmeasured", {"crown": round(crown, 3)}, wanted)
    jj, ii = np.mgrid[j0:j1, i0:i1]
    d = np.hypot(ii - fx, jj - fy) / per_cell
    ring = fine[j0:j1, i0:i1].astype(np.float64)[(d > CROWN_RING_INNER) & (d <= radius)]
    if ring.size == 0:
        return result("unmeasured", {"crown": round(crown, 3)}, wanted)
    top, mean = float(ring.max()), float(ring.mean())
    got = {"crown": round(crown, 3), "ring_max": round(top, 3), "ring_mean": round(mean, 3)}
    if crown >= top - SUMMIT_CROWN_SLACK and crown - mean >= by:
        return result("present", got, wanted)
    if top > crown + SUMMIT_CROWN_SLACK and top - mean >= by:
        return result("wrong place", got, wanted)
    return result("too small" if max(crown, top) - mean >= FLAT_PROMINENCE else "flat", got, wanted)


def floors_verdict(kind, floors, rooms, by=None):
    """`above` (rooms [x, y]: floor(x) - floor(y) >= by) or `level` (max - min of the floors within the story's tolerance)."""
    got_floors = [floors.get(str(r)) for r in rooms]
    if not rooms or None in got_floors:
        return result("unmeasured", {"rooms": [str(r) for r, f in zip(rooms, got_floors) if f is None]}, {})
    if kind == "above":
        diff = got_floors[0] - got_floors[1]
        return result("present" if diff >= float(by) - SHORT else "too small", {"difference": round(diff, 3)}, {"by": by})
    spread = max(got_floors) - min(got_floors)
    return result("present" if spread <= level_tolerance() + SHORT else "too small", {"spread": round(spread, 3)}, {"within": level_tolerance()})


def fall_verdict(water_doc, top, foot, drop):
    """water.json: the reaches of `top` and `foot` differ and a step joins them (upper the top's, lower the foot's) dropping `drop`, drawn as a curtain."""
    reaches = water_doc.get("rooms") or {}
    wanted = {"drop": drop}
    if str(top) not in reaches or str(foot) not in reaches:
        return result("unmeasured", {}, wanted)
    upper, lower = reaches[str(top)], reaches[str(foot)]
    if upper == lower:
        return result("missing", {"reach": upper}, wanted)
    steps = [s for s in water_doc.get("steps") or [] if s.get("upper") == upper and s.get("lower") == lower]
    if not steps:
        return result("missing", {"upper": upper, "lower": lower}, wanted)
    best = max(steps, key=lambda s: float(s.get("drop", 0.0)))
    got = {"drop": round(float(best.get("drop", 0.0)), 3), "curtain": water_model.is_fall(best)}
    ok = float(best.get("drop", 0.0)) >= drop - SHORT and water_model.is_fall(best)
    return result("present" if ok else "too small", got, wanted)


def deck_verdict(fixed, plates, labels, levels, box, room, clear, per_cell=FINE):
    """`fixed` heights.json's decks, `plates` surface.json's, `labels` the reach id of each fine point (0: none), `levels` reach id -> level."""
    wanted = {"clear": clear}
    room = str(room)
    if room not in fixed or room not in plates:
        return result("unmeasured", {}, wanted)
    floor = float(fixed[room]["floor"])
    cx, cy = plates[room]["c"]
    ci = int(round((cx - box["west"] + 0.5) * per_cell - 0.5))
    cj = int(round((box["north"] + 0.5 - cy) * per_cell - 0.5))
    rows, columns = labels.shape
    block = labels[max(cj - 1, 0):min(cj + 2, rows), max(ci - 1, 0):min(ci + 2, columns)]
    found = [levels[int(k)] for k in np.unique(block) if int(k) and int(k) in levels]
    if not found:
        return result("missing", {"deck": round(floor, 3)}, wanted)
    water = max(found)
    over = floor - water
    return result("present" if over >= clear - SHORT else "too small", {"deck": round(floor, 3), "water": round(water, 3), "over": round(over, 3)}, wanted)


def uses_verdict(ident, held, faults):
    """The verdict statement_faults() gives `ident`: its lines begin with the id."""
    def has(rows):
        return any(str(r) == ident or str(r).startswith(ident + " ") for r in rows)
    if has(faults):
        return result("too small", {}, {"id": ident})
    return result("present" if has(held) else "missing", {}, {"id": ident})


def landmark_verdict(facts):
    """The worst verdict of the facts (n/a ignored); n/a when none is left."""
    verdicts = {f["verdict"] for f in facts} - {"n/a"}
    for v in ORDER:
        if v in verdicts:
            return v
    return "n/a"


def faults(rows):
    """(accepted, draft) ids with a fault. An accepted landmark fails on anything not present, an unmeasured fact included (nothing that
    cannot be checked is accepted); a draft one is listed for missing, wrong place, too small and flat."""
    accepted, draft = [], []
    for row in rows:
        verdict = {f["verdict"] for f in row["facts"]} - {"n/a", "present"}
        if row["status"] == "accepted":
            if verdict:
                accepted.append(row["id"])
        elif verdict - {"unmeasured"}:
            draft.append(row["id"])
    return accepted, draft


def counts(rows):
    accepted, draft = faults(rows)
    return {"landmarks": len(rows), "accepted": sum(r["status"] == "accepted" for r in rows),
            "faults_accepted": len(accepted), "faults_draft": len(draft)}


def anchor_point(at, plates):
    """(east, north) of a fact's anchor: a room's plate centre, or a cell; None where the room has no plate."""
    if not isinstance(at, dict):
        return None
    if "cell" in at:
        return float(at["cell"][0]), float(at["cell"][1])
    plate = plates.get(str(at.get("room")))
    return (float(plate["c"][0]), float(plate["c"][1])) if plate else None


def water_labels(folder, shape):
    """water.bin as a grid of reach ids (uint16 where they fit) over the fine grid."""
    runs = read_runs(folder)
    if runs is None:
        raise FileNotFoundError(os.path.join(folder, "water.bin"))
    return runs_labels(runs, shape, np.uint16 if len(runs) == 0 or runs[:, 3].max() < 65536 else np.int32)


def measure(fact, ctx):
    """One fact's result on the world `ctx` (loaded lazily by world_verdicts)."""
    kind = fact["kind"]
    if kind == "label":
        return result("n/a")
    if kind == "summit":
        point = anchor_point(fact.get("at"), ctx.plates())
        if point is None:
            return result("unmeasured")
        return summit_verdict(ctx.fine(), ctx.box, point, float(fact["radius"]), float(fact["by"]))
    if kind in ("above", "level"):
        return floors_verdict(kind, ctx.floors(), fact.get("rooms") or [], fact.get("by"))
    if kind == "fall":
        return fall_verdict(ctx.water(), fact["top"], fact["foot"], float(fact["drop"]))
    if kind == "deck":
        return deck_verdict(ctx.fixed(), ctx.plates(), ctx.labels(), ctx.levels(), ctx.box, fact["room"], float(fact["clear"]))
    if kind == "uses":
        held, faulty = ctx.statements()
        return uses_verdict(str(fact["id"]), held, faulty)
    return result("unmeasured")


class World:
    """A baked world folder, each file read once and only when a fact needs it."""
    def __init__(self, folder):
        self.folder = folder
        with open(os.path.join(folder, "world.json")) as handle:
            self.world = json.load(handle)
        self.box = self.world["box"]
        self._memo = {}

    def _once(self, name, make):
        if name not in self._memo:
            self._memo[name] = make()
        return self._memo[name]

    def _json(self, name):
        with open(os.path.join(self.folder, name)) as handle:
            return json.load(handle)

    def heights(self):
        return self._once("heights", lambda: self._json("heights.json"))

    def floors(self):
        def make():
            doc = self.heights()
            out = {k: float(v["floor"]) for k, v in (doc.get("rooms") or {}).items()}
            out.update({k: float(v["floor"]) for k, v in (doc.get("fixed") or {}).items()})
            return out
        return self._once("floors", make)

    def fixed(self):
        return self.heights().get("fixed") or {}

    def plates(self):
        return self._once("plates", lambda: self._json(self.world["surface"]["document"])["plates"])

    def water(self):
        return self._once("water", lambda: self._json("water.json"))

    def levels(self):
        return self._once("levels", lambda: {int(r["id"]): float(r["level"]) for r in self.water().get("reaches") or []})

    def fine(self):
        def make():
            return read_fine_grid(self.folder, self.world).astype(np.float32)
        return self._once("fine", make)

    def labels(self):
        return self._once("labels", lambda: water_labels(self.folder, self.fine().shape))

    def statements(self):
        def make():
            from bake.verify import statement_faults
            bad, held = statement_faults(self.folder)
            return held, bad
        return self._once("statements", make)


def fall_facts(path=None):
    """The registry's `fall` facts, whatever the entry's status (FEAT.137 P3: the bake keeps every one, as it keeps a hand statement): [{"top",
    "foot", "drop", "basis" (the landmark's id)}]. world_bake.py merges them with the hand's waterfall readings (story.water_falls_of())."""
    from bake import hand_layers
    out = []
    for entry in hand_layers.landmarks(path):
        for fact in entry.get("facts") or []:
            if fact.get("kind") == "fall" and fact.get("top") and fact.get("foot") and fact.get("drop") is not None:
                out.append({"top": str(fact["top"]), "foot": str(fact["foot"]), "drop": float(fact["drop"]), "basis": str(entry["id"])})
    return out


def world_verdicts(folder, registry=None):
    """The report (module docstring of the spec): one row per landmark of the registry, each fact measured on `folder`."""
    from bake import hand_layers
    entries = hand_layers.landmarks(registry)
    ctx = World(folder)
    rows = []
    for entry in entries:
        facts = []
        for fact in entry.get("facts") or []:
            one = measure(fact, ctx)
            facts.append(dict(one, kind=fact["kind"]))
        rows.append({"id": entry["id"], "status": entry["status"], "verdict": landmark_verdict(facts), "facts": facts})
    return {"schema": 1, "world": folder, "registry": registry or hand_layers.path_of("landmarks"), "counts": counts(rows), "landmarks": rows}


def line(row):
    first = next((f for f in row["facts"] if f["verdict"] != "n/a"), None)
    numbers = " ".join("%s=%s" % kv for kv in (first["got"].items() if first else ())) if first else ""
    return "%-28s %-8s %-11s %s" % (row["id"], row["status"], row["verdict"], ("%s: %s" % (first["kind"], numbers)) if first else "")


def main(argv):
    args = list(argv)
    if not args or args[0].startswith("--"):
        print(__doc__)
        return 2
    folder, registry, out, strict = args.pop(0), None, None, False
    while args:
        flag = args.pop(0)
        if flag == "--registry":
            registry = args.pop(0)
        elif flag == "--json":
            out = args.pop(0)
        elif flag == "--strict":
            strict = True
        else:
            print("unknown option %s" % flag)
            return 2
    report = world_verdicts(folder, registry)
    for row in report["landmarks"]:
        print(line(row))
    print("landmarks: %(landmarks)d, %(accepted)d accepted, %(faults_accepted)d accepted faults, %(faults_draft)d draft faults" % report["counts"])
    if out:
        with open(out, "w") as handle:
            json.dump(report, handle, indent=1)
    return 1 if strict and report["counts"]["faults_accepted"] else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
