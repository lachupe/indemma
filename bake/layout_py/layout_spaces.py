from __future__ import annotations

import sys
import time

from bake.layout_py import layout_land, layout_placement, map_layout, rule_views, space_entries, space_schema
from bake.layout_py.map_layout import WORLD, put
from bake.room_rules.room_facts.death_kind import death_kind

GROUND_CHOICE = "GroundChoice"


class NoGroundChoice(TypeError):
    pass


def mark_falls(layout):
    layout.falls.clear()
    for rid in layout.rooms:
        if map_layout.deathtrap(layout, rid) and death_kind(map_layout.death_words(layout, rid)) == "fall":
            layout.falls[rid] = True


def _by_size(record):
    return len(record["claimed"]), str(record["id"])


def settle_spaces(layout, section, rules=None, positions=None):
    started = time.perf_counter()
    if getattr(layout.ground, "cls", None) != GROUND_CHOICE:
        raise NoGroundChoice("the layout's ground is not a GroundChoice (GroundChoice.of() makes it before the spaces)")
    positions = {} if positions is None else positions
    mark_falls(layout)
    map_layout.reset_frames(layout.frames)
    map_layout.reset_rects(layout.rects)
    map_layout.reset_lifts(layout.lifted)
    map_layout.reset_places(layout.places, positions)
    map_layout.reset_claims(layout.claimed)
    map_layout.reset_doors(layout.doors)
    layout.land.under.clear()
    layout.frames.order.clear()
    layout_land.clear_elevation(layout)
    map_layout.index_world_without(layout, {})
    layout.warnings.clear()
    layout.superseded.clear()
    layout.rejected.clear()
    layout.in_world.clear()
    put(layout, "version", layout.version + 1)
    put(layout, "derived", {})
    put(layout, "rules_census", {})
    put(layout, "rules_dropped", [])
    put(layout, "rules_source", "")
    if rules is not None:
        put(layout, "derived", space_entries.rules_entries(rules.entries))
        put(layout, "rules_census", rules.census)
        put(layout, "rules_dropped", rules.dropped)
        put(layout, "rules_source", rules.source)
    names = {}
    for rid in layout.derived:
        names[str(rid)] = True
    for key, value in section.items():
        if isinstance(value, dict):
            names[str(key)] = True
    candidates = []
    for key in sorted(names):
        rid = str(key)
        hand = section.get(rid, {})
        hand = hand if isinstance(hand, dict) else {}
        record = space_entries.resolve_entry(layout, rid, hand, layout.derived.get(rid, {}))
        if record:
            candidates.append(record)
    candidates = space_entries.give_way(layout, candidates)
    groups = [record for record in candidates if str(record["entry"].get("display", "")) == "group"]
    for record in groups:
        candidates.remove(record)
    resolved_ms = (time.perf_counter() - started) * 1000.0
    candidates.sort(key=_by_size)
    holder = {}
    for _attempt in range(len(candidates) + 1):
        holder.clear()
        by_id = {}
        for record in candidates:
            by_id[record["id"]] = record
            own = []
            for room in record["claimed"]:
                if room not in holder:
                    holder[room] = record["id"]
                    own.append(room)
            record["members"] = own
        dropped = []
        unsettled = {}
        for record in candidates:
            if not space_entries.settle_front(layout, record, holder):
                dropped.append(record)
                unsettled[record["id"]] = True
        for record in candidates:
            record["parent"] = space_entries.parent_of(layout, record, holder, by_id)
        for record in candidates:
            if record["id"] in unsettled:
                continue
            seen = {record["id"]: True}
            up = record["parent"]
            circular = False
            while up != WORLD:
                if up in seen:
                    circular = True
                    break
                seen[up] = True
                up = str(by_id.get(up, {}).get("parent", WORLD))
            if circular:
                layout.warnings.append("Space %s is entered from inside itself" % record["id"])
                dropped.append(record)
        for record in candidates:
            if record["id"] not in unsettled and not any(record is gone for gone in dropped) \
                    and layout_placement.stands_in_world(layout, record, holder):
                dropped.append(record)
                layout.in_world.append(record["id"])
        if not dropped:
            break
        for record in dropped:
            candidates.remove(record)
    for record in candidates:
        layout.frames.spaces[record["id"]] = record
        layout.doors.front_ways[record["id"]] = record["front"]
        record["frame"] = layout_placement.frame_numbers(layout, record)
    settle_groups(layout, groups, holder)
    settled_ms = (time.perf_counter() - started) * 1000.0
    return {"holder": holder, "groups": groups, "started": started, "resolved_ms": resolved_ms, "settled_ms": settled_ms}


