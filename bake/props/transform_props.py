"""Transformer `props` (FEAT.606): which props every room gets, decided from the whole reading and stored as pieces; no file is written
(the game's overlay is made from the pieces by step 8, a Godot step is handed them in its own tmp/: bake/props/pieces.py).

    python3 -m bake.props.transform_props --map=M [--readings=DIR] [--store=P] [--no-ingest]

Reads: the room readings (`reading`), the rooms' records (`room.rr`), the people of every room (`people`, step 2p), the hand layers'
room entries and the regions and the found layer's skies (`entry`), the map (the word rules' catalogue), and the data files the rules read
(bake/folders.json, row `props`: the registry, the rules, the word lists, the reread, the fixture lines).

Writes, per room (overlay key): `props_room` (the entry the overlay holds: `baked_props` and `variant`), `props_room_why` (what became of
each reading prop, row and exit: its outcome; the word records dropped; the hand layers' say) and one `props_report` piece, `report`
(the outcome tables). Compare the hand decisions for each changed room with its stored explanation. A change to a prop input
rebuilds the cross-room decisions and totals. Placement alone leaves those decisions intact.
"""
from __future__ import annotations

import argparse
import json
import sys

from bake.inputs import sky as room_sky
from bake.inputs.transform import Step, PER_CALL
from bake.props import amounts, contents, decide, registry, word_rules
from bake.props.kinds import REPORT, REPORT_KEY, ROOM, WHY
from bake.shared import found_layer

NAME = "props"
INPUTS = ("room.rr", "reading", "entry", "people")
REACH = PER_CALL
RUN = {"map": None}
FOUND_SKY = found_layer.REL + "#facts#sky"
REGIONS = "data/overlays/regions.json#areas#"
HAND_ROOMS = tuple("data/overlays/%s#rooms#" % name for name in decide.HAND_LAYERS)
READ_ENTRIES = HAND_ROOMS + (REGIONS, FOUND_SKY + "#")


def reads_piece(kind, key):
    return kind != "entry" or key.startswith(READ_ENTRIES)


def all_calls(got):
    return set(got.keys.values()) | {REPORT_KEY}


def hand_inputs(hand, key):
    return {field: value for field, value in hand.get(key, {}).items() if value}


def wakes(changed, tx, got):
    rooms = set()
    for kind, piece in changed:
        if kind != "entry" or not piece.startswith(HAND_ROOMS):
            return all_calls(got) | set(tx.keys(ROOM))
        rooms.add(piece.split("#", 2)[2])
    for key in rooms:
        entries = {prefix + key: tx.get("entry", prefix + key) for prefix in HAND_ROOMS}
        previous = tx.get(WHY, key)
        if previous is None or previous.get("hand", {}) != hand_inputs(decide.hand_rooms(entries), key):
            return all_calls(got) | set(tx.keys(ROOM))
    return set()


def makers(kind, key, value):
    return (key,)


def entries_of(tx, prefixes):
    out = {}
    for piece in tx.keys("entry"):
        if piece.startswith(prefixes):
            out[piece] = tx.get("entry", piece)
    return out


def stamped(mm, keys, skies):
    skies = room_sky.Skies(keys, {i: room.get("terrain", "") for i, room in mm.items()}, skies)
    out = {}
    for i, room in mm.items():
        out[i] = dict(room, sky=skies.of(i))
    return out


def decisions(tx, got, map_path, hand):
    """(rooms, report, baked) of the map: plan() on the readings, the word rules, the people and the hand layers of the store."""
    from bake.room_rules.room_facts.catalogue import Catalogue
    from bake.inputs import room_reading as rr
    skies = {piece[len(FOUND_SKY) + 1:]: sky for piece, sky in entries_of(tx, (FOUND_SKY + "#",)).items()}
    mm = stamped(got.mm_rr, got.keys, skies)
    area_region = {piece[len(REGIONS):]: str(v.get("region", "")) for piece, v in entries_of(tx, (REGIONS,)).items() if isinstance(v, dict)}
    readings = tx.all("reading")
    regions = {i: area_region.get(rr.area_of(mm, i), "") for i in got.keys if got.keys[i] in readings}
    people = {key: str(v.get("people", "")) for key, v in tx.all("people").items()}
    catalogue = Catalogue.read(map_path)
    with open(decide.RULES, encoding="utf-8") as handle:
        rules = json.load(handle)
    return decide.plan(mm, dict(got.keys), readings, word_rules.Answers(catalogue), registry.load(), rules, hand, regions,
                       registry.flag_sets(), amounts.load_rr7(), contents.load_contents(), people)


def compute(calls, tx, got):
    if not calls:
        return {}
    hand = decide.hand_rooms(entries_of(tx, HAND_ROOMS))
    rooms, report, baked = decisions(tx, got, RUN["map"], hand)
    out = {(REPORT, REPORT_KEY): report}
    for i, room in baked.items():
        key = got.keys[i]
        out[(ROOM, key)] = rooms[key]
        why = {"records": room.records, "dropped": [list(d) for d in room.dropped]}
        if inputs := hand_inputs(hand, key):
            why["hand"] = inputs
        out[(WHY, key)] = why
    return out


def export(tx, got, say=print):
    report = tx.get(REPORT, REPORT_KEY) or {}
    say("props: %d rooms, %d items" % (report.get("rooms baked", 0), report.get("items", 0)))
    return report.get("rooms baked", 0)


layout_fields = ("props", "add", "suppress", "environment", "sky")
STEP = Step(NAME, INPUTS, REACH, all_calls, compute, makers, export,
            wakes=wakes, reads_piece=reads_piece, layout_fields=layout_fields)


def main(argv=None):
    from bake.inputs import transform
    from bake.shared import paths
    if argv is None:
        argv = sys.argv[1:]
    parser = argparse.ArgumentParser(add_help=False)
    parser.add_argument("--map", default=None)
    RUN["map"] = parser.parse_known_args(argv)[0].map or paths.map_path()
    return transform.main(STEP, "Every room's props decided from the readings and the word rules, as pieces.", argv)


if __name__ == "__main__":
    sys.exit(main())
