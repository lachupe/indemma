"""The water pass as pieces of the bake store (FEAT.517 water; bake/dirty.py the contract, bake/water_bake.py the pass).

The user (2026-12-05): "Transformers shall be allowed to read inputs they need and write outputs they deem as changed. Change log will
show what changes." / "we expect the blast radius of changes to be rational and small".

Three kinds, owned by the surface's step (bake/surface_pieces.py: one piece format, Hasher/wrap/unwrap, one transaction):
  - water_reach, key = the reach's key (water_bake.roomed_key() ...): its record (level, rooms, kind, sea, course, the slack of each
    yes/no rule that decided it). A record that changed is a line of the change log (change_lines()).
  - water_window, key "ty/tx": a window of the water's shape (WIN points, MARGIN read round it): the hash of everything the window reads
    (WindowInputs.digest(): h as the windows before it left it, the river lines' samples that reach it, bodies, zones with reaches by key,
    the protected points' reads (water_bake.protected_digest()), the
    rects, marshes and rooms under the water near it, the code's VERSION), then its core's land, label and open apron. A window whose
    inputs hash equals its piece's is read back, any other is solved: a hash, never a tolerance or an area, so incremental == cold by
    bytes. Windows run in today's order on one h: a changed core wakes the later windows that read it through their own hash, and the
    chain stops where a window's output equals its piece (the user's "stop spread when changes drip below certain threshold", at 0).
  - water_lines, key "ty/tx": whether the window's core holds a point of a river line's water, by the hash of the samples that reach it
    (water_bake.LineField), so that the windows a run visits are known without the whole map's nearest-shape field.
Labels in a window piece are indexes into the piece's own key list: a renumbering (water_bake.number_reaches()) rewrites the final files
only, never a piece.
"""
from __future__ import annotations

import hashlib
import json
import math

import numpy as np

from bake.surface_pieces import Hasher, code_of, unwrap, wrap  # noqa: E402  (one piece format: B1's)

KIND_REACH = "water_reach"
KIND_WINDOW = "water_window"
KIND_LINES = "water_lines"      # key "ty/tx": whether a window's core holds a point of a river line's water (its nearest samples' hash)
VERSION = "water-window-2"     # bump when what a window writes changes beyond the code key


def window_key(ty, tx):
    return "%d/%d" % (ty, tx)


def _rect_bounds(rects, pt_of):
    """Point bounds (i0, i1, j0, j1) of rects (cells w, s, ww, hh), as _rect_raster() rasters them: float64 n x 4."""
    if not rects:
        return np.zeros((0, 4))
    out = np.empty((len(rects), 4))
    for n, (w, s_, ww, hh) in enumerate(rects):
        i0, j1 = pt_of(w, s_)
        i1, j0 = pt_of(w + ww, s_ + hh)
        out[n] = (i0, i1, j0, j1)
    return out


def _meets(bounds, win, pad):
    y0, y1, x0, x1 = win
    if not len(bounds):
        return np.zeros(0, np.int64)
    return np.nonzero((bounds[:, 1] >= x0 - pad) & (bounds[:, 0] < x1 + pad) & (bounds[:, 3] >= y0 - pad) & (bounds[:, 2] < y1 + pad))[0]


