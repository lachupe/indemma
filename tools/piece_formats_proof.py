#!/usr/bin/env python3
"""Proof 0 (FEAT.516 Wave 0): join(split(f)) == f for every bake output of bake/manifest.py OUTPUTS (bake/piece_formats.py).

    tools/piece_formats_proof.py --folder DIR [--folder DIR ...] [--out TABLE.md] [--only NAME ...]

Each output is taken from the first folder that holds it (a release's data/world, then a kept release's land folder for the outputs kept
only in the bake's folder). A row of the table is written as each file is done: file, folder, format, codec, unit, pieces, largest piece,
equal, seconds. Exit 1 when any file does not come back byte for byte."""
from __future__ import annotations

import argparse
import json
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake import manifest, piece_formats  # noqa: E402


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--folder", action="append", required=True)
    ap.add_argument("--out")
    ap.add_argument("--only", nargs="*")
    args = ap.parse_args(argv)
    names = sorted(args.only or manifest.OUTPUTS)
    out = open(args.out, "w") if args.out else None

    def line(text):
        print(text, flush=True)
        if out:
            out.write(text + "\n")
            out.flush()
    line("| file | folder | format | codec | unit | pieces | largest | equal | seconds |")
    line("|---|---|---|---|---|---|---|---|---|")
    bad = 0
    for name in names:
        where = next((k for k, f in enumerate(args.folder) if os.path.exists(os.path.join(f, name))), None)
        if where is None:
            line("| %s | - | - | - | - | - | - | missing | - |" % name)
            continue
        path = os.path.join(args.folder[where], name)
        with open(path, "rb") as handle:
            data = handle.read()
        t0 = time.time()
        pieces = piece_formats.split(data, name)
        again = piece_formats.join(pieces)
        seconds = time.time() - t0
        meta = json.loads(pieces[piece_formats.FORMAT])
        equal = again == data
        bad += not equal
        codec = meta.get("codec", {})
        codec_text = codec.get("codec", "-") + ("" if "level" not in codec else " %s" % codec["level"]) + (" mt%d" % codec["workers"] if codec.get("workers") else "")
        fmt = meta["format"] + ("" if meta["format"] != "whole" else " (%s)" % meta.get("why"))
        unit = piece_formats.UNITS[meta["format"]]
        line("| %s | %d | %s | %s | %s | %d | %d | %s | %.1f |" % (name, where, fmt, codec_text, unit, len(pieces) - 1,
                                                                 max(len(v) for k, v in pieces.items() if k != piece_formats.FORMAT),
                                                                 "yes" if equal else "NO", seconds))
    if out:
        out.close()
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
