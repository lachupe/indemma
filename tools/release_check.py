#!/usr/bin/env python3
"""tools/release_check.py --base=REF (FIX.2439): a landing that carries a bake or changes data/release/ must have run the release
closure check (tests/test_release_closure.py) and passed it; where the check skips itself, the landing is refused."""
import argparse
import os
import subprocess
import sys
import unittest

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared import paths as store_paths  # noqa: E402

ROOT = store_paths.ROOT
CHECK = "tests.test_release_closure"


def needs_check(paths):
    return any(p.startswith("data/release/") or (p.startswith("data/world/") and p != "data/world/bake_pending.json") for p in paths)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--base", required=True)
    args = parser.parse_args()
    diff = subprocess.run(["git", "-C", ROOT, "diff", "--name-only", "--no-renames", args.base + "...HEAD"],
                          capture_output=True, text=True, check=True)
    if not needs_check(diff.stdout.splitlines()):
        return 0
    result = unittest.TextTestRunner(stream=sys.stderr).run(unittest.defaultTestLoader.loadTestsFromName(CHECK))
    if result.testsRun and result.wasSuccessful() and not result.skipped:
        return 0
    skipped = result.wasSuccessful()
    print("release_check: REFUSED: this landing carries a bake or changes data/release/, and the release closure check %s.\n"
          "release_check: in this checkout run: tools/store.sh pull && python3 -m unittest -v %s\n"
          "release_check: it must say OK with nothing skipped; then run the landing again" % (
              "did not run (%s)" % "; ".join(why for _test, why in result.skipped) if skipped else "failed (above)", CHECK),
          file=sys.stderr)
    return 5 if skipped else 1


if __name__ == "__main__":
    sys.exit(main())
