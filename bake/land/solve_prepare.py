from __future__ import annotations

import collections
import dataclasses
import json
import math
import os
import sys

from bake.inputs.rect_points import drawn_at, drawn_cell
from bake.inputs.way_in import way_in_of
from bake.land import house_solve, land_lay, landform_field, settle_rows, solve_regions, water_falls
from bake.land.area_solve import drops_across
from bake.land.held import Asked, Held, LeftOut
from bake.land.knowledge import LAYER_DEFAULTS, load_layer
from bake.land.readings import READINGS_DEFAULTS, load_reading_facts, off_the_land, readings_settings
from bake.land.room_heights import occupied_cells
from bake.land.story import overlay_ids, story_begin
from bake.land.window_solve import Problem
from bake.shared import hand_layer_files, native, snapshots, solver, stage_clocks
from bake.shared.common import PROJECT, WATERY, log
from bake.side_plan import side_hand
from bake.sockets import gem_nodes

AROUND = [(dx, dy) for dx in (-1, 0, 1) for dy in (-1, 0, 1) if dx or dy]
ROOM_FIELDS = ("x", "y", "z", "rect", "terrain", "natural", "name", "desc", "area", "exits")
STATEMENT_FIELDS = ("id", "kind", "rooms", "union", "anchor", "by_at_most")
SPACE_FIELDS = ("front", "stands_front", "ground_room")


@dataclasses.dataclass
class Begun:
    """What the solve stage knows before a height is solved: the knowledge layer, the spaces, the gems' beds (put into the rooms), the story
    begun, the readings and the landform objects. The windows cut their problems from it, the stage goes on with it."""
    layer: dict
    in_spaces: set
    house_rooms: set
    spaces: dict
    solve_out: set
    way_in: dict
    beds: dict
    stand_in: dict
    solve_body: set
    id_of_key: dict | None
    story: dict | None
    readings: dict | None
    land: landform_field.Land


@dataclasses.dataclass
class Beside:
    """What a window's payload tells of the map beside its problem: `prior` {room: its height} of every room of storey 0 the window does not
    solve, `forms` side_forms() of the whole map, how many hills, canyons and rooms absent from the land there are, `areas` the areas that do not
    touch the window, `facts` the readings' own report and `dropped` the count of their facts off the window, by why."""
    prior: dict
    forms: dict
    hills: int
    canyons: int
    absent: int
    areas: list
    facts: dict
    dropped: collections.Counter


def begin(ctx, body, clock):
    """Everything the heights of `body` are solved from (Begun). Puts the gems' beds into `ctx.rooms` and moves a house's roof and cellar rooms there."""
    args, recipe, rooms, spaces = ctx.args, ctx.recipe, ctx.rooms, ctx.spaces
    if spaces is None:
        sys.exit("cannot read the spaces of %s (--spaces FILE)" % args.spaces)
    left_out = set()
    for space in spaces.values():
        left_out |= space["rooms"]
    log("  %d spaces stand in the world, holding %d rooms" % (len(spaces), len(left_out)))
    log("solving room heights")
    wanted = None if args.areas is None else [name for name in args.areas.split(",") if name and name != "none"]
    for item in args.set:
        name, _, value = item.partition("=")
        area_name, _, setting = name.partition(".")
        if setting not in LAYER_DEFAULTS:
            sys.exit("--set: the knowledge layer has no setting %r" % setting)
        recipe.setdefault("facts", {}).setdefault("areas", {}).setdefault(area_name, {})[setting] = _value(value)
    layer = load_layer(rooms, args.map, wanted, {"areas": args.pandora_areas, "hand": args.facts_hand}, recipe)
    drafts = [area["name"] for area in layer["areas"] if area["draft"]]
    if drafts and os.path.realpath(args.out) == os.path.realpath(os.path.join(PROJECT, "data", "world")):
        sys.exit("%s is a draft: its land is never written into data/world; name another --out" % ", ".join(drafts))
    in_spaces = set(left_out)
    left_out |= layer["absent"]
    keys_of = overlay_ids(rooms, args.map)
    house_rooms, solve_spaces, solve_out = house_solve.held(spaces, left_out, layer["absent"], rooms=rooms, ids=keys_of)
    way_in = way_in_of(solve_spaces)
    beds, stand_in, solve_body = gem_nodes.enter(rooms, solve_spaces, body, solve_out, log)
    clock.lap("layer")
    land = landform_field.load(args.out)
    story = None
    if not args.no_story:
        settled = settle_rows.solve_part(getattr(ctx, "settle", None))
        falls = [(f["top"], f["foot"], f["drop"], f["basis"]) for f in water_falls.bake_water_falls(rooms, keys_of)]
        story = story_begin(rooms, solve_body, solve_out, args.statements, hand_layer_files.OVERLAYS, keys_of, settled.get("decided"),
                            settled.get("fall_cells") or [], falls, [t["members"] for t in land.canyons], stand_in=stand_in, way_in=way_in,
                            under_rivers=settled.get("under_rivers") or set())
        if settled:
            story["settle_floors"] = settled["floors"]
        log("  the story: %d ways up and down in the world frame (%d stacked), %d rooms off storey 0 for a reason, %d put on storey 0, "
            "%d statements, %d chasm edges, %d waterfall edges, %d elevation steps (%d unpaired); %d rooms squeezed into halves, %d kept for an occupied cell" % (
                len(story["links"]), story["stacked_links"], len(story["storeys"]), len(story["dropped"]), len(story["statements"]),
                story["fall_edges"], len(story["water_fall_edges"]), story["clues"],
                len(story["unpaired"]), len(story["squeezed"]), len(story["occupied"])))
    log("  the knowledge layer: %s%s" % (", ".join("%s (%s%s)" % (area["name"], area["kind"], ", a draft" if area["draft"] else "")
                                                   for area in layer["areas"]) or "no area applied",
                                         "; not applied: " + ", ".join(sorted(layer["report"]["not_applied"])) if layer["report"]["not_applied"] else ""))
    clock.lap("story_begin")
    readings = _readings(args, recipe["heights"], rooms, stand_in)
    clock.lap("readings_load")
    return Begun(layer=layer, in_spaces=in_spaces, house_rooms=house_rooms, spaces=solve_spaces, solve_out=solve_out, way_in=way_in,
                 beds=beds, stand_in=stand_in, solve_body=solve_body, id_of_key=None if args.no_story else keys_of, story=story,
                 readings=readings, land=land)


