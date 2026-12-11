"""The spaces stage of the layout (LayoutSpaces.apply_spaces): every space the hand or the rules name resolved, the rules' giving way to
the hand's, the groups set apart, the rest settled into which space holds each room, each with its front way and its frame on the grid."""
from __future__ import annotations

from bake.layout.frame_numbers import frame_numbers
from bake.layout.lay_out import lay_out_spaces
from bake.layout.space_give_way import give_way
from bake.layout.space_groups import settle_groups
from bake.layout.space_resolve import resolve_entry
from bake.layout.space_settle import settle


def candidates_of(state, section, derived):
    names = set(derived) | {str(key) for key, value in section.items() if isinstance(value, dict)}
    made = []
    for sid in sorted(names):
        hand = section.get(sid) if isinstance(section.get(sid), dict) else {}
        record = resolve_entry(state, sid, hand, derived.get(sid, {}))
        if record:
            made.append(record)
    return give_way(state, made)


def settle_spaces(state, section, derived):
    candidates = candidates_of(state, section, derived)
    groups = [record for record in candidates if str(record["entry"].get("display", "")) == "group"]
    spaces, holder = settle(state, [record for record in candidates if str(record["entry"].get("display", "")) != "group"])
    for record in spaces:
        state.spaces[record["id"]] = record
        state.front_ways[record["id"]] = record["front"]
        record["frame"] = frame_numbers(state, record)
    settle_groups(state, groups, holder)
    return holder


def apply_spaces(state, section, derived):
    holder = settle_spaces(state, section, derived)
    lay_out_spaces(state)
    return holder
