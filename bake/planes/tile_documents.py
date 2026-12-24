"""What a planes tile does to the world's documents (water.json, heights.json, surface.json), as a record of its own, and the fold of the records
(BAKE.108). The documents after the tiles are the surface's, then every laid tile's record in the tiles' order: ids, the order of lists and of keys,
and a room two tiles write come out of that order alone, whichever tile was ready first.

record_of() makes a record from the tile's result and the sea, on no grid of the land and no document, in the process that lays the tile; it is kept in
the tile's block (bake/planes/tile_laying.py). What hangs on the documents as they stand (the letter a side has, whether a room has a plate, a
reach's number) is decided in the fold. A record counts its reaches from 1; the fold gives them their ids."""
from __future__ import annotations

import collections
import json

import numpy as np

from bake.inputs import core_claims
from bake.planes.planes_faces import core_rim
from bake.shared import exit_rule, land_samples, sea_cells
from bake.shared.grid import FINE, UNIT
from bake.side_plan import side_record
from bake.water import water_model

BANK_SIDE_LEAST = 6
BANK_STRIP = 2.5


def bank_records(game, cut_banks, bars, origin, box):
    """{land room: {side letter: "cut" | "bar"}} of the tile's own land rooms (game reg_ids, not water, not a bridge): a side whose strip
    (BANK_STRIP units either side of it, within its length) holds BANK_SIDE_LEAST points of the tile's cut banks, else of its bars
    (FEAT.91 package 12: what the client reads to draw the side as that bank, not a bank of boulders)."""
    if cut_banks is None or bars is None:
        return {}
    j0, i0 = origin
    H, W = bars.shape
    out = {}
    rooms, klass = game.get("rooms") or {}, game.get("klass") or {}
    for rid in game.get("reg_ids") or []:
        r = rooms.get(rid)
        if r is None or klass.get(rid) in ("water", "bridge") or r.get("rect") is None:
            continue
        w, s_, ww, hh = r["rect"]
        for letter, (x0, x1, y0, y1) in (("w", (w, w, s_, s_ + hh)), ("e", (w + ww, w + ww, s_, s_ + hh)),
                                         ("s", (w, w + ww, s_, s_)), ("n", (w, w + ww, s_ + hh, s_ + hh))):
            pad = BANK_STRIP / 16.0
            ia = int(np.floor((x0 - pad - box["west"] + 0.5) * FINE)) - i0
            ib = int(np.ceil((x1 + pad - box["west"] + 0.5) * FINE)) - i0
            ja = int(np.floor((box["north"] + 0.5 - (y1 + pad)) * FINE)) - j0
            jb = int(np.ceil((box["north"] + 0.5 - (y0 - pad)) * FINE)) - j0
            ia, ib, ja, jb = max(ia, 0), min(ib, W), max(ja, 0), min(jb, H)
            if ia >= ib or ja >= jb:
                continue
            if int(cut_banks[ja:jb, ia:ib].sum()) >= BANK_SIDE_LEAST:
                out.setdefault(rid, {})[letter] = "cut"
            elif int(bars[ja:jb, ia:ib].sum()) >= BANK_SIDE_LEAST:
                out.setdefault(rid, {})[letter] = "bar"
    return out


SEA_SAME_LEVEL = 0.02


def sea_mark(reach, sea_was):
    """{"sea": True} for a tile's reach (its rooms, level) holding a room the water stage made the sea's water (`sea_was` {room: the sea's
    level}) at that level, else {}. The tiles re-solve the water into reaches of their own: the tributary at the Iron Bridge (900, 901, reach
    2364 of the combined trial 00424d2de) stood at the sea's level, joined to it, but lost the mark and was drawn as a murky river beside
    the sea's water, a straight seam of colour on the cell's line under the bridge (FIX.271)."""
    for q in reach.get("rooms") or ():
        if q in sea_was and abs(float(reach.get("level", np.nan)) - sea_was[q]) <= SEA_SAME_LEVEL:
            return {"sea": True}
    return {}


