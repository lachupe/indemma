"""Transformer `props` (FEAT.606): which props every room gets, decided from the whole reading and stored as pieces; no file is written
(the game's overlay is made from the pieces by step 8, a Godot step is handed them in its own tmp/: bake/props/pieces.py).

    python3 -m bake.props.transform_props --map=M [--readings=DIR] [--store=P] [--no-ingest]

Reads: the room readings (`reading`), the rooms' records (`room.rr`), the people of every room (`people`, step 2p), the hand layers'
room entries, the regions, the found layer's skies and who draws each room (`entry`), the map (the word rules' catalogue), and the data files the rules read
(bake/folders.json, row `props`: the registry, the rules, the word lists, the reread, the fixture lines).

Writes, per room (overlay key): `props_room` (the entry the overlay holds: `baked_props` and `variant`), `props_room_why` (what became of
each reading prop, row and exit: its outcome; the word records dropped; the hand layers' say) and one `props_report` piece, `report`
(the outcome tables). Compare the hand decisions for each changed room with its stored explanation. A change to a prop input
revisits its room and the rooms seeing a landmark through it, and replaces their contributions to the totals. Placement alone leaves those decisions intact.
"""
from __future__ import annotations

import argparse
from collections.abc import Mapping
import sys

from bake.inputs import masonry
from bake.inputs import sky as room_sky
from bake.inputs.transform import Step, PER_CALL
from bake.props import amounts, contents, decide, registry, word_rules, prop_queue
from bake.props.kinds import REPORT, REPORT_KEY, ROOM, WHY
from bake.shared import found_layer, keyed_table, store as store_mod


class _LazyReadings(Mapping):
    def __init__(self, raw):
        self._raw = raw

    def __getitem__(self, key):
        return store_mod.load(self._raw[key])

    def __iter__(self):
        return iter(self._raw)

    def __len__(self):
        return len(self._raw)

    def __contains__(self, key):
        return key in self._raw

INDEXES = {prop_queue.CONTEXT: prop_queue.memberships}
NAME = "props"
INPUTS = ("room.rr", "reading", "entry", "people")
REACH = PER_CALL
RUN = {"map": None}
FOUND_SKY = found_layer.REL + "#facts#sky#"
FOUND_MASONRY = found_layer.REL + "#facts#masonry#"
REGIONS = "data/overlays/regions.json#areas#"
HAND_ROOMS = tuple("data/overlays/%s#rooms#" % name for name in decide.HAND_LAYERS)
READ_ENTRIES = HAND_ROOMS + (REGIONS, FOUND_SKY, FOUND_MASONRY)


def reads_piece(kind, key):
    return kind != "entry" or key.startswith(READ_ENTRIES)


def all_calls(got):
    return set(got.keys.values()) | {REPORT_KEY}


def hand_inputs(hand, key):
    return {field: value for field, value in hand.get(key, {}).items() if value}


def wakes(changed, tx, got):
    rooms = set()
    for kind, piece in changed:
        if kind == "room.rr":
            return None
        if kind != "entry":
            rooms.add(piece)
        elif piece.startswith(REGIONS):
            rooms.update(tx.readers(prop_queue.CONTEXT, ("area:" + piece[len(REGIONS):],)))
        elif piece.startswith((FOUND_SKY, FOUND_MASONRY)):
            rooms.add(piece.split("#", 3)[3])
        else:
            key = piece.split("#", 2)[2]
            entries = {prefix + key: tx.get("entry", prefix + key) for prefix in HAND_ROOMS}
            previous = tx.get(WHY, key)
            if previous is not None and previous.get("hand", {}) != hand_inputs(decide.hand_rooms(entries), key):
                rooms.add(key)
    rooms = {key for key in rooms if tx.get(prop_queue.CONTEXT, key) is not None}
    return rooms | tx.readers(prop_queue.CONTEXT, ("sees:" + key for key in rooms))


def makers(kind, key, value):
    return (key,)


def entries_of(tx, prefixes):
    return tx.all_prefixed("entry", prefixes)


def found_facts(tx, prefix):
    return {piece[len(prefix):]: fact for piece, fact in entries_of(tx, (prefix,)).items()}


