#!/usr/bin/env python3
# ticket: FIX.656
"""The cave owner census (block B2, 2026-11-28; FIX.656, MAPEDIT.1207, 1252, 1264, 1289, 1294): who draws a room of a cave place, the
shell's rock or a people's wall kit, and where that choice shows the void. Read-only; it changes nothing.

Who draws a room is bake/cave_shell/rooms.py frame_rooms() (owner_of() per room, then a built room holding a cave room's spot,
hold_with_the_hall() and the undrawn falls): the one rule the shell (rooms.load()) and the frame's land (bake/frame_land.py shelled())
read. This census calls that function itself on every frame the shell draws (bake/cave_shell/step.py wave_frames()) from the bake's own
edge table and the map, and never decides an owner of its own. A "shell place" is such a frame with at least one shell room.

Classes (a room once a class; every list names the room, its kit and its frame):

  ruined_gaps_void      a built room of a shell place wearing a RUINED kit (bake/side_kits.py RUINED_KITS: its walls are broken runs, gaps
                        by design) with a kit side that faces no room of its place and no shell rock: level sight lines out of the room
                        through that side (EYES over its floor, REACH units past it) meet no front of the shipped cave_shell.bin's rock
                        and the shell's plan does not close it (rooms.closing_sides(): its face behind the ruin, in the file once baked).
                        Each void side has a gap kind (GAP_KINDS): `broken_wall` (the ruin's runs), `shaft` (an open shaft past it);
  ruined_way_gaps       the same through a side whose way the shell keeps open (a sloped way, a hidden or a far exit: `way`), list only;
  double_wall           a built room's kit side (no way) where a face of the shell's rock stands right behind a wall that already closes
                        it (a whole kit's wall, or the surround's kept rock): double_sides();
  cave_worded_built     a built, kitted room under the rock in a shell place whose NAME says cave (CAVE_WORDS) and whose name and words
                        name no builder (BUILDER_WORDS, DUG_WORDS): a burrow or a tunnel drawn as a people's room (MAPEDIT.1207); in a
                        cave place (rooms.cave_place()) the owner rule makes these rock, so what is left stands in people's halls (Moria);
  builder_worded_built  the same rooms whose name or words DO name a builder: kept built (the good ones, 34294 A Marble Tunnel), split by
                        tier: `masonry` (a builder's word: marble, brick, dwarven, hall, lined ...) and `dug` (only hand-cut rock: hewn,
                        carved, mine ...);
  cave_words_rock       a room the cave-words rule of a cave place turns to rock (frame_rooms() against frame_rooms(cave_words=False));
  indoors_cave_named    a built room MUME calls INDOORS under the rock whose name says cave (Moria's 37370 A Freezing Cave): list only,
                        the user's call;
  windowed_underground  a built room under the rock whose kit still lays a wall panel with a window there after the side bake's own rule
                        (bake/side_kits.py solid_under_rock(): windowed_under_rock());
  land_shell_disagree   a room the shell (frame_rooms() with each room's name and words, as rooms.load() gives) and the frame's land
                        (frame_land.shelled(), its words by frame_land.said_of()) own differently.

Counted apart: undrawn falls (a DEATHTRAP fall room, built by frame_rooms() so nobody draws it) and kitless built rooms (no kit: not a kit
room, the sides' courses draw them).

Word lists: the owner rule's own (bake/cave_shell/rooms.py CAVE_WORDS, BUILDER_WORDS, HAND_CUT_WORDS).

--what-if counts the cave-words rule EVERYWHERE (what_if_counts(): not only in a cave place), the user's open question on Moria's plain
Passage and Tunnel rooms: frame_rooms() again with owner_of() given `in_cave_place` for every room.

    python3 tools/cave_owner_census.py [--frame=NAME ...] [--room=ID ...] [--what-if] [--json]
"""
from __future__ import annotations

import argparse
import collections
import json
import os
import sys
import time

TOOLS = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(TOOLS))   # the project, for the package bake
sys.path.insert(0, TOOLS)
from bake.paths import ROOT  # noqa: E402
from bake.cave_shell import rooms as R  # noqa: E402

