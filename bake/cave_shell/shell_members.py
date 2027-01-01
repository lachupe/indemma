"""The rooms the cave shell draws and the frames it bakes (its waves), release step 6c: put as pieces, `shell_room` (key room, value its frame and
its ways' radius, cave_way_size.way_radius()) and
`shell_frame` (key frame, value its place in the waves' order), writer cave_shell_members. record_of() is the one reader: the ways (bake/ways/land_ways.py,
seat_pieces.py) place the shell's rooms by their rock's rule, the frames' land (bake/side_pieces/frame_land.py) lays the frames by it, the layout on the
final land (bake/layout_py/land_input.py) takes rooms_of().

    python3 -m bake.cave_shell.shell_members [--map=FILE] [--store=FILE]
"""
import argparse
import json

from bake.cave_shell.frame_rule import shell_takes

ROOM = "shell_room"
FRAME = "shell_frame"
KINDS = (ROOM, FRAME)
BY = "cave_shell_members"


def reads_change(tx, kind, key, since):
    """Changes to a member frame or to a frame the shell now takes must run. edge_kept only locates endpoints. The order and explicit waves are checked separately."""
    if kind == "edge_kept":
        return False
    if kind == "land_asked":
        return tx.get(kind, key) is None
    if kind == "frame":
        frame = tx.get(kind, key)
        return frame is None or tx.get(FRAME, key) is not None or shell_takes(frame)
    if kind in ("edge", "edge_land"):
        for face in key.split("|"):
            if face:
                room = face.rsplit(":", 1)[0]
                held = tx.get("edge_kept", room)
                if not held or "frame" not in held or tx.get(FRAME, held["frame"]) is not None:
                    return True
        return False
    return True


def frame_walk(table, map_path=None):
    """(the map's rooms, [the frames the shell bakes (step.wave_frames()), in the waves' order], an iterator of (frame, {id: Room}) of
    those with rows, rooms.frame_rooms(), isles.withheld()) from this bake's edge table."""
    from bake.cave_shell import isles, masonry, step
    from bake.cave_shell import rooms as room_data
    resolved_map = map_path or room_data.default_map()
    names = room_data.read_map(resolved_map)
    with open(step.PILOT) as handle:
        pilot = json.load(handle)
    forms, chambers = masonry.forms(table, map_path), masonry.chambers(table, map_path)
    frames = list(step.wave_frames(table=table))

    def walk():
        for frame in frames:
            rows = (table.get("frames", {}).get(frame) or {}).get("rooms")
            if rows:
                yield frame, isles.withheld(frame, room_data.frame_rooms(table, rows, names, pilot, forms, chambers), pilot)

    return names, frames, walk()


def members(table, map_path=None, opened=None):
    """({room: {"frame", "way"}} of every room the cave shell draws, [the frames it bakes]) of frame_walk(). `opened`: a dict that takes
    {frame: the faces the shell stands open into} (isles.opened())."""
    from bake.cave_shell import isles, step
    from bake.cave_shell import rooms as room_data
    from bake.cave_shell import tight_ways
    from bake.shared.cave_way_size import way_radius
    tight = tight_ways.tight_rooms(map_path or room_data.default_map())
    _names, frames, walked = frame_walk(table, map_path)
    out = {}
    with open(step.PILOT) as handle:
        pilot = json.load(handle)
    for frame, rooms in walked:
        faces = isles.opened(rooms, pilot) if opened is not None else []
        if faces:
            opened[frame] = faces
        out.update((k, {"frame": frame, "way": way_radius(k in tight)} | ({"way": r.way, "passage": r.passage} if r.passage else {})) for k, r in rooms.items() if r.shell)
    return out, frames


def stood(rooms):
    """{frame: its isle rooms} (isles.stood()) of members()' rooms."""
    from bake.cave_shell import isles, step
    with open(step.PILOT) as handle:
        return isles.stood(rooms, json.load(handle))


def ice_floors(table, map_path=None) -> set:
    """The ids of the rooms whose floor the cave shell draws as ice (rooms.ice_floor_rooms() over frame_walk())."""
    from bake.cave_shell import rooms as room_data
    names, _frames, walked = frame_walk(table, map_path)
    out = set()
    for frame, rooms in walked:
        out |= room_data.ice_floor_rooms(rooms, names, table["frames"][frame].get("trunks"))
    return out


