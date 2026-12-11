import json
import os
import sys
import time

from bake.inputs.spaces import way_in_of
from bake.land import house_solve, land_lay, landform_field, sea_cliffs, solve_regions, water_falls
from bake.land.arda import heights_of
from bake.land.knowledge import LAYER_DEFAULTS, load_layer
from bake.land.readings import READINGS_DEFAULTS, load_reading_facts, readings_settings
from bake.land.room_heights import exit_edges, flat_clusters, main_body, room_heights
from bake.land.story import STORY_CAP, overlay_ids, story_begin, story_enforce
from bake.land.window_regions import window_regions
from bake.shared import hand_layer_files, snapshots, solver, stage_clocks
from bake.shared.common import PROJECT, env, log
from bake.side_plan import side_hand
from bake.sockets import gem_nodes


def solve_stage(ctx, region=None):
    """The rooms' heights: the main body, the knowledge layer, the readings, the story's solve, and the record that land_lay's
    laid() and blended() lay them on the land with. Every room of the main body takes its heights from its block's window
    (bake/land/solve_regions.py: the same solve over the rooms drawn in the window only, in forked workers), so an edit moves no room outside the blocks round it; the
    whole-map solve beside them gives the stage's reports and everything else it hands on. `region` (a block): this call is one
    window's solve, which returns its heights after the story's solve and stops."""
    (args, started, story_shifts, recipe, dem_path, gis_root, rooms, spaces, spaces_source, paths, moved, shaped, arda, box, grid,
     mark) = (
        ctx.args, ctx.started, ctx.story_shifts, ctx.recipe, ctx.dem_path, ctx.gis_root, ctx.rooms, ctx.spaces, ctx.spaces_source,
        ctx.paths, ctx.moved, ctx.shaped, ctx.arda, ctx.box, ctx.grid, ctx.mark)
    clock, story_solves = stage_clocks.Laps(), []
    log("drawing Arda")
    heights = recipe["heights"]
    sea = heights["sea_value"]
    curve = heights["height_curve"]

    small_pixels = snapshots.Pixels(arda["small"])

    def prior_of(x, y):
        return land_lay.prior_at(grid, small_pixels, sea, curve, x, y)

    body, groups = main_body(rooms, heights["displaced_cut"])
    log("  the map's main body: %d of %d rooms; %d patches drawn away from it" % (len(body), len(rooms), groups - 1))
    regions = None
    if region is not None:
        body = solve_regions.window_body(rooms, body, region)
    elif solve_regions.REGION_CELLS:
        regions = window_regions(ctx, rooms, body, solve_stage)
    clock.lap("main_body")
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
        try:
            value = json.loads(value)
        except ValueError:
            pass
        recipe.setdefault("facts", {}).setdefault("areas", {}).setdefault(area_name, {})[setting] = value
    layer = load_layer(rooms, args.map, wanted, {"areas": args.pandora_areas, "match": args.pandora_match,
                                                 "facts": args.facts, "hand": args.facts_hand, "relief": args.relief}, recipe)
    drafts = [area["name"] for area in layer["areas"] if area["draft"]]
    if drafts and os.path.realpath(args.out) == os.path.realpath(os.path.join(PROJECT, "data", "world")):
        sys.exit("%s is a draft: its land is never written into data/world; name another --out" % ", ".join(drafts))
    in_spaces = set(left_out)
    left_out |= layer["absent"]; house_rooms, solve_spaces, solve_out = house_solve.held(spaces, left_out, layer["absent"], rooms=rooms, ids=(keys_of := overlay_ids(rooms, args.map))); all_spaces, spaces, left_out = spaces, solve_spaces, solve_out
    way_in = way_in_of(spaces)
    story, (bed_nodes, stand_in, solve_body) = None, gem_nodes.enter(rooms, spaces, body, left_out, log)
    clock.lap("layer")
    id_of_key = None
    if not args.no_story:
        id_of_key = keys_of
        settle_doc = {}
        if args.settle:
            with open(args.settle) as handle:
                settle_doc = json.load(handle)
        story = story_begin(rooms, solve_body, solve_out, args.statements, hand_layer_files.OVERLAYS, id_of_key,
                            settle_doc.get("storeys"), settle_doc.get("fall_cells") or [], [(f["top"], f["foot"], f["drop"], f["basis"]) for f in water_falls.bake_water_falls(rooms, id_of_key)], [t["members"] for t in landform_field.load(args.out).canyons], stand_in=stand_in, way_in=way_in,
                            under_rivers={str(row[0]) for row in settle_doc.get("under") or []})
        if args.settle:
            story["settle_floors"] = set(settle_doc.get("bridges") or []) | set(settle_doc.get("decks") or {})
        log("  the story: %d ways up and down in the world frame (%d stacked), %d rooms off storey 0 for a reason, %d put on storey 0, "
            "%d statements, %d chasm edges, %d waterfall edges, %d elevation steps (%d unpaired); %d rooms squeezed into halves, %d kept for an occupied cell" % (
                len(story["links"]), story["stacked_links"], len(story["storeys"]), len(story["dropped"]), len(story["statements"]),
                story["fall_edges"], len(story["water_fall_edges"]), story["clues"],
                len(story["unpaired"]), len(story["squeezed"]), len(story["occupied"])))
    log("  the knowledge layer: %s%s" % (", ".join("%s (%s%s)" % (area["name"], area["kind"], ", a draft" if area["draft"] else "")
                                                   for area in layer["areas"]) or "no area applied",
                                         "; not applied: " + ", ".join(sorted(layer["report"]["not_applied"])) if layer["report"]["not_applied"] else ""))
    clock.lap("story_begin")
    overrides = {}
    for item in args.readings_set:
        key, _, value = item.partition("=")
        if key not in READINGS_DEFAULTS:
            sys.exit("--readings-set: heights.readings has no setting %r" % key)
        try:
            overrides[key] = json.loads(value)
        except ValueError:
            overrides[key] = value
    reading_options = readings_settings(heights, overrides)
    readings = None
    if args.readings != "off":
        if args.readings is not None and reading_options["mode"] == "off" and "mode" not in overrides:
            reading_options["mode"] = "soft"
        if reading_options["mode"] != "off":
            path = args.readings or os.path.join(PROJECT, "data", "world", "reading_facts.json")
            readings = gem_nodes.rekey_facts(load_reading_facts(rooms, args.map, path, args.facts_hand, reading_options), stand_in)
            log("  the readings' heights in the first solve: %d facts of %s, mode %s, weight %g, anchor %g, cap %g" % (
                len(readings["facts"]), path, reading_options["mode"], reading_options["weight"], reading_options["anchor"],
                reading_options["cap"]))
    clock.lap("readings_load")
    rh_clock, story_clock = stage_clocks.Laps(), stage_clocks.Laps()
    if regions is None:
        height, neighbours, height_report, solve = room_heights(rooms, heights, prior_of, solve_body - solve_out, layer["absent"], layer, readings, landform_field.load(args.out), stand_in, way_in,
                                                                clock=rh_clock)
        rh_height = dict(height) if region is not None else None
        hill_lifted = solve.pop("hill_lifted")
        clock.lap("room_heights")
        log(rh_clock.line("room_heights"))
        if "readings" in height_report:
            r = height_report["readings"]
            log("  readings: %d exits rewired, %d orders taken (%d made edges); orders after the solve %s, at the end %s; "
                "%d rooms moved 0.05 or more (p90 %.2f, max %.2f, %d at the cap)" % (
                    r["exits"]["wires_changed"], r["orders"]["taken"], r["orders"]["made_edges"], r["orders"]["after_the_solve"],
                    r["orders"]["at_the_end"], r["moved"]["rooms"], r["moved"]["p90"], r["moved"]["max"], r["moved"]["at_the_cap"]))
        story_clock = stage_clocks.Laps()
        solve["sea_cliffs"] = (side_hand.sea_cliffs(args.map), float(heights["height_curve"][0][1])); story_solved = story_enforce(story, rooms, height, neighbours, solve, solve_spaces, body, solve_out, story_shifts, clock=story_clock, solves=story_solves) if story is not None else None  # noqa: E702
        clock.lap("story_enforce")
        solver.on_grid(height)
        if solve.get("first") is not None:
            solver.on_grid(solve["first"])
        if region is not None:
            return dict(solve_regions.window_payload(height, rh_height, neighbours, height_report, solve, story, story_solved), hill_lifted=hill_lifted)
    else:
        land = landform_field.load(args.out)
        height, rh_height, neighbours, height_report, solve, story_solved = solve_regions.merged(rooms, regions.take(), story, len(land.hills))
        members = solve_body - solve_out
        ids = [i for i, r in rooms.items() if r["z"] == 0 and i in members and i not in layer["absent"]]
        in_areas = set().union(*[area["mask"] for area in layer["surface"]]) if layer and layer.get("surface") else set()
        for area in (layer["surface"] if layer and layer.get("surface") else []):
            if area["settings"]["prior"] == "relief" and area.get("relief"):
                in_areas |= set(area["relief"]["ring"])
        order = ids + [i for i, r in rooms.items() if r["z"] == 0 and i not in members and i not in layer["absent"]]
        height, rh_height = solve_regions.in_key_order(height, order), solve_regions.in_key_order(rh_height, order)
        for name in ("first", "first_solve"):
            solve[name] = solve_regions.in_key_order(solve[name], ids)
        if story is not None:
            for name in ("solved", "held_why"):
                story[name] = solve_regions.in_key_order(story[name], list(story["land"]))
        edges, raised_pair = exit_edges(rooms, ids, set(ids), stand_in, way_in)
        limits_index = {pair: n for n, pair in enumerate(edges)}
        solve["limits"] = solve_regions.in_order(solve["limits"], limits_index)
        for name in ("faces", "canyon_faces", "faces_across", "drops_across"):
            solve[name] = sorted(solve[name])
        solve["sea_cliffs"] = (side_hand.sea_cliffs(args.map), float(heights["height_curve"][0][1]))
        if story is not None:
            base = {i: rh_height[i] for i in story["land"] if i in rh_height and i not in (solve.get("silent") or {})}
            sea_cliffs.story_rows(solve, rooms, base)
            clusters = flat_clusters(rooms, rh_height, body, solve_out)
            story["cluster_of"] = {room: index for index, (group, _) in enumerate(clusters) for room in group}
            story["guarantees"] = solve_regions.order_guarantees(
                story["guarantees"], limits_index, {(x, y): n for n, (x, y, *_) in enumerate(story.get("water_fall_edges") or ())},
                {(u, l): n for n, (u, l, *_) in enumerate(solve["sea_cliff_rows"])})
        solve_regions.recount(height_report, rh_height, solve["limits"], ids, in_areas)
        height_report["detached_rooms"] = sum(1 for i, r in rooms.items() if r["z"] == 0 and i not in layer["absent"]) - len(ids)
        height_report["evidence"] = {"words": sum(1 for e in edges.values() if e["word"]), "climb": sum(1 for e in edges.values() if e["climb"]),
                                     "fall": sum(1 for e in edges.values() if e["fall"]), "flow": sum(1 for e in edges.values() if e["flow"]),
                                     "raised_pairs_left_to_the_client": len(raised_pair),
                                     "by_window": {name: row.get("evidence") for name, row in height_report["by_window"].items()}}
        if layer["absent"]:
            height_report["rooms_of_local_space_areas"] = len(layer["absent"])
        clock.lap("regions")
        log("  the heights by regions (blocks of %d cells, windows %d cells wider each side): %d blocks, %d solved, %d read back" % (
            solve_regions.REGION_CELLS, solve_regions.HALO_CELLS, len(regions.blocks), len(regions.solving), len(regions.reused)))
    height_report["groups"] = groups; height_report["hills"] = solve["hills"]; height_report["canyons"] = solve["canyons"]
    solve["beds"] = gem_nodes.strip(bed_nodes, rooms, height, neighbours, solve, story); solve["house_rooms"], solve["house_spaces"] = house_rooms, all_spaces
    clock.lap("strip")
    if story is not None:
        log(story_clock.line("story_enforce") + "; story_solve calls (sweeps, rounds): %s" % story_solves)
    log(clock.line("solve stage"))
    if story is not None and "by_window" in story_solved:
        height_report["story"] = story_solved
        log("  the story's solve, by window: %s; %d rooms stopped at the cap (%.1f)" % (", ".join(
            "%s %d moved" % (name, row["moved"]) for name, row in story_solved["by_window"].items()), len(story_solved["capped"]), STORY_CAP))
        if env("BAKE_STOP_AFTER") == "story":
            return 0
    elif story is not None:
        log("  the story's solve: %d inequalities, %d unions, %d rooms moved 0.05 or more (median %.2f, p90 %.2f, max %.2f), %d sweeps in %d rounds; "
            "steps over their limit %s; kernel %s%s" % (story_solved["inequalities"], story_solved["unions"], story_solved["moved"], story_solved["median_move"],
                                           story_solved["p90_move"], story_solved["max_move"], story_solved["sweeps"], story_solved["rounds"],
                                           story_solved["steps_over_their_limit"], story_solved["kernel"],
                                           (" (" + story_solved["kernel_why"] + ")") if story_solved.get("kernel_why") else ""))
        height_report["story"] = story_solved
        if story_solved.get("near_ties"):
            log("  near ties: %d walked steps within %.4f of their limit, kept as on it (solver.STEP_BAND, ADR 0260)" % (
                story_solved["near_ties"]["steps"], story_solved["near_ties"]["band"]))
        log("  the story's cap (%.1f, the automatic rules only; none on the rooms a hand statement names): %d rooms stopped at it%s" % (
            STORY_CAP, len(story_solved["capped"]), (": " + ", ".join("%s wanted %.2f got %.2f" % (c["room"], c["wanted"], c["got"]) for c in story_solved["capped"][:12])) if story_solved["capped"] else ""))
        log("  after the solve %d inequalities are short; the shortest (upper, lower, by): %s" % (story_solved["short_after_the_solve"], story_solved["shortest"]))
        if env("BAKE_STOP_AFTER") == "story":
            return 0
    log("  %d rooms, steps median %.2f p99 %.2f (%.0fs)" % (height_report["rooms"], height_report["steps"]["median"],
                                                          height_report["steps"]["p99"], time.time() - started))
    log("baking the textures")
    cells_x, cells_y = box["east"] - box["west"] + 1, box["north"] - box["south"] + 1
    texels = heights["texels_per_room"]
    width, rows = cells_x * texels, cells_y * texels
    level = arda["level"]
    level_pixels = level.load()
    prior = heights_of(level, recipe).ravel().tolist()
    shaping = set(heights["shaping_terrain"])
    height_report["left_out_rooms"] = len(left_out)
    height_report["moved_rooms"] = moved
    height_report["spaces"] = len(spaces)
    height_report["sized_rooms"] = shaped

    land_inputs = land_lay.LandInputs(
        rooms=rooms, body=body, left_out=solve_out, spaces=solve_spaces, spaces_source=spaces_source, paths=paths, shaping=shaping, box=box,
        texels=texels, width=width, rows=rows, prior=prior, blend_rooms=heights["blend_rooms"], follow_rooms=heights.get("follow_rooms", 1),
        follow_share=heights.get("follow_share", 0.97), grid=grid, small=small_pixels, sea=sea, curve=curve)
    mark("solve")
    (ctx.heights, ctx.curve, ctx.prior, ctx.shaping, ctx.body, ctx.left_out, ctx.in_spaces, ctx.layer, ctx.story,
     ctx.id_of_key, ctx.height, ctx.neighbours, ctx.height_report, ctx.solve, ctx.texels, ctx.width, ctx.rows, ctx.spaces,
     ctx.land_inputs) = (
        heights, curve, prior, shaping, body, left_out, in_spaces, layer, story, id_of_key, height, neighbours,
        height_report, solve, texels, width, rows, spaces, land_inputs)