CLASSES = ("ruined_gaps_void", "ruined_way_gaps", "double_wall", "cave_worded_built", "builder_worded_built", "cave_words_rock",
           "indoors_cave_named", "windowed_underground", "land_shell_disagree")
CAVE_WORDS, BUILDER_WORDS, DUG_WORDS = R.CAVE_WORDS, R.BUILDER_WORDS, R.HAND_CUT_WORDS     # the owner rule's own words (rooms.py)
UNDER_TERRAINS = R.CAVE_TERRAINS
SIDES = R.SIDES
STEP = {"west": (-1.0, 0.0), "north": (0.0, 1.0), "east": (1.0, 0.0), "south": (0.0, -1.0)}
EYES = (0.6, 1.6, 2.6)      # units over the floor of the level sight lines out through a side
BACK = 1.0                  # units inside the room they start
REACH = 6.0                 # units past the side they end
DOUBLE_REACH = 1.0          # units past a side within which a face of the shell's rock stands right behind the kit's wall (double_wall)
SAMPLES = 4                 # sight positions along a side
VOID_SHARE = 0.5            # share of a side's lines into the void, at least, for the side to count
GAP_KINDS = ("broken_wall", "way", "shaft")   # what a void side's gap is: the ruined kit's broken runs; a way the shell keeps open (a sloped
                                              # way, a hidden or a far exit: never closed, rooms.closing_sides()); an open shaft beside it


# --- the classing rules (pure: tests/test_cave_owner_census.py) -----------------------------------------------------------------------

def words_of(name: str, desc: str) -> dict:
    """What a room's name and words say: its cave word (name only), its builder and hand-cut words (name or words)."""
    text = "%s . %s" % (name or "", desc or "")
    return {"cave": [m.lower() for m in CAVE_WORDS.findall(name or "")],
            "builder": sorted({m.lower() for m in BUILDER_WORDS.findall(text)}),
            "dug": sorted({m.lower() for m in DUG_WORDS.findall(text)})}


def word_class(name: str, desc: str) -> str:
    """"cave" (a cave word in the name, no builder or hand-cut word anywhere), "masonry", "dug" (a cave name whose words name a builder,
    or only hand-cut rock), "" (no cave word in the name)."""
    said = words_of(name, desc)
    if not said["cave"]:
        return ""
    if said["builder"]:
        return "masonry"
    return "dug" if said["dug"] else "cave"


def room_classes(owner: str, kit: str, sky: str, terrain: str, name: str, desc: str, void_sides=(), ruined=frozenset(), windowed=False) -> list:
    """The classes of one room of a shell place by its owner (frame_rooms()'s), kit, sky, terrain, words, the kit sides that look into the
    void (sides_into_void(): {side: gap kind}, or a list of broken-wall sides), `ruined` the ruined kits and `windowed` whether its kit lays a
    window panel under the rock (windowed_under_rock())."""
    if owner != "built" or not kit:
        return []
    kinds = void_sides if isinstance(void_sides, dict) else {s: "broken_wall" for s in void_sides}
    out = []
    if kit in ruined and any(k != "way" for k in kinds.values()):
        out.append("ruined_gaps_void")
    if kit in ruined and "way" in kinds.values():
        out.append("ruined_way_gaps")
    if sky == "underground" and terrain in UNDER_TERRAINS:
        kind = word_class(name, desc)
        if kind == "cave":
            out.append("cave_worded_built")
        elif kind in ("masonry", "dug"):
            out.append("builder_worded_built")
        if terrain == "INDOORS" and kind:
            out.append("indoors_cave_named")
    if sky == "underground" and windowed:
        out.append("windowed_underground")
    return out


def windowed_under_rock(row) -> bool:
    """Whether kit `row` (the edge file's kit_table row) lays a panel with a window on a face under the rock: any of its wall files, after
    the side bake's own rule (bake/side_kits.py solid_under_rock())."""
    from bake import side_kits
    files = row.get("files") or {}
    wanted = [files.get(p) for p in ("wall", "wall_half", "wall_detail")] + list((row.get("variants") or {}).get("wall_detail") or [])
    return any(side_kits.solid_under_rock(row, f, True) in side_kits.WINDOW_PANELS for f in wanted if f)