def _value(text):
    try:
        return json.loads(text)
    except ValueError:
        return text


def _readings(args, heights, rooms, stand_in):
    overrides = {}
    for item in args.readings_set:
        key, _, value = item.partition("=")
        if key not in READINGS_DEFAULTS:
            sys.exit("--readings-set: heights.readings has no setting %r" % key)
        overrides[key] = _value(value)
    options = readings_settings(heights, overrides)
    if args.readings == "off":
        return None
    if options["mode"] == "off" and "mode" not in overrides:
        options["mode"] = "soft"
    if options["mode"] == "off":
        return None
    readings = gem_nodes.rekey_facts(load_reading_facts(rooms, args.map, None, args.facts_hand, options), stand_in)
    log("  the readings' heights in the first solve: %d facts of %s, mode %s, weight %g, anchor %g, cap %g" % (
        len(readings["facts"]), readings["report"]["file"], options["mode"], options["weight"], options["anchor"], options["cap"]))
    return readings


def prepare(ctx, body, block):
    """(the Problem of the window of `block`, what its payload tells of the map beside it: completed()). The story's C kernel is built and loaded
    here, so that the solve opens no file for it either."""
    native.story_sweeps()
    begun = begin(ctx, solve_regions.window_body(ctx.rooms, body, block), stage_clocks.Laps())
    heights = ctx.recipe["heights"]
    small = snapshots.Pixels(ctx.arda["small"])

    def prior_of(x, y):
        return land_lay.prior_at(ctx.grid, small, heights["sea_value"], heights["height_curve"], x, y)

    cliffs = () if begun.story is None else side_hand.sea_cliffs(ctx.args.map)
    return cut(ctx.rooms, begun, heights, prior_of, ctx.story_shifts, side_hand.face_lines(hand_layer_files.OVERLAYS)[0], cliffs)