RANK = {"F": 0, "S": 1, "T": 2, "C": 3}
ACROSS = {"n": "s", "s": "n", "e": "w", "w": "e"}
SIDE_WORD = {"n": "north", "e": "east", "s": "south", "w": "west"}


def plain(value):
    """`value` as json.loads(json.dumps(value)) gives it back: what a document may hold."""
    return json.loads(json.dumps(value))


def core_points(res):
    """A result's own cells as points of the whole grid (rows from, to, columns from, to)."""
    j0, _j1, i0, _i1 = res["win"]
    a, b, c, d = res["core"]
    return j0 + a, j0 + b, i0 + c, i0 + d


def laid_steps(res):
    """The steps of a result's water as they are laid, `upper` and `lower` in the result's own numbers: the lip and foot points on its own
    cells; a step with none of one of them is not laid."""
    J0, J1, I0, I1 = core_points(res)
    out = []
    for step in res["game"]["water"]["_steps"]:
        lip, foot = ([q for q in step[part] if J0 <= q[1] < J1 and I0 <= q[0] < I1] for part in ("lip", "foot"))
        if lip and foot:
            out.append(dict(step, lip=lip, foot=foot, width=round(len(lip) * UNIT, 1)))
    return out


def _reaches(res, label, box, sea, sea_per):
    """[{"reach", "points", "bbox", "rooms"}] of a result's reaches: `label` its water as laid, "rooms" the rooms of the reach whose middle lies on
    the tile's own cells, [id, east, north, whether the sea touches the room's cell]."""
    (j0, _j1, i0, _i1), core, rooms, out = res["win"], core_points(res), res["game"]["rooms"], []
    for number, reach in enumerate(res["game"]["water"]["_reaches"], 1):
        rows, columns = np.nonzero(label == number)
        named = [(rid, rooms[rid]) for rid in reach["rooms"] if rid in rooms and water_model.paints_room(rooms[rid], box, core, FINE)]
        out.append({"reach": reach, "points": len(rows),
                    "bbox": [int(columns.min() + i0), int(rows.min() + j0), int(columns.max() + i0), int(rows.max() + j0)] if len(rows) else [],
                    "rooms": [[rid, float(r["cx"]), float(r["cy"]), sea_cells.touches_sea(sea, box, sea_per, r["cx"], r["cy"])] for rid, r in named]})
    return out


def _letters(game):
    """{room: {side: [letter, whether an exit walks over it]}} of a result's sides: the steeper of two records of one side; a ledge's side is a cliff."""
    letters, walked, reg = collections.defaultdict(dict), set(), set(game["reg_ids"])
    for side in game["side_kinds"]:
        if side["a"] not in reg and side["b"] not in reg:
            continue
        if side["kind"] == "face":
            letter = "C" if side["angle"] >= 75.0 else "T"
        elif side["kind"] == "walk" and side.get("stair"):
            letter = "T"
        else:
            letter = "F" if side["drop"] < 0.3 else "S"
        for rid, at in ((side["a"], side["side"]), (side["b"], ACROSS[side["side"]])):
            before = letters[rid].get(at)
            if before is None or RANK[letter] > RANK[before]:
                letters[rid][at] = letter
            if side["kind"] == "walk":
                walked.add((rid, at))
    for rid, at in game["ledge_sides"].items():
        letters[rid][at] = "C"

    def walks(rid, at):
        flags = [fl for word, targets, fl in (game["rooms"].get(rid) or {}).get("exits", []) if word == SIDE_WORD[at] and targets]
        return (rid, at) in walked or any(exit_rule.is_exit(fl) and "CLIMB" not in fl for fl in flags)
    return {rid: {at: [letter, walks(rid, at)] for at, letter in by.items()} for rid, by in letters.items()}