# --- reading the bake's files --------------------------------------------------------------------------------------------------------

def way_kinds(table, rows, rooms):
    """{room: {side: {kind}}} of the exits out of the frame's rooms on their four sides (not up or down): "level" a way the kit's doorway or
    the shell's opening takes, "climb" a sloped way (a climb, or a room on another storey), "hidden" a secret or hidden exit, "far" a far exit
    (the rooms share no side: rooms.runs_through()'s case)."""
    out = collections.defaultdict(lambda: collections.defaultdict(set))
    for e in table["edges"]:
        if e.get("passage") == "vertical":
            continue
        for s, o in (("a", "b"), ("b", "a")):
            k = e.get(s)
            if k not in rows or not e.get("exit_" + s) or e.get("dir_" + s) not in STEP:
                continue
            other = rooms.get(e.get(o))
            disc = e.get("discovery") or {}
            if disc.get("secret") or disc.get("hidden"):
                kind = "hidden"
            elif e.get("passage") == "climb" or (other is not None and other.storey != rooms[k].storey):
                kind = "climb"
            elif other is not None and not R.shared_side(rooms[k], other):
                kind = "far"
            else:
                kind = "level"
            out[k][e["dir_" + s]].add(kind)
    return out


room_across = R.room_across


def line_void(across, gives_way: bool, seen, closed=False) -> bool:
    """Whether a level sight line out through a ruined kit's gap looks into the void. `across`: the room past the side ("built": its kit
    closes it; "shell": a cave room of the shell, whose rock faces into that room only), None for none; `gives_way`: the surround draws no
    rock past the side (rooms.surround_gives_way()); `seen`: the first face of the shell's rock it meets (cave_shell_census.sight(): True its
    front, False its back, which is not drawn, None none); `closed`: the shell's plan closes the side there (rooms.closing_sides(): its face
    is in the shell file once baked). Only the shell's front closes it where the shell owns the rock past the side: beside a shell room, or
    where the surround gives way."""
    if across == "built" or closed:
        return False
    if across is None and not gives_way:
        return False
    return seen is not True


def side_points(room, side):
    """SAMPLES plan points (cells) along `side` of the room's rectangle."""
    out = []
    for i in range(SAMPLES):
        s = (i + 0.5) / SAMPLES
        if side in ("west", "east"):
            out.append((room.west if side == "west" else room.west + room.width, room.south + room.height * s))
        else:
            out.append((room.west + room.width * s, room.south if side == "south" else room.south + room.height))
    return out


def surround_gives_way(rows, shelled):
    """rooms.surround_gives_way(): the shell's own rule."""
    return R.surround_gives_way(rows, shelled)


def planned(closings):
    """(room, side, at) -> whether the shell's plan (rooms.closing_sides()) closes room's `side` at plan point `at` (cells)."""
    by = collections.defaultdict(list)
    for k, side, seg, _step in closings:
        by[(k, side)].append(seg)

    def closed(k, side, at):
        x, y = at[0] * R.CELL, at[1] * R.CELL
        for x0, y0, x1, y1 in by.get((k, side), ()):
            if side in ("west", "east") and min(y0, y1) - 1e-6 <= y <= max(y0, y1) + 1e-6 and abs(x - x0) < 1e-3:
                return True
            if side in ("north", "south") and min(x0, x1) - 1e-6 <= x <= max(x0, x1) + 1e-6 and abs(y - y0) < 1e-3:
                return True
        return False
    return closed


