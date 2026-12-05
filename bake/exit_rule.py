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

A rule of the two faces of one side (which face's door makes the side a door, FIX.928) belongs beside these, here and in ExitRule.
"""
from __future__ import annotations

NO_EXIT = "NO_EXIT"       # MMapper's inverted EXIT: the one flag that says "no exit"
NO_MATCH = "NO_MATCH"     # MMapper's mismatch hint: the way is not in MUME's exits line; still an exit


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
