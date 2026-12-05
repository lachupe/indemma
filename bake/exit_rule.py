"""What an exit of the map is, for the bake: the mirror of ExitRule (src/shared/map/exit_rule.gd), the one owner (FIX.925, ADR 0212).

The map's <exit> rows are read raw (bake/mapxml.py: flags as MMapper writes them, no synthetic EXIT). Every reader in bake/ and tools/
asks this module whether a row is an exit and which rooms it leads to, never a flag literal of its own (docs/contracts/facts.json
`exit.is_exit` forbids one). tests/test_exit_rule.py and tests/exit_rule_smoke.gd hold both languages to the same made-up map,
tests/fixtures/parity/exit_rule.xml, one exit for each flag MMapper writes.

- An exit is every <exit> MMapper does not flag NO_EXIT (MMapper keeps EXIT inverted, as NO_EXIT: tools/mm2_xml.py).
- NO_MATCH is an exit like any other: MMapper sets it when MUME's exits line did not list a way it has mapped (a dark room, a stale
  exit, a way MUME keeps quiet: MMapper pathmachine.cpp), a mismatch hint, not "no exit" and not "concealed" (the exits audit's F3,
  Fable's review 2026-12-05). `unlisted()` names the hint for the rules that read it (a door hidden from one face).
- The rooms an exit leads to are its <to> rooms that are rooms of the map, in the file's order.

- A door is a rule of the two faces of one side (FIX.928, the user 2026-12-05: "This does not exits, unless a oneway, really"):
  `door_face()` the one answer to "is this face's way a door". A way with a way back (two-way) is a door only where both faces flag
  DOOR; a way with none (one-way, a door to no room of the map) takes its door from its own face. bake/mapxml.py read_map() takes the
  door off a face that is none (finish_doors()), as MapCatalogue does; readers of the raw rows ask door_faces(). The way back is today's pairing:
  a room it leads to whose exit the opposite way leads here (FIX.926 will pair on the target the step takes).
"""
from __future__ import annotations

from bake import vocab

NO_EXIT = "NO_EXIT"       # MMapper's inverted EXIT: the one flag that says "no exit"
NO_MATCH = "NO_MATCH"     # MMapper's mismatch hint: the way is not in MUME's exits line; still an exit
DOOR = "DOOR"             # MMapper's door flag of an exit: a door on that face, which door_face() weighs against the way back
BACK = vocab.opposite(6)     # the six ways' opposites (data/vocab/directions.json)


def is_exit(flags) -> bool:
    """Whether an exit row with these raw flags (any iterable of MMapper's exit flag words) is an exit."""
    return NO_EXIT not in (flags or ())


def unlisted(flags) -> bool:
    """Whether MUME's exits line leaves this exit out (MMapper's NO_MATCH): a hint, the exit stays an exit."""
    return NO_MATCH in (flags or ())


def targets(flags, to, rooms=None) -> list:
    """The rooms an exit row leads to: none for no exit, else its <to> texts in order, only those in `rooms` (a container of the
    map's room ids) where it is given."""
    if not is_exit(flags):
        return []
    return [t for t in to or () if rooms is None or t in rooms]


def far(exits_of, rid, direction) -> str:
    """The one room room `rid`'s exit `direction` leads to (ExitRule.far()): of its targets, the first whose exit the opposite way leads back
    to `rid`, else the first; "" for none. `exits_of` as door_face() reads it (FIX.926: 6919 up -> [6923, 119854] pairs with 119854)."""
    rows = [row for row in exits_of.get(rid) or () if row[0] == direction]
    if not rows:
        return ""
    found = targets(rows[0][2], rows[0][1], exits_of)
    back = BACK.get(direction)
    if len(found) > 1 and back is not None:
        for target in found:
            for way in exits_of.get(target) or ():
                if way[0] == back and rid in targets(way[2], way[1], exits_of):
                    return target
    return found[0] if found else ""


def side_door(near_flags, near_leads, far_flags, far_leads) -> bool:
    """Whether a side is a door from its two faces: two-way (both lead to the other room) both flag DOOR; one-way the face that leads."""
    if near_leads and far_leads:
        return DOOR in (near_flags or ()) and DOOR in (far_flags or ())
    if near_leads:
        return DOOR in (near_flags or ())
    return bool(far_leads) and DOOR in (far_flags or ())


