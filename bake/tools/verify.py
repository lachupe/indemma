"""The verify (release step 10): a bake folder read back as the client will, check by check (verify_fine(), then pieces_on_support()).
It calls the bake's readers; no step of the bake imports it (tests/test_step_code.py). Each check's verdict is a piece of the store
(Verdicts), reused where the check's code (manifest.TOOL_CODE "verify") and every file it read are unchanged.

    python3 -m bake.tools.verify DIR [--ledges] [--layout-exported] [--out OUT]

Exit 0 when every check holds, 1 when one fails. With --out, a pass stamps DIR as verified into OUT/verified.json (tools/store_check.py
verified, its own process: the stamp's writer is no code of the verify)."""
from __future__ import annotations

import os
import sys

from bake.shared.common import PROJECT, log
from bake.verification.checks import (
    EDGE_TOPOLOGY, MOUTHS_HAND_MOST, Verdicts, _plain, count_bands, gem_rim_faults, guarantee_faults,
    house_pad_faults, ledge_faults, ledges_code, mouth_rims, mouths_excepted, pieces_on_support,
    planned_courses, reads, refused_statements, statement_faults, under_bed, verify_fine,
    verify_house_pads, verify_mouth_land, verify_planes_tiles, wayin_unrecorded,
)


def verify(folder, ledges=False, exported=False):
    """Every check on `folder` (verify_fine(), pieces_on_support()), their verdicts kept in the store; True when all hold."""
    pieces = Verdicts()
    rows = verify_fine(folder, ledges, pieces=pieces, exported=exported)
    pieces.run("support", lambda: rows.append(pieces_on_support(folder)), rows)
    pieces.done()
    log("  verify: %d checks' verdicts reused (every file they read unchanged), %d ran: %s" % (len(pieces.reused), len(pieces.ran), pieces.ran))
    return all(row["ok"] for row in rows)


def main(argv=None):
    import argparse
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("folder", metavar="DIR", help="the bake folder to check")
    parser.add_argument("--ledges", action="store_true", help="hold the ledges shipped against the ledge_course pieces of the bake's store too (release step 6w's)")
    parser.add_argument("--layout-exported", action="store_true",
                        help="the bake has just exported DIR's layout.var from the store (bake/release.sh): a folder that is not that export fails")
    parser.add_argument("--out", default=None, metavar="OUT", help="release step 10: when every check holds, OUT/verified.json stamps DIR's world")
    args = parser.parse_args(argv)
    if not verify(args.folder, args.ledges, args.layout_exported):
        return 1
    if args.out:
        import subprocess
        from bake.shared import step_record
        subprocess.run(step_record.command("store_check", "verified", args.folder, "--out", args.out), check=True, cwd=PROJECT)
    return 0


if __name__ == "__main__":
    if os.environ.get("PYTHONHASHSEED") != "0" or "OMP_NUM_THREADS" not in os.environ:
        os.environ["PYTHONHASHSEED"] = "0"
        os.environ.setdefault("OMP_NUM_THREADS", "1")
        os.execv(sys.executable, [sys.executable] + sys.orig_argv[1:])
    try:
        sys.exit(main())
    finally:
        sys.stdout.flush()