def settle_groups(layout, groups, holder):
    groups.sort(key=_by_size)
    for record in groups:
        stored = record.get("entry", {}).get("parent")
        parent = str(stored) if isinstance(stored, str) else holder.get(space_schema.front_into(record), WORLD)
        members = []
        names = {}
        for room in record["claimed"]:
            if holder.get(room, WORLD) == parent and room not in layout.frames.group_of:
                members.append(room)
                name = str(layout.rooms[room].get("name", ""))
                names[name] = names.get(name, 0) + 1
        if not members:
            layout.warnings.append("Group %s: every room it names is another group's or another space's" % record["id"])
            continue
        record["members"] = members
        record["parent"] = parent
        record["display"] = "group"
        record["display_by"] = "hand"
        record["name"] = str(record["entry"].get("name", layout_placement.most_common(names)))
        layout.frames.groups[record["id"]] = record
        for room in members:
            layout.frames.group_of[room] = record["id"]


def lay_out_spaces(layout, holder, rules, settled, overlay, space_types=None):
    from bake.layout_py import room_words_size, storey_rule
    started = settled["started"]
    if not layout.frames.spaces:
        _place_rooms(layout, rules)
        put(layout, "surface_version", layout.surface_version + 1)
        if rules is not None:
            storey_rule.settle(layout)
            room_words_size.apply(layout, world=True)
        put(layout, "apply_ms", {"resolve": round(settled["resolved_ms"], 1), "total": round(settled["settled_ms"], 1)})
        return
    map_layout.index_world_without(layout, holder)
    for rid, record in layout.frames.spaces.items():
        layout_placement.lay_out(layout, record)
        for room in record["members"]:
            layout.frames.frame_of[room] = rid
    grown = _place_rooms(layout, rules)
    laid_ms = (time.perf_counter() - started) * 1000.0
    put(layout, "surface_version", layout.surface_version + 1)
    layout_placement.place_spaces(layout, space_types, rule_views.Reads(map_layout.catalogue(layout), overlay, layout).sky, grown)
    if rules is not None:
        storey_rule.settle(layout)
        room_words_size.apply(layout, world=True)
    total_ms = (time.perf_counter() - started) * 1000.0
    put(layout, "apply_ms", {"resolve": round(settled["resolved_ms"], 1), "settle": round(settled["settled_ms"] - settled["resolved_ms"], 1),
                             "lay_out": round(laid_ms - settled["settled_ms"], 1), "place": round(total_ms - laid_ms, 1),
                             "total": round(total_ms, 1)})


def _place_rooms(layout, rules):
    from bake.layout_py import layout_land, room_positions, room_words_size, space_nesting
    room_positions.place_by_hand(layout)
    if rules is not None:
        room_positions.place_detached(layout)
    room_positions.apply_world_sizes(layout)
    layout_land.place_under_bridges(layout)
    grown = room_words_size.apply(layout, world=False)
    space_nesting.warn_shared_cells(layout, WORLD, map_layout.index_of(layout, WORLD))
    return grown


RUN_TO_RUN = ("layout._catalogue_ref", "layout.apply_ms", "catalogue.load_ms", "rules.elapsed_ms", "overlay._resolved_for",
              "overlay._map_facts_stamp", "overlay.sources", "overlay.provenance_paths")


def main(argv=None):
    import argparse
    import os
    from bake.layout_py import boundary_dump, exact_compare
    parser = argparse.ArgumentParser(description="Layer 4 of the layout (FEAT.599) from its boundary dump, compared with the next one: "
                                                 "4a settles the spaces (B3 -> B4a), 4b lays them out and places them (B4a -> B4).")
    parser.add_argument("dumps", help="the folder of the layout boundary dumps (FEAT.599, made by the Godot layout before 3l left it)")
    parser.add_argument("--layer", choices=("4a", "4b"), default="4a")
    parser.add_argument("--limit", type=int, default=40)
    a = parser.parse_args(argv)
    began = time.perf_counter()
    start = boundary_dump.load(boundary_dump.path_of(a.dumps, "B3" if a.layer == "4a" else "B4a"))
    loaded = time.perf_counter()
    layout = start.layout
    put(layout, "_catalogue_ref", start.catalogue)
    if a.layer == "4a":
        settled = settle_spaces(layout, start.extra["spaces"], start.rules, start.extra["positions"])
        extra, against, ignore = {"holder": settled["holder"], "groups": settled["groups"]}, "B4a", ("layout._catalogue_ref",)
    else:
        lay_out_spaces(layout, start.extra["holder"], start.rules, {"started": loaded, "resolved_ms": 0.0, "settled_ms": 0.0}, start.overlay)
        extra, against, ignore = {}, "B4", RUN_TO_RUN
    ran = time.perf_counter()
    state = {"layout": layout, "catalogue": start.catalogue, "overlay": start.overlay, "rules": start.rules, "extra": extra}
    report = exact_compare.compare(against, state, boundary_dump.path_of(a.dumps, against), ignore=ignore, limit=a.limit)
    print(report)
    print("load %.1f s, layer %s %.1f s, compare %.1f s (%s)" % (loaded - began, a.layer, ran - loaded, time.perf_counter() - ran,
                                                             os.path.basename(a.dumps)))
    return 0 if report.same else 1


if __name__ == "__main__":
    sys.exit(main())