def moved_plate(rid, core, game, win, mates, index_of, box):
    """The plate of a room moved onto its core box: its middle, its rim (core_rim()), the room's middle and the floor there."""
    (j0, _j1, i0, _i1), owner = win, game["owner"]
    c0, c1, c2, c3 = core
    index = index_of.get(rid)
    if index is not None:
        if not mates.own_points(owner[c2 - j0:c3 - j0, c0 - i0:c1 - i0], rid).any():
            rows, columns = np.nonzero(owner == index)
            if len(rows):
                c0, c1, c2, c3 = int(columns.min() + i0), int(columns.max() + i0) + 1, int(rows.min() + j0), int(rows.max() + j0) + 1
        own = mates.own_points(owner[c2 - j0:c3 - j0, c0 - i0:c1 - i0], rid)
        if own.any() and not own.all():
            a0, a1, b0, b1 = core_claims.kept_box(own)
            if a1 > a0 and b1 > b0:
                c0, c1, c2, c3 = c0 + b0, c0 + b1, c2 + a0, c2 + a1
    column, row = (c0 + c1 - 1) / 2.0, (c2 + c3 - 1) / 2.0
    middle = [round(float(box["west"] - 0.5 + (column + 0.5) / FINE), 5), round(float(box["north"] + 0.5 - (row + 0.5) / FINE), 5)]
    (floor, east, north), room = game["planes"][rid], game["rooms"][rid]
    away = (middle[0] - room["cx"]) * 16.0, (middle[1] - room["cy"]) * 16.0
    return {"c": middle, "rim": core_rim(c0, c1, c2, c3), "middle": [round(float(room["cx"]), 5), round(float(room["cy"]), 5)],
            "f": round(float(floor + east * away[0] + north * away[1]), 4), "tilt": [round(float(east), 4), round(float(north), 4)]}


def _rooms(res, box):
    """[[room, what the tile says of it]] in the order of the window's rooms: a bridge's `deck`; else `floor` and `tilt` (not of a room it held),
    `letters` (_letters()), `core` and, but for a room of water, the `plate` on it (moved_plate())."""
    game = res["game"]
    letters, reg, held = _letters(game), set(game["reg_ids"]), set(game["held"])
    index_of = {rid: index for index, rid in game["oid"].items()}
    mates = core_claims.Mates(index_of, {o: game["rooms"][o].get("rect") for o in game["win_ids"] if o in game["rooms"]}, game["core_box"])
    out = []
    for rid in game["win_ids"]:
        floor, east, north = game["planes"][rid]
        if game["klass"][rid] == "bridge":
            if rid in reg:
                out.append([rid, {"deck": round(float(floor), 4)}])
            continue
        said = {}
        if rid not in held:
            said.update(floor=round(float(floor), 4), tilt=[round(float(east), 4), round(float(north), 4)])
        if rid in letters:
            said["letters"] = letters[rid]
        if rid in reg and rid in game["core_box"]:
            said["core"] = [int(c) for c in game["core_box"][rid]]
            if game["klass"][rid] != "water":
                said["plate"] = moved_plate(rid, said["core"], game, res["win"], mates, index_of, box)
        out.append([rid, said])
    return out


def record_of(res, label, box, sea, sea_per):
    """All a result says to the documents. `label` its water as laid (its own cells, off the sea); `sea` the sea's mask, `sea_per` its texels a cell."""
    water = res["game"]["water"]
    return plain({"reaches": _reaches(res, label, box, sea, sea_per), "steps": laid_steps(res), "rooms": _rooms(res, box), "rocks": list(res["game"]["rock_foot"]),
                  "banks": bank_records(res["game"], water["_cut_banks"], water["_bars"], (res["win"][0], res["win"][2]), box)})


def add_reaches(water, record):
    """A record's reaches put into water.json's document: their ids, which are the sea's, the rooms they hold. Returns the reaches before them."""
    base, reaches, rooms = len(water["reaches"]), water["reaches"], water["rooms"]
    sea_was = {}
    for row in record["reaches"]:
        for rid in row["reach"].get("rooms") or ():
            number = rooms.get(rid, 0)
            if 0 < number <= base and reaches[number - 1].get("sea"):
                sea_was[rid] = reaches[number - 1]["level"]
    for number, row in enumerate(record["reaches"], base + 1):
        reach = dict(row["reach"])
        reach["id"] = number
        reach.update(sea_mark(reach, sea_was))
        reach["points"] = row["points"]
        reach["bbox"] = row["bbox"]
        reaches.append(reach)
        for rid, _east, _north, by_the_sea in row["rooms"]:
            if not (by_the_sea and rid in rooms):
                rooms[rid] = number
    return base


