#!/usr/bin/env python3
"""The feature catalogue's land features for the planes-and-faces stage, as a command (the library is bake/planes/land_features.py).

  tools/land_features.py [--map=MAP] [--features=FILE] [--rooms=ID,ID,...] [--sure-only] [--no-side-facts] [--out=FILE] --world=DIR

Prints the counts of what the catalogue adds, and for each room named its walls, shapes and the side facts that keep them off."""
import argparse
import json
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake

from bake.shared import paths as store_paths  # noqa: E402
import feature_catalogue  # noqa: E402
from bake.surface import surface_bake as sb
from bake.surface import constraint_pieces  # noqa: E402
from bake.planes.land_features import build  # noqa: E402
from bake.land import landform_field  # noqa: E402


def sides_read_ids(mm, map_path):
    """The MMapper ids whose sides reading is stored for their current text (feature_catalogue.load_sides)."""
    return set(feature_catalogue.load_sides(mm, os.path.join(store_paths.ROOT, "data", "world", "readings", "sides"), map_path))


def catalogue(map_path, side_facts, features_path=None, canyons=None):
    """bake.planes.land_features.build() with the map's sides readings (what the stage asks)."""
    from bake.inputs import pandora_survey
    mm = pandora_survey.load_mmapper(map_path)
    return build(map_path, features_path, side_facts, mm=mm, read=sides_read_ids(mm, map_path), canyons=canyons)


def stage_rooms(pf, inputs):
    """The rooms the stage pairs (room_planes.solve: surface_bake.build_constraints over the whole inputs, the bridges' decks
    with them): ({id: {"rect", "exits"}}, the bridge ids), for bake.planes.land_features.fit_to_bake(). Rebuilds the constraints."""
    # in BAKE_WORKERS processes: pmap() keeps the rooms' order, the same constraints as one (FEAT.107)
    C = constraint_pieces.constraints(inputs, sb.ctx.machine_workers(), lambda m: None, "land_features")
    rooms = dict(C.rooms)
    rooms.update({b: C.bridges[b] for b in C.bridges if b in C.plate_by_id})
    rooms.update({b: r for b, r in getattr(C, "beds", {}).items() if b in C.plate_by_id})     # FEAT.349: the AWAY gems' beds, paired as the stage pairs them
    return rooms, set(C.bridges)


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--map", default=store_paths.map_path())
    ap.add_argument("--features", default=None)
    ap.add_argument("--rooms", default="")
    ap.add_argument("--sure-only", action="store_true", help="no candidates, not even of unread rooms")
    ap.add_argument("--no-side-facts", action="store_true", help="do not leave tools/side_facts.py's sides alone (a count only)")
    ap.add_argument("--out", default=None)
    ap.add_argument("--world", required=True, help="the world folder holding the compiled land objects")
    a = ap.parse_args(argv)
    have = {}
    if not a.no_side_facts:
        from bake.side_plan import side_facts
        have, _c = side_facts.facts_for_map(a.map)
    from bake.inputs import pandora_survey
    mm = pandora_survey.load_mmapper(a.map)
    lf = build(a.map, a.features, have, mm=mm, read=sides_read_ids(mm, a.map), use_candidates=not a.sure_only,
               canyons=landform_field.canyon_rooms(landform_field.load(a.world)))
    rep = lf["report"]
    for k, v in rep["counts"].items():
        print("%-64s %d" % (k, v))
    print("walls %d sides in %d rooms %s; shapes %s in %d rooms; candidates used %d (rooms read %d)" % (
        rep["walls"], rep["wall_rooms"], rep["walls_by_kind"], rep["shapes"], rep["shape_rooms"], rep["candidates_used"],
        rep["rooms_read"]))
    for rid in [x for x in a.rooms.split(",") if x]:
        for letter, f in sorted(lf["walls"].get(rid, {}).items()):
            print("%s wall %s %s %s %.1f %s/%s: %s" % (rid, letter, f["land_feature"], f["way"], f["height"], f["source"], f["trust"],
                                                     f["sentence"][:100]))
        for s in lf["shapes"].get(rid, []):
            print("%s %s side=%s corner=%s %s %.1f %s/%s: %s" % (rid, s["shape"], s.get("side"), s.get("corner"), s["way"], s["height"],
                                                               s["source"], s["trust"], s["sentence"][:100]))
        for letter, f in sorted(have.get(rid, {}).items()):
            print("%s side_facts.py %s %s %.1f %s: %s" % (rid, letter, f["way"], f["height"], f["source"], f["sentence"][:90]))
        if rid not in lf["walls"] and rid not in lf["shapes"]:
            print("%s: no land feature from the catalogue" % rid)
    if a.out:
        with open(a.out, "w") as fh:
            json.dump({"schema": 1, "generated_by": "tools/land_features.py", **lf}, fh, indent=0, sort_keys=True)
        print("-> " + a.out)
    return 0


if __name__ == "__main__":
    sys.exit(main())