def sides_into_void(rooms, room, walls, ways, view, gives_way=lambda at: True, closed=lambda k, side, at: False, shaft=lambda at: False):
    """{side: gap kind} of the kit sides (wall letter "k") of a built room that look into the void: VOID_SHARE of the level sight lines out
    through it or more do (line_void(); `gives_way`: rooms.surround_gives_way(); `view`: a storey of cave_shell.bin, None where the shell drew
    none; `closed`: planned(); `shaft`: whether a plan point (cells) lies over an open shaft). `ways`: {side: {kind}} (way_kinds(); a set of
    sides: level ways): a side with only level ways is the doorway's, not checked; one with a sloped, hidden or far way is, its kind "way"."""
    from cave_shell_census import SEEN, sight
    if not isinstance(ways, dict):
        ways = {s: {"level"} for s in ways}
    out = {}
    for i, side in enumerate(SIDES):
        if i >= len(walls) or walls[i] != "k" or ways.get(side) and ways[side] <= {"level"}:
            continue
        lines = bad = shafts = 0
        dx, dy = STEP[side]
        for at in side_points(room, side):
            across = room_across(rooms, room, side, at)
            open_past = across is None and gives_way((at[0] + dx * R.SURROUND_FACE / 2, at[1] + dy * R.SURROUND_FACE / 2))
            sx, sy = at[0] * R.CELL, at[1] * R.CELL
            down = shaft((at[0] + dx * R.ACROSS, at[1] + dy * R.ACROSS))
            for eye in EYES:
                lines += 1
                seen = None
                if across == "shell" or open_past:
                    p0 = (sx - dx * BACK, room.floor + eye, -(sy - dy * BACK))
                    p1 = (sx + dx * REACH, room.floor + eye, -(sy + dy * REACH))
                    seen = sight(p0, p1, view, SEEN) if view is not None else None
                void = line_void(across, open_past, seen, closed(room.id, side, at))
                bad += void
                shafts += void and down
        if lines and bad >= VOID_SHARE * lines:
            out[side] = "way" if ways.get(side) else "shaft" if shafts * 2 >= bad else "broken_wall"
    return out


def double_sides(rooms, room, walls, ways, view, ruined, gives_way=lambda at: True, closed=lambda k, side, at: False):
    """The kit sides (no way) of a built room where a face of the shell's rock stands right behind (DOUBLE_REACH) a wall that already closes:
    a whole kit's wall, or a side where the surround keeps its rock (a second rock face). The shell's face is the shipped file's front (one
    level line at the middle eye) or the plan's closing face (planned()). VOID_SHARE of the points or more."""
    from cave_shell_census import SEEN, sight
    out = []
    for i, side in enumerate(SIDES):
        if i >= len(walls) or walls[i] != "k" or ways.get(side):
            continue
        dx, dy = STEP[side]
        pts = bad = 0
        for at in side_points(room, side):
            across = room_across(rooms, room, side, at)
            if across == "built":
                continue
            pts += 1
            open_past = across is None and gives_way((at[0] + dx * R.SURROUND_FACE / 2, at[1] + dy * R.SURROUND_FACE / 2))
            keeps = across is None and not open_past
            if not (keeps or room.kit not in ruined):
                continue
            face = closed(room.id, side, at)
            if not face and not keeps and view is not None:
                sx, sy, eye = at[0] * R.CELL, at[1] * R.CELL, EYES[1]
                p0 = (sx - dx * BACK, room.floor + eye, -(sy - dy * BACK))
                p1 = (sx + dx * DOUBLE_REACH, room.floor + eye, -(sy + dy * DOUBLE_REACH))
                face = sight(p0, p1, view, SEEN) is True
            bad += face
        if pts and bad >= VOID_SHARE * pts:
            out.append(side)
    return out


def undrawn_fall(said):
    from bake import falls
    return "DEATHTRAP" in str(said.get("loadflags", "")) and falls.is_fall(said.get("name", ""), said.get("desc", ""))