def shell_draws(key, answers):
    return masonry.answer_of(key, answers).get("drawer") == masonry.SHELL


def stamped(mm, keys, skies, answers):
    skies = room_sky.Skies(keys, {i: room.get("terrain", "") for i, room in mm.items()}, skies)
    out = {}
    for i, room in mm.items():
        out[i] = dict(room, sky=skies.of(i), shell=shell_draws(keys.get(i), answers))
    return out


def whole(tx, got):
    from bake.inputs import room_reading as rr
    mm = stamped(got.mm_rr, got.keys, found_facts(tx, FOUND_SKY), found_facts(tx, FOUND_MASONRY))
    cities = decide._cities(mm)
    areas = {}
    contexts = {key: dict(id=i, at=mm[i].get("at"), city=cities.get(i), area=rr.area_of(mm, i, areas),
                          directions=list(mm[i].get("exs") or {})) for i, key in got.keys.items()}
    return mm, dict(got.keys), contexts, {}, {}


def local(tx, calls):
    mm = prop_queue.Neighbours(tx)
    previous = {key: tx.get(prop_queue.CONTEXT, key) for key in calls}
    contexts = {key: dict(context) for key, context in previous.items()}
    keys = {}
    for key, context in contexts.items():
        rid = context["id"]
        keys[rid] = key
        room = mm.get(rid)
        room["sky"] = room_sky.sky_of(key, room.get("terrain", ""), {key: tx.get("entry", FOUND_SKY + key)})
        room["shell"] = shell_draws(key, {key: tx.get("entry", FOUND_MASONRY + key)})
        exits = room.get("exs") or {}
        room["exs"] = {d: exits[d] for d in context["directions"]}
        for targets in exits.values():
            for far in targets:
                target = mm.key(far)
                if target is not None:
                    keys[far] = target
                    if target not in previous:
                        previous[target] = tx.get(prop_queue.CONTEXT, target)
    return mm, keys, contexts, previous, tx.get(prop_queue.TOTALS, REPORT_KEY)


def compute(calls, tx, got):
    if not calls:
        return {}
    full = REPORT_KEY in calls
    mm, keys, contexts, previous, totals = whole(tx, got) if full else local(tx, calls)
    if full:
        readings = _LazyReadings(tx.all_bytes("reading"))
        people = {key: str(v or "") for key, v in tx.field("people", "people").items()}
        hand = decide.hand_rooms(entries_of(tx, HAND_ROOMS))
    else:
        readings = {key: row for key in calls if (row := tx.get("reading", key)) is not None}
        people = {key: str((tx.get("people", key) or {}).get("people", "")) for key in calls}
        hand = decide.hand_rooms({prefix + key: tx.get("entry", prefix + key) for prefix in HAND_ROOMS for key in calls})
    areas = {context["area"] for context in contexts.values()}
    entries = {area: tx.get("entry", REGIONS + area) for area in areas}
    regions = {context["id"]: str(entries[context["area"]].get("region", "")) for key, context in contexts.items()
               if key in readings and isinstance(entries[context["area"]], dict)}
    baker = decide.Baker(mm, keys, readings, registry.load(), keyed_table.load(decide.RULES), hand, regions, registry.flag_sets(),
                         amounts.load_rr7(), contents.load_contents(), people)
    if not full:
        baker.cells = prop_queue.Cells(tx)
        return prop_queue.produce(baker, contexts, totals, previous)
    from bake.room_rules.room_facts.catalogue import Catalogue
    return prop_queue.produce(baker, contexts, totals, previous,
                              catalogue=Catalogue.lazy(RUN["map"]), book=word_rules.rules(), pooled=True)


def export(tx, got, say=print):
    report = tx.get(REPORT, REPORT_KEY) or {}
    say("props: %d rooms, %d items" % (report.get("rooms baked", 0), report.get("items", 0)))
    return report.get("rooms baked", 0)


layout_fields = ("props", "add", "suppress", "environment", "sky")
input_fields = {"reading": ("key", "props", "features", "exits")}
STEP = Step(NAME, INPUTS, REACH, all_calls, compute, makers, export,
            wakes=wakes, reads_piece=reads_piece, INDEXES=INDEXES, layout_fields=layout_fields, input_fields=input_fields)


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