class WindowInputs:
    """Everything a water window reads besides h, ready to hash per window (water_bake.water_reaches(): one per run)."""

    def __init__(self, C, P, reaches, levels, bed_most, rooms, marsh_shares, lines, rect_rooms, other_rects, rimmed_rects, columns, margin, blend,
                 pt_of):
        self.C, self.P, self.columns, self.margin, self.lines = C, P, columns, margin, lines
        self.code = code_of("bake.water_bake")      # every module the window runs
        self.key_of = [r["key"] for r in reaches]
        self.handle_of = {k: n for n, k in enumerate(self.key_of)}
        self.levels, self.bed_most = np.asarray(levels, np.float32), np.asarray(bed_most, np.float32)
        self.rects = {}
        for name, rects in (("rooms", rect_rooms), ("others", other_rects), ("rimmed", rimmed_rects), ("decks", P["under_decks"])):
            rects = [tuple(float(v) for v in r[:4]) for r in rects]
            self.rects[name] = (rects, _rect_bounds(rects, pt_of))
        ids = [i for i in rooms if "rect" in rooms[i]]
        self.water_ids = ids
        self.water_bounds = _rect_bounds([tuple(rooms[i]["rect"][:4]) for i in ids], pt_of)
        self.rooms, self.marsh_shares, self.blend = rooms, marsh_shares, blend
        under = list((getattr(C, "under_water", None) or {}).items())
        self.under = under
        self.under_bounds = _rect_bounds([tuple(u["rect"][:4]) for _, u in under], pt_of)

    def _local(self, handles):
        """Handles (reach list places) as (sorted keys, local index of each handle): no list place enters a hash."""
        handles = np.asarray(handles, np.int64)
        u = np.unique(handles[handles >= 0])
        keys = sorted(self.key_of[int(k)] for k in u)
        rank = {k: n for n, k in enumerate(keys)}
        lut = {int(k): rank[self.key_of[int(k)]] for k in u}
        return keys, np.array([lut.get(int(k), -1) for k in handles], np.int64)

    def digest(self, ty, tx, win, h, protected):
        """The window's inputs hash; `protected` the hash of what its protected points read (water_bake.protected_digest())."""
        y0, y1, x0, x1 = win
        m = self.margin
        d = Hasher(VERSION, self.code, (ty, tx), tuple(int(v) for v in win), sorted(dict(self.C.box).items()))
        d.array(np.ascontiguousarray(h[y0:y1, x0:x1], np.float32))
        used = []
        # the river lines' samples that reach the window (LineField.near(): the nearest-shape field over it is theirs alone), in their order
        sub = self.lines.near(win)
        seed_handles = self.lines.seeds["reach"][sub]
        used.extend(np.unique(seed_handles).tolist())
        for name in ("x", "y", "hw"):
            d.array(self.lines.seeds[name][sub])
        parts = []
        for body in self.P["bodies"]:
            bi0, bj0, bi1, bj1 = body["bbox"]
            if bi1 < x0 - m or bi0 > x1 + m or bj1 < y0 - m or bj0 > y1 + m:
                continue
            used.append(body["reach"])
            parts.append(["body", self.key_of[body["reach"]], [list(r) for r in body["rects"]], list(body.get("rooms", [])),
                          [list(q) for q in body.get("middles", [])]])
        for name in ("cliff_feet", "open_sides"):
            for z in self.P[name]:
                if z["bbox"][2] >= x0 and z["bbox"][0] < x1 and z["bbox"][3] >= y0 and z["bbox"][1] < y1:
                    used.append(z["reach"])
                    parts.append([name, self.key_of[z["reach"]], {k: v for k, v in z.items() if k != "reach"}])
        for ci, cj, k, shallow in self.P["middles"]:
            if x0 - 3 <= ci < x1 + 3 and y0 - 3 <= cj < y1 + 3:
                used.append(k)
                parts.append(["middle", ci, cj, self.key_of[k], bool(shallow)])
        # the rooms of water near (the marshes' noise and shares, ponds; the lakes' inner rects), with their reach
        near = _meets(self.water_bounds, win, 4 * self.blend + 1)
        for n in near.tolist():
            rid = self.water_ids[n]
            r = self.rooms[rid]
            k = self.P["reach_of"].get(rid)
            if k is not None:
                used.append(k)
            parts.append(["room", rid, list(r["rect"][:4]), r.get("name", ""), self.marsh_shares.get(rid), None if k is None else self.key_of[k]])
        for name in ("rooms", "others", "rimmed", "decks"):
            rects, bounds = self.rects[name]
            parts.append([name, [rects[n] for n in _meets(bounds, win, 2).tolist()]])
        parts.append(["under", [[rid, list(u["rect"][:4]), float(u["lift"])] for n in _meets(self.under_bounds, win, 2).tolist()
                                for rid, u in [self.under[n]]]])
        d.text(json.dumps(parts, sort_keys=True, default=str))
        # the reaches the window reads, by key: level and bed depth (never their place in the list)
        keys, _ = self._local(sorted(set(int(k) for k in used if k is not None and k >= 0)))
        hs = [self.handle_of[k] for k in keys]
        d.text(json.dumps(keys))
        d.array(self.levels[hs] if hs else np.zeros(0, np.float32))
        d.array(self.bed_most[hs] if hs else np.zeros(0, np.float32))
        _, seed_local = self._local(seed_handles)
        d.array(seed_local)
        d.text(protected)
        return d.hexdigest()

    def handles(self, lab_local, keys):
        """A piece's label (index + 1 into its keys, 0 dry) as this run's labels (handle + 1)."""
        lut = np.array([0] + [self.handle_of[k] + 1 for k in keys], np.int32)
        return lut[lab_local]


