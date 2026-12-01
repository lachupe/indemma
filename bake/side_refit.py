"""The entrances of a door re-bake (FEAT.207 step 3d, FEAT.217): a hand door edit re-bakes the touched doors at once (tools/door_rebake.sh,
the edge bake's rooms mode writes a door patch), and this re-fits those doors' entrances in the kept plan, so the editor shows the baked look.

    python3 -m bake.side_compose refit --sides=KEPT --doors=PATCH.json --edges=K1,K2 --out=OUT.json

  KEPT   the kept sides.json (side_compose's plan of the last full bake)
  PATCH  the door patch (EdgeTable.patch(), bake/steps/bake_edges.gd --rooms): {schema, base (sha256 of the kept edges.json.gz), rooms, faces,
         doors: {face: door}, edges: {edge key: record}}; a listed face with no door entry is a door removed
  K1,K2  the edge keys to re-fit (the patch's `edges`)
  OUT    {schema, base (the patch's), sides (sha256 of KEPT), edges: {key: {entrance, header, relay}}, skipped: {key: why}}:
           entrance  the entrance's state and look as the full bake writes it (side_frame.entrance_look(), side_kits.kit_look(): state, frame,
                     leaf, material, leaf_size, opening, a secret's found_leaf and found_material)
           header    the side_pieces.bin header row's 5th element ({frame, leaf, material, leaf_size}, side_frame.header_look()); None for a
                     secret (no row: its course runs whole)
           relay     whether the frame changed (posts where there were none, or the other way): records only, no pieces are laid here; the
                     frame's pieces stand as the last full bake laid them until the next one

The type, width and place of the entrance stay the kept plan's (they are the course's, not the door's): a door added where the kept plan has no
entrance, or an entrance the patch does not reach, is skipped with its reason, for the next full bake.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os

from bake import side_frame as fr

SCHEMA = 1


def door_of(key, patch):
    """(door, reached) of edge `key` in the patch: the edge record's door (the face it is read from, with its look), else a listed face's door;
    None where every listed face has none (the door removed). `reached` False where the patch lists no face of the edge."""
    edge = (patch.get("edges") or {}).get(key)
    if edge and edge.get("door"):
        return edge["door"], True
    doors, listed = patch.get("doors") or {}, set(patch.get("faces") or ())
    faces = [f for f in key.split("|") if f]
    for face in faces:
        if face in doors:
            return doors[face], True
    return None, bool(edge) or any(f in listed for f in faces)


def state_of(kept, door, edge):
    """What hangs now: secret (the door's or the edge's discovery), locked (NEED_KEY), the kept hung state or closed for a door, none for none."""
    if (door or {}).get("secret") or ((edge or {}).get("discovery") or {}).get("secret"):
        return "secret"
    if not door:
        return "none"
    if "NEED_KEY" in (door.get("flags") or ()):
        return "locked"
    return kept if kept in fr.HUNG_LEAVES else "closed"


def refit_one(key, rec, patch):
    """The re-fitted record of edge `key`'s entrance (kept plan `rec`), or (None, why)."""
    from bake import side_compose as sc
    door, reached = door_of(key, patch)
    if not reached:
        return None, "not in the patch"
    from bake import side_portals
    edge = side_portals.shared(dict((patch.get("edges") or {}).get(key) or {"key": key}, key=key, door=door), patch.get("doors"))
    door = edge.get("door")                 # FIX.434: a door hidden from one face only is the seen face's (side_portals.shared())
    ent = dict(rec["entrance"])
    before = ent.get("frame", "none")
    ent["state"] = state_of(ent.get("state", "none"), door, edge)
    secret = ent["state"] == "secret"
    for k in ("found_leaf", "found_material", "opening"):
        ent.pop(k, None)
    sc.with_look(edge, dict(rec, entrance=ent, secret=secret), rec["entrance"].get("opening"))
    whole = fr.whole_of(secret, door, "doorway" in rec)        # FIX.512: a secret in a kit wall has its row but under a leaf of the wall
    return {"entrance": ent, "header": None if whole else fr.header_look(ent),
            "relay": ent["frame"] != before or whole != fr.runs_whole(rec)}, ""


def refit(sides_doc, patch, keys):
    """{edges, skipped} of the re-fitted entrances of `keys` (refit_one())."""
    sides = sides_doc.get("sides") or {}
    edges, skipped = {}, {}
    for key in keys:
        rec = sides.get(key)
        if not rec or "entrance" not in rec:
            skipped[key] = "no entrance in the kept plan" + (" (%s)" % rec["reason"] if rec and rec.get("reason") else "")
            continue
        out, why = refit_one(key, rec, patch)
        if out is None:
            skipped[key] = why
        else:
            edges[key] = out
    return {"edges": edges, "skipped": skipped}


def sha256_of(path):
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for block in iter(lambda: handle.read(1 << 20), b""):
            digest.update(block)
    return digest.hexdigest()


def main(argv=None):
    parser = argparse.ArgumentParser(prog="side_compose.py refit", description="re-fit the entrances of a door re-bake's edges (FEAT.207 3d)")
    parser.add_argument("--sides", required=True, help="the kept sides.json")
    parser.add_argument("--doors", required=True, help="the door patch (bake_edges.gd --rooms)")
    parser.add_argument("--edges", required=True, help="edge keys, comma separated")
    parser.add_argument("--out", required=True)
    args = parser.parse_args(argv)
    with open(args.sides, encoding="utf-8") as handle:
        sides_doc = json.load(handle)
    with open(args.doors, encoding="utf-8") as handle:
        patch = json.load(handle)
    keys = [k for k in args.edges.split(",") if k]
    doc = {"schema": SCHEMA, "what": "a door re-bake's entrances re-fitted on the kept plan (bake/side_refit.py): records only, no pieces",
           "base": patch.get("base", ""), "sides": sha256_of(args.sides), **refit(sides_doc, patch, keys)}
    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    with open(args.out, "w", encoding="utf-8") as handle:
        json.dump(doc, handle, separators=(",", ":"), sort_keys=True)
    print("side refit: %d entrances re-fitted, %d to re-lay, %d skipped -> %s" % (len(doc["edges"]), sum(1 for r in doc["edges"].values() if r["relay"]),
                                                                             len(doc["skipped"]), args.out))
    return 0