def cut(rooms, begun, heights, prior_of, shifts=None, face_lines=(), cliffs=()):
    """(Problem, Beside) of the rooms `begun` was begun for, out of the map's `rooms`. Of a room the problem holds ROOM_FIELDS: a solve that asks for
    another field stops, so a field it comes to read is held here first."""
    absent = begun.layer["absent"]
    stood = frozenset(i for i in begun.solve_body if i in rooms and i not in begun.solve_out)
    ids = [i for i, room in rooms.items() if i in stood and room["z"] == 0]
    members = set(ids)
    targets = {t for i in stood for _direction, ways, _flags in rooms[i]["exits"] for t in ways}
    layer, areas, named = _areas(begun.layer, rooms, members)
    readings, dropped, facts = _facts(begun.readings, layer, members)
    named |= {room for fact in (readings or {}).get("facts") or () for room in (fact["a"], fact["b"])}
    occupied, prior = _places(rooms, ids, absent, layer, prior_of)
    story = _story(begun.story, stood) if begun.story is not None else None
    reach = stood | targets | named
    records = {i: Asked("fields of a room", room, ROOM_FIELDS) for i, room in rooms.items() if i in reach}
    problem = Problem(
        rooms=Held("rooms", records, reach), stood=stood, body=stood.difference(begun.beds), heights=heights, prior=prior, occupied=occupied,
        seen=gem_nodes.seen_table(rooms, ids, begun.stand_in), way_in=Asked("ways into a space", begun.way_in, targets), layer=layer,
        readings=readings, land=_land(begun.land, members, story), faces_across=side_hand.faces_across(face_lines, rooms, members), story=story,
        spaces=_spaces(begun.spaces, stood), shifts=None if shifts is None else Asked("floor shifts", shifts, stood),
        sea_cliffs=frozenset(c for c in cliffs if c[0] in stood), sea_level=float(heights["height_curve"][0][1]))
    beside = Beside(
        prior={i: prior_of(*drawn_cell(room)) for i, room in rooms.items() if room["z"] == 0 and i not in members and i not in absent},
        forms=landform_field.side_forms(begun.land), hills=len(begun.land.hills), canyons=len(begun.land.canyons), absent=len(absent), areas=areas,
        facts=facts, dropped=dropped)
    return problem, beside


def _areas(layer, rooms, members):
    """(the layer the window takes, the areas that do not touch it, the rooms the layer names): a surface area with a room among `members` whole; of
    another its name and the hand drops onto one of them; a solve that asks more of that one stops."""
    surface, away, named = [], [], set()
    for area in layer["surface"]:
        settings = area["settings"]
        if not members.isdisjoint(area["mask"]) or not members.isdisjoint(_ring(area)):
            surface.append(area)
            named.update(str(entry.get("room")) for entry in settings.get("drops") or ())
            named.update(str(room) for entry in settings.get("climbs") or () for room in entry.get("rooms") or ())
            continue
        drops = [entry for entry in settings.get("drops") or () if drops_across([{"settings": {"drops": [entry]}}], rooms, members)]
        named.update(str(entry["room"]) for entry in drops)
        surface.append(_whole("an area off the window", {
            "name": area["name"], "kind": "surface", "draft": False, "mask": frozenset(), "facts": [], "pins": {}, "veto": frozenset(),
            "settings": _whole("the settings of an area off the window", {"prior": None, "drops": drops})}))
        away.append(area)
    return _whole("the knowledge layer", {"surface": surface, "key_of": Asked("room keys", layer["key_of"], members)}), away, named


def _whole(what, parts):
    """`parts` as they are; asking for another stops the solve."""
    return Held(what, parts, parts.keys())


def _ring(area):
    relief = area.get("relief") if area["settings"]["prior"] == "relief" else None
    return relief["ring"] if relief else {}


def _facts(readings, layer, members):
    """(the readings the window takes, how many facts it does not by why, their own report): the facts between two of `members`, and
    those a touched area reads (area_reading_facts(): one with an end in its mask)."""
    if readings is None:
        return None, collections.Counter(), {}
    masks = set().union(*(area["mask"] for area in layer["surface"]))
    veto = readings.get("veto") or set()
    kept, dropped = [], collections.Counter()
    for fact in readings["facts"]:
        why = off_the_land(fact, veto, members)
        if why is None or (fact["id"] not in veto and (fact["a"] in masks or fact["b"] in masks)):
            kept.append(fact)
        else:
            dropped[why] += 1
    return _whole("the readings", {"settings": readings["settings"], "facts": kept, "veto": frozenset(), "report": {}}), dropped, readings["report"]


def _places(rooms, ids, absent, layer, prior_of):
    """(the cells round the water rooms of `ids` where a room stands, the prior of every place the solve asks for): each room's own
    middle, the empty cells round its water rooms (water_rules.water_banks()), and in a touched area each room's cell with the square a
    `range` prior looks over (area_solve._priors())."""
    everywhere = occupied_cells(rooms, absent)
    beside = {(x + dx, y + dy) for i in ids if rooms[i]["terrain"] in WATERY for x, y in (drawn_at(rooms[i]),) for dx, dy in AROUND}
    asked = {drawn_cell(rooms[i]) for i in ids} | (beside - everywhere)
    for area in layer["surface"]:
        settings, ring = area["settings"], _ring(area)
        far = max(math.ceil(float(settings["prior_blur"])), int(settings["range_reach"])) if settings["prior"] == "range" else 0
        for i in ids:
            if i in area["mask"] or i in ring:
                x, y = rooms[i]["x"], rooms[i]["y"]
                asked.update((x + dx, y + dy) for dx in range(-far, far + 1) for dy in range(-far, far + 1))
    prior = {place: prior_of(*place) for place in sorted(asked)}
    return frozenset(beside & everywhere), Asked("prior", prior, prior.keys())


