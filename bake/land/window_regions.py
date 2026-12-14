from bake.inputs import hand_layers
from bake.land import house_solve, landform_field, settle_rows, solve_regions
from bake.land.handed_paths import handed_paths
from bake.land.reads_before_windows import reads_before_windows
from bake.land.story import overlay_ids, story_hand
from bake.land.window_leave import window_leave
from bake.land.window_shared import window_shared


def window_regions(ctx, rooms, body, solve):
    """The solve's windows begun (solve_regions.Regions); with --tile-pieces each is this pass's own piece of the store, read back where
    its key and its reads hold."""
    args, kept = ctx.args, {}
    step = solve_regions.step_of(args)
    if step:
        from bake.inputs import area_masks
        from bake.shared import step_pieces
        from bake.shared.store import Store, store_path
        store = Store(store_path())
        shared = dict(
            window_shared(ctx),
            area_masks=[(k, bytes(h).hex()) for _kind, k, h in store.reader().hashes((area_masks.KIND,))],
            house_lines=house_solve.lines(),
            small_inputs=step_pieces.kinds_digest((step_pieces.TERRAIN_FACT, step_pieces.TERRAIN_FACT_AREA, step_pieces.RELIEF, step_pieces.FACT)),
        )
        kept = {"step": step, "store": store, "keys": solve_regions.window_keys(
            solve_regions.blocks(rooms, body), rooms, body, landform_field.load(args.out), shared,
            hand_layers.solve_rooms(overlay_ids(rooms, args.map)), settle_rows.solve_part(getattr(ctx, "settle", None)), ctx.spaces,
            [] if args.no_story else story_hand(args.statements, rooms)[0],
            [[row["space"]] + list(row.get("also") or ()) for row in hand_layers.gems() if row.get("space")])}
    return solve_regions.Regions(solve, ctx, rooms, body, before=reads_before_windows(ctx), leave=window_leave(args), names=handed_paths(ctx), **kept)