def door_face(exits_of, rid, direction, kept=frozenset()) -> bool:
    """Whether room `rid`'s exit `direction` is a door (side_door()): its own face flags DOOR and every way back (an exit the opposite
    way of a room it leads to, leading here) flags DOOR too; with no way back its own DOOR. `exits_of` {room id: [(direction, [to],
    [raw flags], ...)]} (bake/mapxml.py read_map()'s `exits`; door_faces() for a whole map). `kept` {(room id, direction)}: faces the
    corrections table keeps as doors whatever the way back says (`door_kept`, corrections(); FIX.927: the Thorny Brush)."""
    rows = [row for row in exits_of.get(rid) or () if row[0] == direction]
    if not rows or not is_exit(rows[0][2]) or DOOR not in (rows[0][2] or ()):
        return False
    if (rid, direction) in kept:
        return True
    own = rows[0]
    back = BACK.get(direction)
    if back is None:
        return True
    for target in targets(own[2], own[1], exits_of):
        for way in exits_of.get(target) or ():
            if way[0] == back and is_exit(way[2]) and rid in (way[1] or ()) and not side_door(own[2], True, way[2], True):
                return False
    return True


def door_faces(exits_of, kept=frozenset()) -> set:
    """{(room id, direction)} of every exit of the map that is a door (door_face())."""
    return {(rid, row[0]) for rid, rows in exits_of.items() for row in rows or ()
            if DOOR in (row[2] or ()) and door_face(exits_of, rid, row[0], kept)}


def finish_doors(exits_of, kept=frozenset()) -> dict:
    """`exits_of` with the door taken off every exit door_face() calls none: DOOR out of its flags, its door flags (a fourth item) emptied.
    A new dict of new rows (tuples stay tuples, lists lists); the rows that keep their door are the same objects."""
    doors = door_faces(exits_of, kept)
    out = {}
    for rid, rows in exits_of.items():
        kept = []
        for row in rows or ():
            if DOOR in (row[2] or ()) and (rid, row[0]) not in doors:
                rest = [type(row[3])()] + list(row[4:]) if len(row) > 3 else []
                row = type(row)([row[0], row[1], type(row[2])(f for f in row[2] if f != DOOR)] + rest)
            kept.append(row)
        out[rid] = kept
    return out


# --- FIX.927: the corrections of the map's own exits (data/overlays/exit_corrections.json; ADR 0256: an input as text in git) ---------

CORRECTIONS = "data/overlays/exit_corrections.json"
DO = ("drop", "transfer", "door_kept")


def read_corrections(root=None) -> list:
    """The rows of the corrections table (CORRECTIONS under `root`, the repository by default); [] where there is none."""
    import json
    import os
    root = root or os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    path = os.path.join(root, CORRECTIONS)
    if not os.path.exists(path):
        return []
    with open(path, encoding="utf-8") as handle:
        return list(json.load(handle).get("rows") or [])


def corrections(rows, exits_of, room_of) -> tuple:
    """What the corrections table does on this map (ExitRule.correct()'s mirror): ({(room id, direction): do}, [report]). `room_of`
    maps a RoomKey to this map's room id, or None where it names no room here (a row of another map: passed over). A row is applied
    only where its exit is there and is as `expect` says (its `to` as RoomKeys, its `flags` as written, in any order); else it is
    reported and not applied. `exits_of` {room id: [(direction, [to], [raw flags], ...)]}, the raw rows."""
    actions, reports = {}, []
    for row in rows:
        rid = room_of(str(row.get("room", "")))
        if rid is None:
            continue
        direction, do = str(row.get("dir", "")), str(row.get("do", ""))
        if do not in DO:
            reports.append("%s %s: `do` %r is none of %s" % (row.get("room"), direction, do, DO))
            continue
        found = [r for r in exits_of.get(rid) or () if r[0] == direction]
        if not found:
            reports.append("%s %s: the map has no such exit (the row expects one)" % (row.get("room"), direction))
            continue
        expect = row.get("expect") or {}
        if "flags" in expect and sorted(expect["flags"]) != sorted(found[0][2] or ()):
            reports.append("%s %s: flags %s, the row expects %s" % (row.get("room"), direction, sorted(found[0][2] or ()), sorted(expect["flags"])))
            continue
        if "to" in expect and [room_of(str(k)) for k in expect["to"]] != [str(t) for t in found[0][1] or ()]:
            reports.append("%s %s: leads to %s, the row expects %s" % (row.get("room"), direction, list(found[0][1] or ()), expect["to"]))
            continue
        actions[(rid, direction)] = do
    return actions, reports


def corrected(exits_of, actions) -> tuple:
    """(`exits_of` without the exits `actions` drops or makes transfers, {room id: [the transfer rows]}, {(room id, direction)} the
    faces kept as doors): a new dict; rooms with nothing to change keep their lists."""
    out, transfers = {}, {}
    for rid, rows in exits_of.items():
        if not any((rid, r[0]) in actions and actions[(rid, r[0])] != "door_kept" for r in rows or ()):
            out[rid] = rows
            continue
        out[rid] = [r for r in rows if actions.get((rid, r[0])) not in ("drop", "transfer")]
        moved = [r for r in rows if actions.get((rid, r[0])) == "transfer"]
        if moved:
            transfers[rid] = moved
    kept = frozenset(face for face, do in actions.items() if do == "door_kept")
    return out, transfers, kept

