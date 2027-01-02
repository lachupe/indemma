from __future__ import annotations

import argparse
import os
import subprocess
import sys

from bake.shared import dirty, keyed_table, manifest, paths

STEP = "wall_facts"
OUT = "wall_facts.bin"
HARNESS = "bake/wall_facts/produce.gd"
SAID = "wall facts: "
LOG_LINES = 25


def command(map_path, out):
    return ["tools/godot_slot.sh", "./run.sh", "--headless", "--script", "res://" + HARNESS, "--", "--map=%s" % map_path, "--out=%s" % out]


def run(world, map_path, out, say=print):
    target = os.path.join(os.path.abspath(out), OUT)
    with paths.handover(STEP) as folder:
        parts, log = os.path.join(folder, "parts"), os.path.join(folder, "godot.log")
        env = keyed_table.godot_env(parts, dict(os.environ, MUME_WORLD_FINE=os.path.realpath(world)))
        with open(log, "w", encoding="utf-8") as handle:
            code = subprocess.call(command(map_path, target), cwd=manifest.PROJECT, env=env, stdout=handle, stderr=subprocess.STDOUT)
        with open(log, encoding="utf-8", errors="replace") as handle:
            lines = handle.read().splitlines()
        if code or not os.path.isfile(target):
            raise SystemExit("wall facts: Godot exited %d:\n  %s" % (code, "\n  ".join(lines[-LOG_LINES:])))
        try:
            keyed_table.hand(keyed_table.godot_parts(parts, 1))
        except keyed_table.PartsLost as lost:
            raise SystemExit("wall facts: %s" % lost) from lost
    for line in lines:
        if line.startswith(SAID):
            say(line)


def main(argv=None):
    parser = argparse.ArgumentParser(prog="python3 -m bake.wall_facts.produce",
                                     description="What every room's walls are made of while nothing is found, by the game's own rules in one Godot run (8r).")
    parser.add_argument("world")
    parser.add_argument("--map", required=True)
    parser.add_argument("--out", required=True)
    args = parser.parse_args(argv)
    dirty.stop_on()
    run(args.world, args.map, args.out)
    return 0


if __name__ == "__main__":
    sys.exit(main())
