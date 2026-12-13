"""The rooms the cave shell draws and the frames it bakes (its waves), release step 6c: put as pieces, `shell_room` (key room, value its frame) and
`shell_frame` (key frame, value its place in the waves' order), writer cave_shell_members. record_of() is the one reader: the ways (bake/ways/land_ways.py,
seat_pieces.py) place the shell's rooms by their rock's rule, the frames' land (bake/side_pieces/frame_land.py) lays the frames by it.

    python3 -m bake.cave_shell.shell_members --edges=FILE [--map=FILE] [--store=FILE]
"""
import argparse
import json

from bake.cave_shell import masonry, rooms as room_data, step

ROOM = "shell_room"
FRAME = "shell_frame"
KINDS = (ROOM, FRAME)
BY = "cave_shell_members"


def members(edges_path, map_path=None):
    """({room: frame} of every room the cave shell draws (rooms.frame_rooms() of every frame it bakes), [the frames it bakes (step.wave_frames()),
    in the waves' order]) from this bake's edge table."""
    resolved_map = map_path or room_data.default_map()
    table, names = (edges_path, room_data.read_map(resolved_map)) if isinstance(edges_path, dict) else room_data.sources(edges_path, resolved_map)
    with open(step.PILOT) as handle:
        pilot = json.load(handle)
    forms, chambers = masonry.forms(map_path), masonry.chambers(map_path)
    frames = list(step.wave_frames(table=table))
    out = {}
    for frame in frames:
        rows = (table.get("frames", {}).get(frame) or {}).get("rooms")
        if rows:
            out.update((k, frame) for k, r in room_data.frame_rooms(table, rows, names, pilot, forms, chambers).items() if r.shell)
    return out, frames


def record(rooms, frames):
    return {"rooms": sorted(rooms, key=lambda k: (len(k), k)), "frames": list(frames)}


def shell_record(edges_path, map_path=None):
    """{"rooms": the rooms the cave shell draws, sorted, "frames": the frames it bakes in the waves' order} of members()."""
    return record(*members(edges_path, map_path))


def put(tx, rooms, frames):
    from bake.ways import way_records
    way_records.put_kind(tx, ROOM, {rid: {"frame": fid} for rid, fid in rooms.items()}, BY)
    return way_records.put_kind(tx, FRAME, {fid: {"order": at} for at, fid in enumerate(frames)}, BY)


def record_of(tx):
    """The shell's record as the pieces hold it: {"rooms", "frames"} as shell_record()."""
    frames = tx.all(FRAME)
    return record(tx.keys(ROOM), sorted(frames, key=lambda fid: frames[fid]["order"]))


def read(store_path):
    from bake.shared.store import Store
    store = Store(store_path, create=False)
    try:
        return record_of(store.reader())
    finally:
        store.close()


def put_step(store, edges_path, map_path=None):
    rooms, frames = members(edges_path, map_path)
    with store.tx() as tx:
        before = dict(tx.puts)
        after = put(tx, rooms, frames)
    return len(rooms), len(frames), {k: after[k] - before.get(k, 0) for k in after}


def main(argv=None):
    ap = argparse.ArgumentParser(description="The rooms the cave shell draws and the frames it bakes, put as pieces (shell_room, shell_frame).")
    ap.add_argument("--edges", default=None)
    ap.add_argument("--map", default=None)
    ap.add_argument("--store", default=None)
    args = ap.parse_args(argv)
    from bake.shared.store import Store, store_path
    resolved_store = args.store or store_path()
    edges_source = args.edges
    if edges_source is None:
        from bake.edge_land import transform_edge_land
        edges_source = transform_edge_land.load_answered(args.map or room_data.default_map(), store_file=resolved_store)
    store = Store(resolved_store)
    try:
        rooms, frames, moved = put_step(store, edges_source, args.map)
    finally:
        store.close()
    print("cave shell: %d shell rooms in %d frames; pieces %d changed, %d the same, %d removed" % (
        rooms, frames, moved["changed"], moved["same"], moved["removed"]))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
