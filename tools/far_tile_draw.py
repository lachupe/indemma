#!/usr/bin/env python3
import argparse
import os
import shutil
import sys
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.far import far_levels  # noqa: E402
from bake.shared import world_io  # noqa: E402


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--in", dest="input_dir", required=True)
    parser.add_argument("--store", required=True)
    parser.add_argument("--out", required=True)
    parser.add_argument("--work", required=True)
    parser.add_argument("--far", required=True)
    args = parser.parse_args()

    def say(text):
        print(text, flush=True)

    os.makedirs(args.work, exist_ok=True)
    copy = os.path.join(args.work, "pieces.sqlite")
    shutil.copyfile(args.store, copy)
    os.environ["MUME_BAKE_STORE"] = copy
    handed = far_levels.Handed(world_io.WorldFolder(args.input_dir))
    pieces = far_levels.Pieces(args.input_dir, None)
    reads = far_levels.reads_of(handed, pieces, far_levels.picture_sums())
    key = tuple(int(part) for part in args.far.split(","))
    folder = os.path.join(args.work, "draw")
    os.makedirs(folder, exist_ok=True)
    started = time.monotonic()
    drawn = far_levels.draw_step(reads, [key], far_levels.GodotDraw(args.input_dir, pieces.files, say), folder, None, say)
    say("draw_step wall time %.1f s" % (time.monotonic() - started))
    data = drawn.get(key)
    say("far tile %s: %s bytes" % (key, None if data is None else len(data)))
    if data is not None:
        os.makedirs(args.out, exist_ok=True)
        with open(os.path.join(args.out, "far_%s.bin" % "_".join(str(part) for part in key)), "wb") as handle:
            handle.write(data)


if __name__ == "__main__":
    try:
        main()
    finally:
        for left in sys.argv:
            if left.startswith("--work="):
                shutil.rmtree(left.split("=", 1)[1], ignore_errors=True)