def hewn_kept(frames):
    """The `frames` whose caves with worked walls keep their hewn stone beside a built room (the pilot's `hewn_kept`, side_pieces.told_of())."""
    from bake.cave_shell import step
    with open(step.PILOT) as handle:
        told = json.load(handle).get("hewn_kept", {})
    return [fid for fid in frames if fid in told]


def record(rooms, frames, stood=None, opened=None, kept=()):
    """`stood`: stood()'s, or None for a record of none. `opened`: members()'. `kept`: hewn_kept()."""
    out = {"rooms": sorted(rooms, key=lambda k: (len(k), k)), "frames": list(frames)}
    isle = sorted((k for held in (stood or {}).values() for k in held), key=lambda k: (len(k), k))
    if isle:
        out["isles"] = isle
    faces = sorted(face for held in (opened or {}).values() for face in held)
    if faces:
        out["open"] = faces
    if kept:
        out["hewn_kept"] = sorted(kept)
    passages = {k: float(row["passage"]) for k, row in sorted(rooms.items()) if row.get("passage")} if isinstance(rooms, dict) else {}
    return out | ({"passages": passages} if passages else {})


def shell_record(edges_path, map_path=None):
    """{"rooms": the rooms the cave shell draws, sorted, "frames": the frames it bakes in the waves' order, "isles": the rooms it stands
    round, where a frame has any, "passages" where told, "open": the faces it stands open into, where any, "hewn_kept": hewn_kept(), where any}
    of members()."""
    from bake.shared import world_io
    opened = {}
    rooms, frames = members(world_io.edge_table(edges_path), map_path, opened)
    return record(rooms, frames, stood(rooms), opened, hewn_kept(frames))


def put(tx, rooms, frames, stood=None, opened=None, kept=()):
    from bake.ways import way_records
    way_records.put_kind(tx, ROOM, rooms, BY)
    stood, opened = stood or {}, opened or {}
    return way_records.put_kind(tx, FRAME, {fid: {"order": at} | ({"isles": stood[fid]} if fid in stood else {}) | ({"open": opened[fid]} if fid in opened else {})
                                            | ({"hewn_kept": True} if fid in kept else {})
                                            for at, fid in enumerate(frames)}, BY)


def record_of(tx):
    """The shell's record as the pieces hold it: {"rooms", "frames"} as shell_record()."""
    frames = tx.all(FRAME)
    isle, open_into = ({fid: row[name] for fid, row in frames.items() if name in row} for name in ("isles", "open"))
    return record(tx.all(ROOM), sorted(frames, key=lambda fid: frames[fid]["order"]), isle, open_into, [fid for fid, row in frames.items() if row.get("hewn_kept")])


def rooms_of(tx):
    """{room: its ways' radius} of the rooms of record_of(), None where step 6c has put no frame: it puts one for every frame of the waves,
    rooms in it or not."""
    return way_radii(tx) if tx.keys(FRAME) else None


def way_radii(tx):
    return {rid: float(row["way"]) for rid, row in tx.all(ROOM).items()}


def read(store_path):
    from bake.shared.store import Store
    store = Store(store_path, create=False)
    try:
        return record_of(store.reader())
    finally:
        store.close()


def put_step(store, table, map_path=None):
    opened = {}
    rooms, frames = members(table, map_path, opened)
    with store.tx() as tx:
        before = dict(tx.puts)
        after = put(tx, rooms, frames, stood(rooms), opened, hewn_kept(frames))
    return len(rooms), len(frames), {k: after[k] - before.get(k, 0) for k in after}


def main(argv=None):
    ap = argparse.ArgumentParser(description="The rooms the cave shell draws and the frames it bakes, put as pieces (shell_room, shell_frame).")
    ap.add_argument("--map", default=None)
    ap.add_argument("--store", default=None)
    args = ap.parse_args(argv)
    from bake.edge_land import answered_edges
    from bake.shared.store import Store, store_path
    resolved_store = args.store or store_path()
    table = answered_edges.load_answered(store_file=resolved_store)
    store = Store(resolved_store)
    try:
        rooms, frames, moved = put_step(store, table, args.map)
    finally:
        store.close()
    print("cave shell: %d shell rooms in %d frames; pieces %d changed, %d the same, %d removed" % (
        rooms, frames, moved["changed"], moved["same"], moved["removed"]))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