def encode_window(win, out, stats, marsh_steps, key_of):
    """A window's result bytes (wrapped with its inputs hash by surface_pieces.wrap()): a JSON head (window, keys, stats, marsh steps, shape)
    with its length, then land (float32), label (int32 index + 1 into the keys) and open apron (bool), raw, little-endian. `out` None: a
    window without water."""
    head = {"win": [int(v) for v in win], "stats": {k: int(v) for k, v in sorted(stats.items())},
            "marsh": {rid: dict(sorted(c.items())) for rid, c in sorted(marsh_steps.items(), key=lambda kv: int(kv[0]))}}
    blobs = []
    if out is not None:
        land, lab, apron = out
        u = np.unique(lab[lab > 0])
        keys = sorted(key_of[int(k) - 1] for k in u)
        rank = {k: n + 1 for n, k in enumerate(keys)}
        lut = np.zeros(int(lab.max()) + 1 if lab.size else 1, np.int32)
        for k in u.tolist():
            lut[k] = rank[key_of[k - 1]]
        head.update(keys=keys, shape=list(land.shape))
        blobs = [np.ascontiguousarray(land, "<f4").tobytes(), np.ascontiguousarray(lut[lab], "<i4").tobytes(),
                 np.ascontiguousarray(apron, bool).tobytes()]
    hb = json.dumps(head, sort_keys=True, separators=(",", ":")).encode()
    return b"".join([np.array([len(hb)], "<i8").tobytes(), hb] + blobs)


def decode_window(data, win):
    """(out, stats, marsh steps) of encode_window()'s bytes (unwrapped), out = (land, label local, apron, keys) or None; None for a
    window other than `win`."""
    if data is None:
        return None
    n = int(np.frombuffer(data, "<i8", 1, 0)[0])
    at = 8
    head = json.loads(data[at:at + n])
    at += n
    if head["win"] != [int(v) for v in win]:
        return None
    marsh_steps = {rid: c for rid, c in head["marsh"].items()}
    if "shape" not in head:
        return None, head["stats"], marsh_steps
    H, W = head["shape"]
    land = np.frombuffer(data, "<f4", H * W, at).reshape(H, W).astype(np.float32)
    at += 4 * H * W
    lab = np.frombuffer(data, "<i4", H * W, at).reshape(H, W).astype(np.int32)
    at += 4 * H * W
    apron = np.frombuffer(data, bool, H * W, at).reshape(H, W).copy()
    return (land, lab, apron, head["keys"]), head["stats"], marsh_steps


# =============================================================================================================================
# Reach records and the change log
# =============================================================================================================================
def reach_record(r):
    """A reach's record as a piece value: what decides it and what it decides (no list place, no number)."""
    rec = {"level": round(float(r["level"]), 4), "rooms": list(r["rooms"]), "kind": r["kind"], "course": r.get("course"),
           "sea": bool(r.get("sea"))}
    if r.get("slack"):
        rec["slack"] = {k: round(float(v), 4) for k, v in sorted(r["slack"].items())}
    if r.get("cause"):
        rec["cause"] = r["cause"]
    return rec


def change_lines(old, new):
    """The change log's lines for the reach records ({key: record} before and now): one line a key added, removed or whose level, rooms,
    kind, course or sea changed, with its old and new level and what decided it (the record's `cause`, else its lowest room); records
    whose slacks or cause alone moved are counted in one line."""
    out, settled = [], 0
    for key in sorted(set(old) | set(new), key=_order):
        a, b = old.get(key), new.get(key)
        if a == b:
            continue
        if a is not None and b is not None and all(a.get(f) == b.get(f) for f in ("level", "rooms", "kind", "course", "sea")):
            settled += 1          # only a slack or the cause moved: no outcome changed, counted in one line below
            continue
        if a is None:
            out.append("water reach %s added: level %s, %d rooms, %s%s" % (key, b["level"], len(b["rooms"]), b["kind"], _cause(b)))
        elif b is None:
            out.append("water reach %s removed (was level %s, %d rooms)" % (key, a["level"], len(a["rooms"])))
        else:
            what = [f for f in ("level", "rooms", "kind", "course", "sea") if a.get(f) != b.get(f)]
            near = sorted(k for k in set(a.get("slack") or {}) | set(b.get("slack") or {})
                          if min((a.get("slack") or {}).get(k, math.inf), (b.get("slack") or {}).get(k, math.inf)) <= SLACK_NEAR)
            out.append("water reach %s: level %s -> %s%s%s%s" % (
                key, a["level"], b["level"], "" if what == ["level"] or not what else " (%s changed)" % ", ".join(what), _cause(b),
                "; near a rule's threshold: %s" % ", ".join(near) if near else ""))
    if settled:
        out.append("water: %d reach records moved their slacks or cause only (no level, room or kind changed)" % settled)
    return out


