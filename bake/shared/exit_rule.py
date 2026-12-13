"""What an exit of the map is, for the bake: the mirror of ExitRule (src/shared/map/exit_rule.gd), the one owner (FIX.925, ADR 0212).

The map's <exit> rows are read raw (bake/shared/mapxml.py: flags as MMapper writes them, no synthetic EXIT). Every reader in bake/ and tools/
asks this module whether a row is an exit and which rooms it leads to, never a flag literal of its own (docs/contracts/facts.json
`exit.is_exit` forbids one). tests/test_exit_rule.py and tests/exit_rule_smoke.gd hold both languages to the same made-up map,
tests/fixtures/parity/exit_rule/ (a map seed), one exit for each flag MMapper writes.

- An exit is every <exit> MMapper does not flag NO_EXIT (MMapper keeps EXIT inverted, as NO_EXIT: tools/mm2_xml.py).
- NO_MATCH is an exit like any other: MMapper sets it when MUME's exits line did not list a way it has mapped (a dark room, a stale
  exit, a way MUME keeps quiet: MMapper pathmachine.cpp), a mismatch hint, not "no exit" and not "concealed" (the exits audit's F3,
  Fable's review 2026-12-05). `unlisted()` names the hint for the rules that read it (a door hidden from one face).
- The rooms an exit leads to are its <to> rooms that are rooms of the map, in the file's order.

A rule of the two faces of one side (which face's door makes the side a door, FIX.928) belongs beside these, here and in ExitRule.
"""
from __future__ import annotations

from bake.shared import vocab

EXIT = "EXIT"
NO_EXIT = "NO_EXIT"
NO_MATCH = "NO_MATCH"
BACK = vocab.opposite(6)


def is_exit(flags) -> bool:
    """Whether an exit row with these raw flags (any iterable of MMapper's exit flag words) is an exit."""
    return NO_EXIT not in (flags or ())


def finish_flags(flags) -> list:
    """The flags of an exit row as the map catalogue holds them (ExitRule.finish_flags()): EXIT added to an exit, NO_EXIT dropped."""
    return list(flags) + [EXIT] if is_exit(flags) else [f for f in flags if f != NO_EXIT]


def exit_of(entry) -> bool:
    return EXIT in ((entry or {}).get("flags") or ())


def of_room(rooms, rid, direction) -> list:
    entry = (rooms[rid].get("exits") or {}).get(direction) or {}
    if not exit_of(entry):
        return []
    return [str(t) for t in entry.get("outgoing") or () if str(t) in rooms]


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


def walk_kind(flags, targets, deathtrap):
    """What an exit is: None (no way: NO_EXIT, no target), "death" (into a deathtrap: never a walk, whatever its flags), "climb"
    (CLIMB), else "walk". `deathtrap(id)` says whether a target is one."""
    flags = [f for f in (flags or ()) if f]
    if not is_exit(flags) or not targets or str(targets[0]) == "-1":
        return None
    if any(deathtrap(str(t)) for t in targets):
        return "death"
    return "climb" if "CLIMB" in flags else "walk"


def exit_of(entry) -> bool:
    """Whether an exit as the map catalogue holds it (finished flags, ExitRule.exit_of()) is an exit."""
    return EXIT in entry.get("flags", ())


def of_room(rooms, rid, direction) -> list:
    """The rooms room `rid`'s exit `direction` leads to, over the map catalogue's rooms (ExitRule.of_room()): none for no exit, else its
    outgoing rooms that are rooms of the map, in order."""
    entry = rooms[rid].get("exits", {}).get(direction)
    if not entry or EXIT not in entry.get("flags", ()):
        return []
    return [str(t) for t in entry.get("outgoing", ()) if str(t) in rooms]