def _set_sides(entry, sides):
    before = entry["sides"]
    for at, (letter, walks) in sides.items():
        was = side_record.letter(entry, at)
        if was in ("C", "T") and RANK[letter] < RANK[was] and not walks:
            continue
        side_record.set_letter(entry, at, letter)
    return entry["sides"] != before


def lay_record(record, heights, surface, water):
    """One record laid on the documents, in place. Returns the report's counts of it."""
    plates = surface["plates"]
    base = add_reaches(water, record)
    for step in record["steps"]:
        water["steps"].append(dict(step, upper=base + step["upper"], lower=base + step["lower"]))
    counts = {"floors": 0, "sides_changed": 0, "cores": 0, "reaches_added": len(record["reaches"]), "steps_added": len(record["steps"])}
    for rid, said in record["rooms"]:
        plate = plates.get(rid)
        if "deck" in said:
            heights["fixed"].setdefault(rid, {"kind": "bridge"})["floor"] = said["deck"]
            if plate is not None:
                plate["f"] = said["deck"]
            continue
        entry = heights["rooms"].get(rid)
        if entry is None:
            continue
        if "floor" in said:
            entry["floor"] = said["floor"]
            counts["floors"] += 1
            if plate is not None:
                plate["f"], plate["tilt"] = said["floor"], said["tilt"]
        if "letters" in said and "sides" in entry:
            counts["sides_changed"] += _set_sides(entry, said["letters"])
        if "core" in said and "core" in entry:
            (b0, b1, b2, b3), (c0, c1, c2, c3) = land_samples.block_of(entry), said["core"]
            entry["core"] = said["core"]
            entry["inset"] = [max(int(c2 - b2), 0), max(int(b1 - c1), 0), max(int(b3 - c3), 0), max(int(c0 - b0), 0)]
            counts["cores"] += 1
            if plate is not None and "plate" in said and "water" not in plate:
                plate.update(said["plate"])
    for rid in record["rocks"]:
        if rid in plates:
            plates[rid]["class"] = "rock"
    if record["banks"]:
        surface.setdefault("borders", {}).setdefault("banks", {}).update(record["banks"])
    return counts


def try_record(record, heights, surface, water):
    """A record laid on copies of the entries it names, so that one the documents cannot take fails its tile, before its land is laid."""
    rooms = [rid for rid, _said in record["rooms"]]

    def some(entries, names):
        return {rid: plain(entries[rid]) for rid in names if rid in entries}
    lay_record(record, {"rooms": some(heights["rooms"], rooms), "fixed": some(heights["fixed"], rooms)},
               {"plates": some(surface["plates"], rooms + record["rocks"]), **({"borders": {}} if "borders" in surface else {})},
               {"reaches": list(water["reaches"]), "rooms": dict(water["rooms"]), "steps": []})


def fold(records, cores, shape, heights, surface, water):
    """The documents after the tiles, in place: the surface's steps that touch a laid tile's own cells (`cores`, points) go, then each of `records` in
    order. Returns [the counts of each]."""
    laid = np.zeros((-(-shape[0] // FINE), -(-shape[1] // FINE)), bool)
    for j0, j1, i0, i1 in cores:
        laid[j0 // FINE:j1 // FINE, i0 // FINE:i1 // FINE] = True

    def held(point):
        row, column = int(point[1]) // FINE, int(point[0]) // FINE
        return 0 <= row < laid.shape[0] and 0 <= column < laid.shape[1] and bool(laid[row, column])
    water["steps"] = [step for step in water["steps"] if not any(held(q) for q in step.get("lip", []) + step.get("foot", []))]
    return [lay_record(record, heights, surface, water) for record in records]
