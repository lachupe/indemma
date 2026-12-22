"""The verify (release step 10): a bake folder read back as the client will, check by check (verify_fine(), then pieces_on_support()).
It calls the bake's readers; no step of the bake imports it (tests/test_step_code.py). Each check's verdict is a piece of the store
(Verdicts), reused where the recorded calculation and every file it read are unchanged.

    python3 -m bake.tools.verify DIR [--layout-exported] [--stage=land|release] [--out OUT]
    python3 -m bake.tools.verify DIR --stage=release --absent NAME... [--unwritten KIND...]

The release judges in two steps: 7y (--stage=land) every check whose files steps 5 to 7c have finished, so that a bad land stops the bake before
the side pieces, the cave shell and the far levels; 10 (--stage=release) the rest, with 7y's verdicts read back. Without --stage every check runs.
--absent is a look-ahead's after a crash (bake/look_ahead.py): the files of DIR, and the piece kinds (--unwritten), that a crashed step never
made. A check that asks for one of them is named and not judged; no verdict is kept and nothing is stamped.

Exit 0 when every check holds, 1 when one fails. With --out, a pass stamps DIR as verified into OUT/verified.json (tools/store_check.py
verified, its own process: the stamp's writer is no code of the verify)."""
from __future__ import annotations

import os
import sys

from bake.shared import fault
from bake.shared.common import PROJECT, log
from bake.verification.checks import (
    LAND, MOUTHS_HAND_MOST, RELEASE, STAGES, Verdicts, _plain, asked_present, checked, count_bands, gem_rim_faults, guarantee_faults,
    house_pad_faults, mouth_rims, mouths_excepted, pieces_on_support,
    reads, refused_statements, statement_faults, under_bed, verify_fine,
    verify_house_pads, verify_mouth_land, verify_planes_tiles, wayin_unrecorded,
)


def verify(folder, exported=False, stage=None):
    """The checks of `stage` (None: every one) on `folder`, their verdicts kept in the store; True when all hold."""
    passed, reused, ran = checked(folder, exported, (stage,) if stage else STAGES, (LAND,) if stage == RELEASE else ())
    log("  verify: %d checks' verdicts reused (every file they read unchanged), %d ran: %s" % (len(reused), len(ran), ran))
    return passed


def main(argv=None):
    import argparse
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("folder", metavar="DIR", help="the bake folder to check")
    parser.add_argument("--layout-exported", action="store_true",
                        help="the bake has just exported DIR's layout.var from the store (bake/release.sh): a folder that is not that export fails")
    parser.add_argument("--stage", choices=STAGES, default=None, help="land: release step 7y's checks; release: step 10's, with 7y's verdicts read back")
    parser.add_argument("--absent", nargs="+", default=(), metavar="NAME", help="files of DIR no step made: with --stage=release, the checks that need none of them")
    parser.add_argument("--unwritten", nargs="*", default=(), metavar="KIND", help="with --absent: the piece kinds no step wrote")
    parser.add_argument("--out", default=None, metavar="OUT", help="release step 10: when every check holds, OUT/verified.json stamps DIR's world")
    args = parser.parse_args(argv)
    if args.stage == LAND and args.out:
        parser.error("--stage=land stamps nothing: the stamp is of the whole world")
    if args.absent and (args.stage != RELEASE or args.out):
        parser.error("--absent goes with --stage=release and stamps nothing")
    if args.unwritten and not args.absent:
        parser.error("--unwritten goes with --absent")
    if args.absent:
        return 0 if asked_present(args.folder, args.absent, args.unwritten, args.layout_exported) else 1
    if not verify(args.folder, args.layout_exported, args.stage):
        return 0 if args.stage == LAND and fault.tell("the verify of the land: its FAIL lines") else 1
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