def _story(story, stood):
    """What story_enforce() reads of story_begin()'s `story`, less the edges and unions that name no room of the window's land. Of the statements
    only the rows it reads: the most an `above` of these edges may stand over, and the room of a `level` union that stays."""
    land = story["land"]
    edges = [edge for edge in story["statement_edges"] if edge[0] in land or edge[1] in land]
    on_land = {room for edge in edges for room in edge[:2]} | stood
    asked = {edge[3] for edge in edges}
    rows = [row for row in story["statements"] if (row.get("by_at_most") is not None and row["id"] in asked)
            or (row.get("kind") == "level" and row.get("union") and row.get("anchor") in land)]
    return {"land": land, "links": [Asked("fields of a way up", link, ("upper", "lower")) for link in story["links"]],
            "needs": {pair: Asked("fields of a need", entry, ("need",)) for pair, entry in story["needs"].items()}, "statement_edges": edges,
            "water_fall_edges": story["water_fall_edges"], "unions": [group for group in story["unions"] if not land.isdisjoint(group)],
            "statements": [Asked("fields of a statement", row, STATEMENT_FIELDS) for row in rows],
            "settle_floors": {room for room in story.get("settle_floors") or () if room in on_land}}


def _spaces(spaces, stood):
    """The spaces whose front or ground room the window stands, by what story_enforce() asks of them."""
    return {sid: Asked("fields of a space", space, SPACE_FIELDS) for sid, space in spaces.items()
            if space.get("front") in stood or space.get("ground_room") in stood}


def _land(land, members, story):
    """The landform objects of the window: the rows of its rooms, of the rooms these name, of those that name one of them and of those a
    statement names; every hill holding a room with such a row, every canyon holding one of the rooms. Each body whole."""
    beside = set(members)
    for i in members:
        row = land.rows.get(i) or {}
        beside.update(row.get("summit_sides") or ())
        for edge in (row.get("edges") or {}).values():
            beside.update(str(j) for j in edge.get("to") or ())
            if edge.get("nb") is not None:
                beside.add(str(edge["nb"]))
    beside.update(i for i, row in land.rows.items() if not members.isdisjoint(row.get("summit_sides") or ()))
    beside.update(room for edge in (story or {}).get("statement_edges") or () for room in edge[:2])
    hills = [hill for hill in land.hills if not beside.isdisjoint([*hill["members"], *hill["summits"], *hill["ridge"]])]
    canyons = [body for body in land.canyons if not members.isdisjoint([*body["members"], *body["floors"]])]
    return landform_field.Land(hills, Held("landform rows", land.rows, beside), canyons, crests=LeftOut("crests"), saddles=LeftOut("saddles"),
                               perches=LeftOut("perches"))


def completed(payload, beside):
    """`payload` (solve()'s, in place) with what the whole map says of the rooms and objects its problem left out."""
    payload["rh_height"].update(beside.prior)
    payload["height"].update(solver.on_grid(dict(beside.prior)))
    report, solved = payload["report"], payload["solve"]
    report["detached_rooms"] = len(beside.prior)
    if beside.absent:
        table = report.pop("table")
        report["rooms_of_local_space_areas"] = beside.absent
        report["table"] = table
    if "readings" in report:
        report["readings"]["file"] = beside.facts
        facts = report["readings"]["facts"]
        facts["dropped"] = dict(sorted((collections.Counter(facts["dropped"]) + beside.dropped).items()))
    own = solved["landform"]
    solved["landform"] = {i: own.get(i) or {"landform": form, "hill_lift": 0.0} for i, form in beside.forms.items() if i in payload["height"]}
    solved["hills"].update(bodies=beside.hills, rooms=len(solved["landform"]))
    solved["canyons"]["bodies"] = beside.canyons
    for area in beside.areas:
        row = solved["areas"][area["name"]]
        row["draft"] = area["draft"]
        row["rooms"].update(mask=len(area["mask"]), off_the_land=len(area["mask"]))
        row["facts"]["vetoed"] = sorted(area["veto"])
    return payload
