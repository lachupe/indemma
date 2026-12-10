"""The rooms the cave shell draws and the frames it bakes (its waves), written by the release at step 6c: {"rooms": [...], "frames": [...]}. The way bake reads
the rooms (bake/steps/bake_ways.gd --shell-rooms), the world bake keeps the file in its folder for the frames' land (bake/side_pieces/frame_land.py).

    python3 -m bake.cave_shell.shell_members --edges=FILE [--map=FILE] --out=FILE
"""
import argparse
import json

from bake.cave_shell import masonry, rooms as room_data, step


def shell_record(edges_path, map_path=None):
    """{"rooms": the rooms the cave shell draws (rooms.frame_rooms() of every frame it bakes), sorted, "frames": the frames it bakes (step.wave_frames()),
    in the waves' order}: what bake/steps/bake_ways.gd places by their rock's rule (WayRules.shell_placed()) and bake/side_pieces/frame_land.py lays
    the frames' land by, from this bake's edge table."""
    table, names = room_data.sources(edges_path, map_path or room_data.default_map())
    with open(step.PILOT) as handle:
        pilot = json.load(handle)
    forms, chambers = masonry.forms(map_path), masonry.chambers(map_path)
    frames = list(step.wave_frames(table=table))
    out = set()
    for frame in frames:
        rows = (table.get("frames", {}).get(frame) or {}).get("rooms")
        if rows:
            out.update(k for k, r in room_data.frame_rooms(table, rows, names, pilot, forms, chambers).items() if r.shell)
    return {"rooms": sorted(out, key=lambda k: (len(k), k)), "frames": frames}


def main():
    from bake.shared import step_record
    step_record.begin()
    ap = argparse.ArgumentParser(description="The rooms the cave shell draws (the way bake's --shell-rooms).")
    ap.add_argument("--edges", required=True)
    ap.add_argument("--map", default=None)
    ap.add_argument("--out", required=True)
    args = ap.parse_args()
    record = shell_record(args.edges, args.map)
    with open(args.out, "w", encoding="utf-8") as handle:
        json.dump(record, handle)
    print("cave shell: %d shell rooms in %d frames -> %s" % (len(record["rooms"]), len(record["frames"]), args.out))


if __name__ == "__main__":
    main()
