import time

from bake.land import land_lay, sea_cliffs, solve_prepare, solve_regions
from bake.land.arda import heights_of
from bake.land.room_heights import exit_edges, flat_clusters, main_body
from bake.land.story import STORY_CAP
from bake.land.window_regions import window_regions
from bake.shared import snapshots, stage_clocks
from bake.shared.common import env, log
from bake.side_plan import side_hand
from bake.sockets import gem_nodes


def solve_stage(ctx):
    """The rooms' heights: the main body, what they are solved from (solve_prepare.begin(): the knowledge layer, the story begun, the readings), and
    the record that land_lay's laid() and blended() lay them on the land with. Every room of the main body takes its heights from its block's
    window (bake/land/solve_regions.py), a problem of its own rooms solved in a forked worker (solve_prepare.solved_window()), so an edit moves no
    room outside the blocks round it; the stage puts the windows together and hands on what the later stages take."""
    (args, started, recipe, rooms, spaces_source, paths, moved, shaped, arda, box, grid, mark) = (
        ctx.args, ctx.started, ctx.recipe, ctx.rooms, ctx.spaces_source, ctx.paths, ctx.moved, ctx.shaped, ctx.arda, ctx.box, ctx.grid, ctx.mark)
    clock = stage_clocks.Laps()
    log("drawing Arda")
    heights = recipe["heights"]
    sea = heights["sea_value"]
    curve = heights["height_curve"]
    small_pixels = snapshots.Pixels(arda["small"])
    body, groups = main_body(rooms, heights["displaced_cut"])
    log("  the map's main body: %d of %d rooms; %d patches drawn away from it" % (len(body), len(rooms), groups - 1))
    regions = window_regions(ctx, rooms, body, lambda mine, block: solve_prepare.solved_window(mine, body, block))
    clock.lap("main_body")
    all_spaces = ctx.spaces
    begun = solve_prepare.begin(ctx, body, clock)
    layer, story, spaces, solve_out = begun.layer, begun.story, begun.spaces, begun.solve_out
    height, rh_height, neighbours, height_report, solve, story_solved = solve_regions.merged(rooms, regions.take(), story, len(begun.land.hills))
    members = begun.solve_body - solve_out
    ids = [i for i, r in rooms.items() if r["z"] == 0 and i in members and i not in layer["absent"]]
    in_areas = set().union(*[area["mask"] for area in layer["surface"]])
    for area in layer["surface"]:
        if area["settings"]["prior"] == "relief" and area.get("relief"):
            in_areas |= set(area["relief"]["ring"])
    order = ids + [i for i, r in rooms.items() if r["z"] == 0 and i not in members and i not in layer["absent"]]
    height, rh_height = solve_regions.in_key_order(height, order), solve_regions.in_key_order(rh_height, order)
    for name in ("first", "first_solve"):
        solve[name] = solve_regions.in_key_order(solve[name], ids)
    if story is not None:
        for name in ("solved", "held_why"):
            story[name] = solve_regions.in_key_order(story[name], list(story["land"]))
    edges, raised_pair = exit_edges(rooms, ids, set(ids), gem_nodes.seen_table(rooms, ids, begun.stand_in), begun.way_in)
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
    solve["beds"] = gem_nodes.strip(begun.beds, rooms, height, neighbours, solve, story)
    solve["house_rooms"], solve["house_spaces"] = begun.house_rooms, all_spaces
    clock.lap("strip")
    log(clock.line("solve stage"))
    if story is not None:
        height_report["story"] = story_solved
        log("  the story's solve, by window: %s; %d rooms stopped at the cap (%.1f)" % (", ".join(
            "%s %d moved" % (name, row["moved"]) for name, row in story_solved["by_window"].items()), len(story_solved["capped"]), STORY_CAP))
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
    height_report["left_out_rooms"] = len(solve_out)
    height_report["moved_rooms"] = moved
    height_report["spaces"] = len(spaces)
    height_report["sized_rooms"] = shaped

    land_inputs = land_lay.LandInputs(
        rooms=rooms, body=body, left_out=solve_out, spaces=spaces, spaces_source=spaces_source, paths=paths, shaping=shaping, box=box,
        texels=texels, width=width, rows=rows, prior=prior, blend_rooms=heights["blend_rooms"], follow_rooms=heights.get("follow_rooms", 1),
        follow_share=heights.get("follow_share", 0.97), grid=grid, small=small_pixels, sea=sea, curve=curve)
    mark("solve")
    (ctx.heights, ctx.curve, ctx.prior, ctx.shaping, ctx.body, ctx.left_out, ctx.in_spaces, ctx.layer, ctx.story,
     ctx.id_of_key, ctx.height, ctx.neighbours, ctx.height_report, ctx.solve, ctx.texels, ctx.width, ctx.rows, ctx.spaces,
     ctx.land_inputs) = (
        heights, curve, prior, shaping, body, solve_out, begun.in_spaces, layer, story, begun.id_of_key, height, neighbours,
        height_report, solve, texels, width, rows, spaces, land_inputs)
