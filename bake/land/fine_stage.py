"""The fine stage: the world's rooms of storey 0 stamped on the fine grid, settled, the hand's floors and the surface
(fine_stage()).

Moved verbatim from tools/world_bake.py (docs/tasks/optimize/PLAN.md B4), which re-exports every name."""
from __future__ import annotations

import collections
import math
import os
import re

import numpy as np

from bake.land.fine import fine_field, stamped_rooms
from bake.shared.grid import CLIFF_WORDS, cell_texels, rect_texels
from bake.land.hand import flows_let_down, hand_floors, keep_statements, read_at_statements, water_floors
from bake.land.settle import HORIZONTAL, deck_held, settle_surface, settling_of
from bake.land.water_rules import bank_rooms
from bake.shared import hand_layer_files, keyed_table, summit_land
from bake.shared import vocab
from bake.water import marsh

# terrain_kinds.json: the water a room holds a fixed height of (with UNDERWATER), and the water that keeps its level
WATER_AND_UNDER = vocab.terrain("water_and_under")
RIVER_NOT = re.compile(r"\b(lakes?|meres?|mirrormere|pools?|ponds?|tarns?|lochs?|lagoons?)\b", re.I)


STAMP_READS = ("house_rooms", "land_rooms", "hand", "statement_edges", "unions", "statements", "land_extras", "steps", "sea_rooms", "sea_level", "falls",
               "entrances", "levels", "floors_only", "tile_keep", "aloft")


STAMP_LAND_EXTRAS = ("lakes",)


def stamp_view(solved):
    """All that fine_stamp() is handed of `solved`, and so all of it that its key holds: STAMP_READS, of the hand's land records STAMP_LAND_EXTRAS alone. The
    ridges are the surface's: the coarse bodies' are still being planned while the rooms are stamped (world_bake.coarse_beside())."""
    if solved is None:
        return None
    view = {name: solved[name] for name in STAMP_READS if name in solved}
    if view.get("land_extras"):
        view["land_extras"] = {name: view["land_extras"][name] for name in STAMP_LAND_EXTRAS if name in view["land_extras"]}
    return view


def summit_floors(rooms, specs):
    """[(rect, floor)] of the rooms of the surface named as peaks (MountainField.build(summits=))."""
    enclosed, water = set(vocab.terrain("enclosed")), set(vocab.terrain("water_and_under"))
    return [(spec["rect"], spec["f"]) for spec in specs
            if rooms[spec["id"]]["z"] == 0 and summit_land.names_summit(rooms[spec["id"]]["name"], rooms[spec["id"]]["terrain"], enclosed, water)]


def banked_rivers(rooms, specs):
    """[(rect, floor, room)] of the rooms of water whose banks the mountain's field raises (MountainField.build(rivers=))."""
    water, marshy = set(vocab.terrain("water")), marsh.marshiness(rooms)
    return [(spec["rect"], spec["f"], spec["id"]) for spec in specs
            if rooms[spec["id"]]["terrain"] in water and marshy.get(str(spec["id"]), 0.0) < marsh.MARSH_FROM
            and not RIVER_NOT.search(rooms[spec["id"]].get("name", ""))]