def census(frames=None, edges_path=None, map_path=None, what_if=False, say=None):
    """{"frames", "rooms", "counts", "kits", "rows", "apart", "gaps", "what_if"} over every shell place (or `frames`)."""
    from bake.cave_shell import step
    from bake import frame_land, side_kits
    from cave_shell_census import ShellFile
    edges_path = edges_path or os.path.join(ROOT, "data", "world", "edges.json.gz")
    table, names = R.sources(edges_path, map_path or R.default_map())
    with open(os.path.join(ROOT, "data", "cave_shell_pilot.json")) as handle:
        pilot = json.load(handle)
    ruined = frozenset(side_kits.RUINED_KITS.values())
    kit_table = table.get("kit_table") or {}
    windowed = {kit for kit, row in kit_table.items() if windowed_under_rock(row)}
    shell_bin = os.path.join(os.path.dirname(edges_path), "cave_shell.bin")
    shell = ShellFile(shell_bin) if os.path.exists(shell_bin) else None
    waves = step.wave_frames(table=table)
    wanted = [f for f in (frames or waves) if f in table["frames"]]
    rows_out, apart, places, n_rooms, after, gaps = [], collections.Counter(), 0, 0, collections.Counter(), collections.Counter()
    here = os.getcwd()
    os.chdir(ROOT)      # frame_land.shelled() reads the pilot by its path in the project
    try:
        for frame in wanted:
            rows = table["frames"][frame]["rooms"]
            rooms = R.frame_rooms(table, rows, names, pilot)
            if not any(r.shell for r in rooms.values()):
                continue
            places += 1
            n_rooms += len(rooms)
            mine = [e for e in table["edges"] if e.get("a") in rows or e.get("b") in rows]
            ways = way_kinds(table, rows, rooms)
            place = R.Place(frame, rooms)
            place.voids = R.place_voids(frame, rooms, names)
            closed = planned(R.closing_sides(rooms, rows, mine, place.open_over if place.voids else None))

            def shaft(at, storey=0):
                return any(a <= at[0] * R.CELL <= c and b <= at[1] * R.CELL <= d for a, b, c, d in place.open_over(storey)) if place.voids else False
            facts = {k: {"name": (names.get(k) or {}).get("name", ""), "text": (names.get(k) or {}).get("desc", ""),
                         "deathtrap": "DEATHTRAP" in str((names.get(k) or {}).get("loadflags", ""))} for k in rows}   # the bake's facts (load_world())
            land = frame_land.shelled(frame, rows, table, facts, waves=(frame,))
            plain = R.frame_rooms(table, rows, names, pilot, cave_words=False)
            views = {}
            gives_way = surround_gives_way(rows, {k for k, r in rooms.items() if r.shell})
            for k, room in sorted(rooms.items()):
                said = names.get(k) or {}
                desc = said.get("desc", "")
                if room.owner == "built" and undrawn_fall(said):
                    apart["undrawn_fall"] += 1
                    continue
                if room.owner == "built" and not room.kit and rows[k][8] == "underground":
                    apart["kitless_built_underground"] += 1
                void, double = {}, []
                if room.owner == "built" and room.kit:
                    if room.storey not in views:
                        has = shell is not None and frame in shell.frames and str(room.storey) in shell.frames[frame].get("storeys", {})
                        views[room.storey] = shell.storey(frame, room.storey) if has else None
                    if room.kit in ruined:
                        void = sides_into_void(rooms, room, rows[k][7], ways.get(k, {}), views[room.storey], gives_way, closed,
                                               lambda at, s=room.storey: shaft(at, s))
                        gaps.update(void.values())
                    double = double_sides(rooms, room, rows[k][7], ways.get(k, {}), views[room.storey], ruined, gives_way, closed)
                found = room_classes(room.owner, room.kit, rows[k][8], room.terrain, room.name, desc, void, ruined, room.kit in windowed)
                if double:
                    found.append("double_wall")
                if room.shell and plain[k].owner == "built":
                    found.append("cave_words_rock")
                if (k in land) != room.shell:
                    found.append("land_shell_disagree")
                for c in found:
                    said_words = words_of(room.name, desc)
                    what = {"kit": room.kit or plain[k].kit, "owner": room.owner, "terrain": room.terrain}
                    if c in ("ruined_gaps_void", "ruined_way_gaps"):
                        what["void_sides"] = void
                    if c == "double_wall":
                        what["double_sides"] = double
                    if c in ("cave_worded_built", "builder_worded_built", "cave_words_rock", "indoors_cave_named"):
                        what["tier"] = word_class(room.name, desc)
                        what["words"] = said_words["cave"] + said_words["builder"] + said_words["dug"]
                    if c == "land_shell_disagree":
                        what["land"] = "shell" if k in land else "not shell"
                        what["shell"] = room.owner
                    rows_out.append({"class": c, "frame": frame, "storey": room.storey, "room": k, "name": room.name, "what": what})
            if what_if:
                after.update(what_if_counts(table, rows, names, pilot, rooms, rows_out, frame))
            if say:
                say(frame)
    finally:
        os.chdir(here)
    counts = {c: len({(r["frame"], r["room"]) for r in rows_out if r["class"] == c}) for c in CLASSES}
    kits = {c: dict(collections.Counter(r["what"]["kit"] for r in rows_out if r["class"] == c).most_common()) for c in CLASSES}
    tiers = dict(collections.Counter(r["what"]["tier"] for r in rows_out if r["class"] == "builder_worded_built"))
    out = {"frames": places, "rooms": n_rooms, "counts": counts, "kits": kits, "builder_tiers": tiers, "apart": dict(apart),
           "gaps": dict(gaps), "rows": rows_out}
    if what_if:
        out["what_if"] = dict(after)
    return out


