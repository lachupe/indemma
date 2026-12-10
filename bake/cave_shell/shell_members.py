"""The rooms the cave shell draws, written by the release at step 6c for the way bake (bake/steps/bake_ways.gd --shell-rooms).

    python3 -m bake.cave_shell.shell_members --edges=FILE [--map=FILE] --out=FILE
"""
import argparse
import json

from bake.cave_shell import masonry, rooms as room_data, step


def shell_members(edges_path, map_path=None):
    """The rooms the cave shell draws (rooms.frame_rooms() of every frame it bakes, step.wave_frames()), sorted: what
    bake/steps/bake_ways.gd places by their rock's rule (WayRules.shell_placed()), from this bake's edge table."""
    table, names = room_data.sources(edges_path, map_path or room_data.default_map())
    with open(step.PILOT) as handle:
        pilot = json.load(handle)
    forms, chambers = masonry.forms(map_path), masonry.chambers(map_path)
    out = set()
    for frame in step.wave_frames(table=table):
        rows = (table.get("frames", {}).get(frame) or {}).get("rooms")
        if rows:
            out.update(k for k, r in room_data.frame_rooms(table, rows, names, pilot, forms, chambers).items() if r.shell)
    return sorted(out, key=lambda k: (len(k), k))


def main():
    ap = argparse.ArgumentParser(description="The rooms the cave shell draws (the way bake's --shell-rooms).")
    ap.add_argument("--edges", required=True)
    ap.add_argument("--map", default=None)
    ap.add_argument("--out", required=True)
    args = ap.parse_args()
    members = shell_members(args.edges, args.map)
    with open(args.out, "w", encoding="utf-8") as handle:
        json.dump(members, handle)
    print("cave shell: %d shell rooms -> %s" % (len(members), args.out))


if __name__ == "__main__":
    main()