def fine_stamp(rooms, height, rooms_height, surface, water, in_spaces, realised, box, texels, width, rows, detail, settle=None, flows=None, solved=None):
    """fine_stage() up to the surface: the rooms stamped, settled, the hand's floors and the mountains' field (FEAT.107: kept by
    bake/shared/surface_resume.py for the release's next run of the same inputs). What the rest of fine_stage() reads,
    and under "solved" what it adds to `solved` for the surface (the rooms of the sea's water, the mountains' field): fine_stamp() reads
    `solved` (STAMP_READS) and never writes it, so a state read back hands the surface the same (BAKE.4)."""
    from bake.shared.common import Clock, log as _log
    clock = Clock()
    made = {}
    coarse = np.asarray(surface, np.float32).reshape(rows, width)
    specs = []
    left_out_floor = 0
    land_ids = set((solved or {}).get("land_rooms") or {})
    aloft = set((solved or {}).get("aloft") or ())
    perches = {t for i in land_ids if i in rooms for d, ts, fl in rooms[i]["exits"] if d in ("up", "down") for t in ts if t not in land_ids}
    for room_id, rect in stamped_rooms(rooms, in_spaces, realised).items():
        room = rooms[room_id]
        cells = [j * width + i for i, j in rect_texels(rect, box, texels)]
        if not cells:
            centre = (math.floor(rect[0] + rect[2] / 2.0 + 0.5), math.floor(rect[1] + rect[3] / 2.0 + 0.5))
            cells = [j * width + i for i, j in cell_texels(centre[0], centre[1], box, texels)]
        if not cells:
            continue
        final_mean = float(coarse.reshape(-1)[cells].mean())
        laid = [rooms_height[c] for c in cells if c in rooms_height]
        if room_id in height and laid and room_id not in realised:
            f = height[room_id] + final_mean - sum(laid) / len(laid)
        else:
            f = final_mean
            left_out_floor += 1
        if room_id in perches:
            f = final_mean          # FEAT.118: a room of the world a land room's way up leads to (Hidden Perch) stands on the land it is drawn on
        up_a_tree = room_id in aloft and room_id in height and room_id not in realised
        if up_a_tree:
            f = height[room_id]
        exits = {}
        for direction, targets, flags in room["exits"]:
            if direction in ("north", "east", "south", "west"):
                for target in targets:
                    exits.setdefault(direction, {})[target] = exits.get(direction, {}).get(target, True) and "CLIMB" in flags
        specs.append({"id": room_id, "rect": rect, "f": float(np.float16(f)),
                      "words": bool(CLIFF_WORDS.search((room["desc"] + " " + room["name"]).lower())), "exits": exits, "aloft": up_a_tree})
    clock.lap("specs")
    extra = {"fixed": {}}
    settled = {}
    stated_decks = {}
    if settle:
        settling = settling_of(settle, rooms, coarse, box, texels, width, (solved or {}).get("house_rooms") or ())
        made["way_down_reach"] = settling.way_down_reach      # FIX.731: the planes stage grows a way down's core to it (planes_region)
        made["way_hole_margin"] = settling.way_hole_margin
        start = {spec["id"]: spec["f"] for spec in specs if spec["id"] in settling.cell}
        clock.lap("settling_of")
        stated = {}
        if (solved or {}).get("hand", True):
            at_rows, _ = read_at_statements((solved or {}).get("statements") or hand_layer_files.path_of("heights"), rooms)
            stated = {row["rooms"][0]: row["height"] for row in at_rows}
        result = settle_surface(settling, start, stated)
        stated_decks = result["stated"]
        clock.lap("settle_surface")
        surf = result["surface"]
        fixed = [i for i in settling.ids if i in settling.bridge_set or i in settling.decks]
        for room_id in fixed:
            extra["fixed"][room_id] = {"floor": float(np.float16(surf[room_id])), "kind": "deck" if room_id in settling.decks else "bridge"}
            river = settling.river_under(room_id)
            if river and room_id in settling.bridge_set:
                extra["fixed"][room_id].update({"river": river, "held": deck_held(settling, surf, room_id, river)})
            elif room_id in result["deck_water"]:
                extra["fixed"][room_id]["over"] = sorted({t for d in HORIZONTAL for t in settling.targets(room_id, d) if settling.water(t)}, key=int)
        extra["deck_ends"] = {"pairs": [list(pair) for pair in result["deck_end_pairs"]], "unmet": result["deck_ends_unmet"],
                              "sides": [list(side) for side in result["deck_end_sides"]]}
        left = set(extra["fixed"])
        for spec in specs:
            if spec["id"] in surf and spec["id"] not in left:
                spec["f"] = float(np.float16(surf[spec["id"]]))
        specs = [spec for spec in specs if spec["id"] not in left]
        # The banks of a bridge over a river room meet the deck, which the grid does not hold: across the river's cell
        # they take the deck's floor, and the exit to the bridge joins them to it.
        by_id = {spec["id"]: spec for spec in specs}
        opposite = {"west": "east", "east": "west", "north": "south", "south": "north"}
        for river, (bridge, _, _) in settling.under.items():
            if bridge not in left or river not in by_id:
                continue
            for direction in HORIZONTAL:
                for bank in settling.targets(bridge, direction):
                    if bank in by_id and bank != river and not settling.water(bank):
                        by_id[bank].setdefault("across", {})[river] = float(np.float16(surf[bridge]))
                        by_id[bank]["exits"].setdefault(opposite[direction], {})[river] = False
        # The end of every bridge: the bank's band on the side that faces the deck rises the whole way to the deck's floor.
        for bridge in left:
            for direction in HORIZONTAL:
                for bank in settling.targets(bridge, direction):
                    if bank in by_id and not settling.water(bank) and bank not in left:
                        by_id[bank].setdefault("ramp", {})[opposite[direction][0]] = float(np.float16(surf[bridge]))
        settled = {"settled_rooms": len(settling.ids), "touched_by_the_rules": len(result["touched"]), "fixed_floors": len(extra["fixed"])}
    kept_rows = []
    if (solved or {}).get("hand", True) and ((solved or {}).get("statement_edges") or (solved or {}).get("unions")):
        at_rows, _ = read_at_statements((solved or {}).get("statements") or hand_layer_files.path_of("heights"), rooms)
        lakes = ((solved or {}).get("land_extras") or {}).get("lakes") or []
        pinned = {r for row in at_rows for r in row["rooms"]} | {r for lake in lakes for r in list(lake.get("rooms") or []) + list(lake.get("shore") or [])}
        # an `at` floor stands before the statements are kept, so that one against it is kept against it (HS.129: 16293 kept 0.5 over Mirrormere's
        # solved 58, then the lake set at 64.5 over it); hand_floors() below sets it again after the let-down
        for spec in specs:
            spec["f"] = next((float(np.float16(row["height"])) for row in at_rows if row["rooms"][0] == spec["id"]), spec["f"])
        clock.lap("settle_bridges_and_reads")
        # FIX.798 step 5: the rooms a `level` names to stay, and each `above`'s bound from over (story_hand(): the statements as the story took them)
        from bake.land.story import story_hand
        taken, _ = story_hand((solved or {}).get("statements") or hand_layer_files.path_of("heights"), rooms)
        anchors = {e["anchor"] for e in taken if e["kind"] == "level" and e.get("anchor")}
        caps = {e["id"]: e["by_at_most"] for e in taken if e.get("by_at_most") is not None}
        kept_rows = keep_statements(specs, extra["fixed"], solved.get("statement_edges") or [], solved.get("unions") or [], pinned,
                                    solved.get("steps") or [], anchors, caps)
    clock.lap("keep_statements")
    # The rivers fall the way they flow in the floors too (round 1, item 3): the let-down of the coarse land (main()) is made before the story,
    # the settle and the banks, which move a room's floor; walk the FLOW exits from the springs down once more, each room no higher than
    # the room upstream of it (a stamped room, float16), so that height.bin, derived from the grid, does not rise downstream.
    if flows:
        settled["flow_floors_lowered"] = flows_let_down(specs, flows)
    clock.lap("flows_let_down")
    hand_rows = hand_floors(specs, rooms, (solved or {}).get("statements") or hand_layer_files.path_of("heights"), (solved or {}).get("land_extras") or {"lakes": []}, stated_decks) if (solved or {}).get("hand", True) else []
    hand_rows = hand_rows + kept_rows
    clock.lap("hand_floors")
    # Every room of water no higher than its reach's level (water_bake.water_levels(), the rule the water stage reads too: a lake one flat body at
    # its lowest floor, a river's stretch at its lowest, a hand fall's foot under its top), before the surface is solved, so that the plates, the
    # walked corridors and the water agree; the rivers below let down after it. Not in the trial passes.
    if (solved or {}).get("hand", True):
        # the sea (FIX.271): the reaches of the hand's rooms of the sea at the sea's level, the tidal water joined to them, and their shore
        # over it; the rooms of the sea's water go on to the surface (solved["sea_water"]: the land across their open sides)
        sea = None
        # the hand's floors: no reach of water takes them down (water_bake.room_reaches(); the water stage reads them back, water_held)
        stated = {str(r) for row in hand_rows if row.get("held") for r in (row.get("rooms") or [row.get("room") or row.get("id")])}
        made["water_held"] = sorted(stated, key=int)
        if (solved or {}).get("sea_rooms"):
            held = stated | {str(r) for r in extra["fixed"]}
            sea = {"rooms": set(solved["sea_rooms"]), "level": float(solved.get("sea_level", 0.0)), "held": held, "water": set(), "raised": {}}
        reach_levels = {}
        levelled = water_floors(specs, rooms, realised, extra["fixed"], set(settling.deathtraps) if settle else set(),
                                (solved or {}).get("land_extras") or {"lakes": []}, (solved or {}).get("falls") or [], sea=sea, held=stated,
                                offsets=((solved or {}).get("levels") or {}).get("rooms") or {}, reach_levels=reach_levels)
        settled["water_floors_lowered"] = levelled
        extra["reach_levels"] = reach_levels
        clock.lap("water_floors")
        if sea is not None:
            made["sea_water"] = sorted(sea["water"], key=int)
            settled["sea_water_rooms"] = len(sea["water"])
            settled["sea_shore_raised_from"] = {r: round(f, 3) for r, f in sorted(sea["raised"].items(), key=lambda kv: int(kv[0]))}
        if flows and levelled:
            settled["flow_floors_lowered_after_water"] = flows_let_down(specs, flows)
        if settle:
            from bake.land.deck_floor import below_of, deck_water, down_of, model_hang, rim_decks
            from bake.shared.paths import ROOT as _root
            spec_of = {spec["id"]: spec for spec in specs}
            from bake.inputs.rect_points import rect_of as _rect_of
            under_of = {}
            for bid, entry in extra["fixed"].items():
                if entry.get("kind") != "bridge" or bid not in rooms:
                    continue
                bw_, bs_, bww_, bhh_ = _rect_of(rooms[bid])
                for i, s_ in spec_of.items():
                    r_ = rooms.get(i) or {}
                    if i == bid or i in extra["fixed"] or r_.get("terrain") in WATER_AND_UNDER:
                        continue
                    w_, so_, ww_, hh_ = s_["rect"]
                    if min(w_ + ww_, bw_ + bww_) - max(w_, bw_) > 0.1 and min(so_ + hh_, bs_ + bhh_) - max(so_, bs_) > 0.1:
                        under_of.setdefault(bid, []).append(s_["f"])
            clock.lap("decks_under")
            floor_of = {i: s_["f"] for i, s_ in spec_of.items()}
            hung_of = below_of(extra["fixed"], down_of(rooms), {**floor_of, **reach_levels}, model_hang(os.path.join(_root, "data/props/bridges.json"), keyed_table.path_of(keyed_table.PIECES)))
            raised = rim_decks(extra["fixed"], rooms, floor_of, under_of, deck_water(extra["fixed"], reach_levels, floor_of, settling.afloat), hung_of)
            clock.lap("rim_decks")
            for bid, (_was, now) in raised.items():
                extra["fixed"][bid]["floor"] = now
                river = extra["fixed"][bid].get("river")
                for direction, targets, _flags in rooms[bid].get("exits") or ():
                    for bank in targets:
                        spec = spec_of.get(str(bank)) or {}
                        ramp = spec.get("ramp")
                        side = {"west": "e", "east": "w", "north": "s", "south": "n"}.get(direction)
                        if ramp is not None and side in ramp:
                            ramp[side] = now
                        if river and river in (spec.get("across") or {}):
                            spec["across"][river] = now
            if raised:
                settled["decks_raised"] = {b: [round(a, 3), round(n, 3)] for b, (a, n) in raised.items()}
    extra["hand_floors"] = hand_rows
    if hand_rows:
        settled["hand_floors"] = sum(1 for row in hand_rows if row.get("held"))
    if (solved or {}).get("floors_only"):
        _log(clock.line("fine stamp (story pass: the floors only)"))
        return {"coarse": coarse, "specs": specs, "extra": extra, "settled": settled, "left_out_floor": left_out_floor, "fine": None,
                "info": {spec["id"]: {"floor": float(np.float32(spec["f"]))} for spec in specs}, "overlaps": [], "mountain_report": None,
                "solved": made, "deathtraps": list(settling.deathtraps) if settle else [],
                "waded": sorted(settling.waded, key=int) if settle else []}
    for spec in specs:
        if spec["aloft"]:
            extra["fixed"][spec["id"]] = {"floor": spec["f"], "kind": "aloft", "rect": [float(v) for v in spec["rect"]]}
    specs = [spec for spec in specs if not spec["aloft"]]
    # The mountains' shape (bake/mountain/field.py): one field, made once here, which the fine grid's land and the surface both read.
    from bake.shared.common import log
    from bake.land.fine import natural_places
    from bake.edges import door_sites as doors_
    from bake.mountain.field import MountainField
    natural = natural_places(rooms)
    # what is walked: the rooms' rects and the lines of their compass exits between their centres (the corridors the surface lays)
    centre_of = {spec["id"]: (spec["rect"][0] + spec["rect"][2] / 2.0, spec["rect"][1] + spec["rect"][3] / 2.0) for spec in specs}
    walks = sorted({tuple(sorted((spec["id"], target), key=int)) for spec in specs for targets in spec["exits"].values()
                    for target in targets if target in centre_of and target != spec["id"]}, key=lambda k: (int(k[0]), int(k[1])))
    # ... and the ways into the spaces: each portal's door (bake/edges/door_sites.py, the one place a door stands), its footprint and its front
    rects = {spec["id"]: spec["rect"] for spec in specs}
    extra["doors"] = doors_.doors_of((solved or {}).get("entrances"), rects)
    kept, fronts = doors_.clearance((solved or {}).get("entrances"), rects)
    # the regions' mountains (FEAT.91 package 14): each room's area's form knobs, read in the one place an area becomes a region
    from bake.inputs.regions import forms_for_rooms
    forms = forms_for_rooms(rooms, (spec["id"] for spec in specs))
    clock.lap("walks_doors_forms")
    mountain, mountain_report = MountainField.build(box, coarse, water, [(spec["rect"], natural.get(spec["id"], rooms[spec["id"]]["terrain"]), spec["f"])
                                                                         for spec in specs], texels, say=log,
                                                    walks=[(centre_of[a], centre_of[b]) for a, b in walks] + fronts, kept=kept,
                                                    rivers=banked_rivers(rooms, specs), summits=summit_floors(rooms, specs),
                                                    forms=forms, pieces=(solved or {}).get("tile_keep"))
    clock.lap("mountain.build")
    made["mountain"] = mountain.state()
    fine, info, overlaps = fine_field(box, coarse, texels, water, specs, detail, mountain=mountain)
    clock.lap("fine.fine_field")
    _log(clock.line("fine stamp (%s)" % ("real pass" if (solved or {}).get("hand", True) else "story pass")))
    return {"coarse": coarse, "specs": specs, "extra": extra, "settled": settled, "left_out_floor": left_out_floor, "fine": fine, "info": info,
            "overlaps": overlaps, "mountain_report": mountain_report, "solved": made,
            "deathtraps": list(settling.deathtraps) if settle else [], "waded": sorted(settling.waded, key=int) if settle else []}