def what_if_counts(table, rows, names, pilot, before, rows_out, frame) -> collections.Counter:
    """The cave-words rule EVERYWHERE, not only in a cave place (the user's open question on Moria's plain Passage and Tunnel rooms): frame_rooms()
    again with owner_of() given `in_cave_place` for every room. Counts what turns to rock (by kit), what stays, and the Moria share; `rooms:`
    keys list the rooms."""
    c = collections.Counter()
    mine = {(r["class"], r["room"]) for r in rows_out if r["frame"] == frame}
    moria = frame == "space:moria"
    plain = R.owner_of

    def everywhere(kit, terrain="CAVERN", name="", sky="underground", carved="", desc="", in_cave_place=False):
        return plain(kit, terrain, name, sky, carved, desc, True)
    R.owner_of = everywhere
    try:
        after = R.frame_rooms(table, rows, names, pilot, cave_words=False)
    finally:
        R.owner_of = plain
    for k, room in after.items():
        was = before[k]
        if was.owner == "built" and room.shell:
            c["words.to_rock"] += 1
            c["words.to_rock_moria"] += moria
            c["words.to_rock_kit:" + was.kit] += 1
            c["words.rooms:%s %s" % (k, room.name)] += 1
        if ("cave_worded_built", k) in mine and not room.shell:
            c["words.cave_worded_built_after"] += 1
        if ("builder_worded_built", k) in mine:
            c["words" + (".builder_worded_kept" if not room.shell else ".dug_to_rough")] += 1
    return c


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--edges", help="the bake's edge table (default data/world/edges.json.gz; cave_shell.bin is read beside it)")
    ap.add_argument("--frame", action="append", help="only this frame (repeatable)")
    ap.add_argument("--room", action="append", help="list only this room's rows (repeatable); the counts stay the frames'")
    ap.add_argument("--what-if", action="store_true", help="also count what the proposed owner rule would give (see the docstring)")
    ap.add_argument("--json", action="store_true")
    args = ap.parse_args(argv)
    started = time.time()
    out = census(args.frame, args.edges, what_if=args.what_if)
    out["seconds"] = round(time.time() - started, 1)
    shown = [r for r in out["rows"] if not args.room or r["room"] in args.room]
    if args.json:
        print(json.dumps(dict(out, rows=shown), indent=1))
        return 0
    print("cave owner census: %d shell places, %d rooms, %.1f s" % (out["frames"], out["rooms"], out["seconds"]))
    for c in CLASSES:
        print("  %-22s %4d rooms  %s" % (c, out["counts"][c], ", ".join("%s %d" % kv for kv in out["kits"][c].items())))
    print("  builder tiers: %s; apart: %s" % (out["builder_tiers"], out["apart"]))
    print("  void gaps by kind: %s" % out["gaps"])
    if args.what_if:
        print("  what if (words everywhere): %s" % ", ".join("%s %d" % (k.split(".", 1)[1], v) for k, v in sorted(out["what_if"].items())
                                                           if ".rooms:" not in k))
    print("%-22s %-30s %6s %-8s %-28s %s" % ("class", "frame", "storey", "room", "name", "what"))
    for r in shown[:80] if not args.room else shown:
        print("%-22s %-30s %6d %-8s %-28s %s" % (r["class"], r["frame"][:30], r["storey"], r["room"], r["name"][:28], json.dumps(r["what"])))
    if len(shown) > 80 and not args.room:
        print("... %d rows more (--json for all)" % (len(shown) - 80))
    return 0


if __name__ == "__main__":
    sys.exit(main())