SLACK_NEAR = 2.0 / 1024        # a slack this small is a near tie, named in the change log (two grid steps)


def _cause(rec):
    c = rec.get("cause")
    return (", decided by %s" % c) if c else (", lowest room %s" % rec["rooms"][0] if rec.get("rooms") else "")


def _order(key):
    import re
    return tuple(int(t) if n % 2 else t for n, t in enumerate(re.split(r"(\d+)", key)))


def put_records(pieces, records):
    """The reach records put as pieces of the surface's store (kind water_reach, key the reach's key; surface_pieces.Pieces, one step, one
    transaction with the surface's other pieces). Returns the change log's lines against the records kept (change_lines())."""
    from bake.store import canon, load
    kept = pieces.kept(KIND_REACH)
    old = {k: load(v) for k, v in kept.items()}
    for key, rec in sorted(records.items()):
        pieces.put(KIND_REACH, key, canon(rec))
    return change_lines(old, records)


# =============================================================================================================================
# The equality rule (the user, 2026-12-05: "I'd soften the rule to 'same holding given threshold and deviations margin'")
# =============================================================================================================================
THRESHOLD = 1.0 / 1024          # TODO(feat/pc-grid): the height grid's THRESHOLD from bake/solver.py once that branch is in (one owner)
DEVIATION_MARGIN = 0.0          # TODO(feat/pc-grid): DEVIATION_MARGIN from bake/solver.py; the water's own drift measured 0 (pieces by hash)


def water_equal(cold, inc, h_cold=None, h_inc=None, label=None):
    """Incremental equals cold for the water (FABLE-WATER.md section 2): every reach key in both; each level within one float16 step;
    each rule's outcome the same, or its slack within THRESHOLD + DEVIATION_MARGIN in both (a near tie, listed); h after the water within
    THRESHOLD + DEVIATION_MARGIN outside the listed reaches' points (`label` the reach keys' points: {key: bool mask}, optional).
    `cold`, `inc` {key: record}. Returns (equal, report dict)."""
    from bake import water_verdict
    tol = THRESHOLD + DEVIATION_MARGIN
    report = {"only_cold": sorted(set(cold) - set(inc), key=_order), "only_inc": sorted(set(inc) - set(cold), key=_order),
              "levels": [], "near_ties": [], "other": []}
    for key in sorted(set(cold) & set(inc), key=_order):
        a, b = cold[key], inc[key]
        if abs(a["level"] - b["level"]) > float(water_verdict.step_of([a["level"]])[0]) + 1e-6:
            near = [k for k in set(a.get("slack") or {}) & set(b.get("slack") or {}) if a["slack"][k] <= tol and b["slack"][k] <= tol]
            (report["near_ties"] if near else report["levels"]).append([key, a["level"], b["level"], sorted(near)])
        elif any(a.get(f) != b.get(f) for f in ("rooms", "kind", "course", "sea")):
            report["other"].append(key)
    if h_cold is not None:
        d = np.abs(h_cold.astype(np.float64) - h_inc.astype(np.float64))
        if label is not None:
            for key, *_ in report["near_ties"]:
                if key in label:
                    d = np.where(label[key], 0.0, d)
        report["h_over_tolerance"] = int((d > tol).sum())
        report["h_max"] = float(d.max())
        report["h_bytes_equal"] = bool(np.array_equal(h_cold, h_inc))
    ok = not (report["only_cold"] or report["only_inc"] or report["levels"] or report["other"] or report.get("h_over_tolerance"))
    return ok, report