def fine_stage(rooms, height, rooms_height, surface, water, in_spaces, realised, box, texels, width, rows, detail, settle=None, flows=None, solved=None, beside=None):
    """Runs fine_field() over the world's rooms of storey 0: floor f = the room's solved height plus its cell's change
    from the coarse steps after laid() (the final mean of its texels minus laid()'s), as float16 (SPEC section 3), then
    the rules of MapLayout.settle_surface() (settle_surface() above; step 2a) where `settle` is given: built
    groups level, rivers under bridges let down, banks risen, decks. A bridge is not stamped: its deck stands over the land,
    its floor is a `fixed` one of heights.json; so is the deck of a room up a tree, and the land under it is the land round it.
    Returns (fine, heights.json's `rooms` and `overlaps`, a report, {"fixed": {room: floor}}, what the surface stage is handed besides
    `solved` ({specs, deathtraps, coarse}), or None where no surface is made): the world's stage runs the surface after this one.
    `beside`: the step's beside.Beside, which writes the kept stamp while the surface begins; None writes it here."""
    from bake.shared import step_pieces
    from bake.shared import reads, surface_resume
    from bake.shared.common import Clock, log
    clock = Clock()
    resume, seen = (solved or {}).get("resume"), stamp_view(solved)
    key = None
    if resume:
        files = [(solved or {}).get("statements") or hand_layer_files.path_of("heights")]
        parts = surface_resume.key_parts("fine stamp", {
            "rooms": rooms, "height": height, "rooms_height": rooms_height, "surface": surface, "water": water, "in_spaces": in_spaces,
            "realised": realised, "box": box, "grid": (texels, width, rows, detail), "flows": flows,
            "settle": step_pieces.digest(settle) if settle else None,
            "solved": seen or {}}, files)
        key = surface_resume.key_of_parts(parts)
        resume = resume.within("stamp")
    state = resume.load(key, parts, log) if resume else None
    clock.lap("stamp key, lookup")
    if state is None:
        with surface_resume.making("fine stamp") as (made, record):
            state = fine_stamp(rooms, height, rooms_height, surface, water, in_spaces, realised, box, texels, width, rows, detail, settle, flows, seen)
        clock.lap("fine_stamp")
        if resume:
            state_reads, state_code = reads.making_fingerprint(made), record.code()
            surface_resume.kept_beside(beside, resume.kind(), lambda: resume.save(key, state, parts, reads=state_reads, code=state_code), resume.path())
            log("  the fine grid: the rooms stamped and the mountains' field kept%s (%s)" % (" beside the step" if beside else "", key[:12]))
    else:
        log("  the fine grid: the rooms stamped and the mountains' field read back (%s, the same code and inputs)" % key[:12])
    clock.lap("kept")
    # one path for a state made and one read back: what fine_stamp() hands the surface goes into `solved` here alone
    if solved is not None:
        solved.update(state["solved"])
        solved["banks"] = bank_rooms([spec["id"] for spec in state["specs"]], rooms, {i for pair in flows or () for i in pair}, set(solved.get("silent") or ()))
    coarse, specs, extra, settled, left_out_floor, fine, info, overlaps, mountain_report = (state[k] for k in (
        "coarse", "specs", "extra", "settled", "left_out_floor", "fine", "info", "overlaps", "mountain_report"))
    deathtraps, waded = set(state["deathtraps"]), state["waded"]
    if fine is None:
        return None, info, overlaps, {"rooms": len(specs), "mean_of_the_land_floor": left_out_floor, "overlaps": 0, **settled}, extra, None
    from bake.shared import snapshots
    snapshots.probe("fine_field.stamped", fine, "the rooms stamped and the mountains' field, before the surface")
    for_surface = None
    if solved and solved.get("mode") not in (None, "off"):
        solved["waded"] = waded
        for_surface = {"specs": specs, "deathtraps": deathtraps, "coarse": coarse}
    log(clock.line("fine_stage"))
    kinds = collections.Counter(letter for entry in info.values() for letter in entry["sides"])
    report = {"rooms": len(specs), "mean_of_the_land_floor": left_out_floor, "overlaps": len(overlaps),
              "side_letters": dict(sorted(kinds.items()))}
    report.update(settled)
    report["mountain"] = mountain_report
    return fine, info, overlaps, report, extra, for_surface
