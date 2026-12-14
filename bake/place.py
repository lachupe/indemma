#!/usr/bin/env python3
"""A finished release folder into its place: `python3 -m bake.place RELEASE TARGET`.

Every output bake/shared/manifest.py OUTPUTS names (twins included) that RELEASE holds is copied into TARGET/.next/ (emptied first: a
killed place's leftovers go), then renamed into TARGET one by one, manifest.json and verified.json last; TARGET's verified.json goes
first. A crash leaves a world without its stamp, which tools/store_check.py world-pending refuses, until a release is placed whole.
TARGET's files that OUTPUTS does not name stay.
"""
from __future__ import annotations

import argparse
import os
import shutil
import sys

from bake.shared import manifest

STAMP = "verified.json"
LAST = ("manifest.json", STAMP)
NEXT = ".next"


def names(release):
    held = [n for n in sorted(manifest.OUTPUTS) if n not in LAST and os.path.isfile(os.path.join(release, n))]
    return held + [n for n in LAST if os.path.isfile(os.path.join(release, n))]


def place(release, target):
    """Copies the outputs of `release` into `target`; returns the names placed."""
    os.makedirs(target, exist_ok=True)
    staging = os.path.join(target, NEXT)
    shutil.rmtree(staging, ignore_errors=True)
    os.makedirs(staging)
    order = names(release)
    if "manifest.json" not in order:
        raise SystemExit("place: %s holds no manifest.json: not a finished release" % release)
    for name in order:
        shutil.copy2(os.path.join(release, name), os.path.join(staging, name))
    if os.path.exists(os.path.join(target, STAMP)):
        os.remove(os.path.join(target, STAMP))
    for name in order:
        os.replace(os.path.join(staging, name), os.path.join(target, name))
    os.rmdir(staging)
    return order


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("release")
    parser.add_argument("target")
    a = parser.parse_args(argv)
    placed = place(a.release, a.target)
    print("place: %d files of %s into %s" % (len(placed), a.release, a.target))
    return 0


if __name__ == "__main__":
    sys.exit(main())
