"""The verify (the steps of bake/verification/checks.py STAGES): a bake folder read back as the client will, check by check (verify_fine()).
It calls the bake's readers; no step of the bake imports it (tests/test_step_code.py). Each check's verdict is a piece of the store
(Verdicts), reused where the recorded calculation and every file it read are unchanged.

    python3 -m bake.tools.verify DIR [--layout-exported] [--stage=STAGE] [--out OUT]
    python3 -m bake.tools.verify DIR --stage=STAGE --absent [NAME...] [--unwritten KIND...]

The release judges in six steps, each behind the last writer of what its checks read, so that a fault stops the bake there: 3y (rooms) after the
edges and the rooms, 7y (land), 7sy (sides), 7ky (caves), 8y (pieces: the ways, the hand receipts, the layout) before the first Godot step, and
10 (release) the far levels and the manifest, with the verdicts of all the others read back. Without --stage every check runs.
--absent is a look-ahead's after a crash (bake/look_ahead.py): the files of DIR, and the piece kinds (--unwritten), that a crashed step never
made. A check of STAGE that asks for one of them is named and not judged; no verdict is kept or read back and nothing is stamped.

Exit 0 when every check holds, 1 when one fails, 3 (--absent) when none could be judged. With --out, a pass stamps DIR as
verified into OUT/verified.json (tools/store_check.py verified, its own process: the stamp's writer is no code of the verify)."""
from __future__ import annotations

import os
import sys

from bake.shared import fault
from bake.shared.common import PROJECT, log
from bake.verification.checks import (
    MOUTHS_HAND_MOST, RELEASE, STAGES, Verdicts, _plain, asked_present, checked, count_bands, gem_rim_faults, guarantee_faults,
    house_pad_faults, mouth_rims, mouths_excepted, pieces_on_support,
    reads, refused_statements, statement_faults, under_bed, verify_fine,
    verify_house_pads, verify_mouth_land, verify_planes_tiles, wayin_unrecorded,
)


def verify(folder, exported=False, stage=None):
    """The checks of `stage` (None: every one) on `folder`, their verdicts kept in the store; True when all hold."""
    judged = tuple(name for name in STAGES if name != RELEASE) if stage == RELEASE else ()
    passed, reused, ran = checked(folder, exported, (stage,) if stage else tuple(STAGES), judged)
    log("  verify: %d checks' verdicts reused (every file they read unchanged), %d ran: %s" % (len(reused), len(ran), ran))
    return passed


def main(argv=None):
    import argparse
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("folder", metavar="DIR", help="the bake folder to check")
    parser.add_argument("--layout-exported", action="store_true",
                        help="the bake has just exported DIR's layout.var from the store (bake/release.sh): a folder that is not that export fails")
    parser.add_argument("--stage", choices=tuple(STAGES), default=None,
                        help="the checks of one step (%s); release reads the verdicts of the others back" % ", ".join("%s %s" % (name, row.tag) for name, row in STAGES.items()))
    parser.add_argument("--absent", nargs="*", default=None, metavar="NAME", help="files of DIR no step made: the checks of --stage that need none of them")
    parser.add_argument("--unwritten", nargs="*", default=(), metavar="KIND", help="with --absent: the piece kinds no step wrote")
    parser.add_argument("--out", default=None, metavar="OUT", help="release step 10: when every check holds, OUT/verified.json stamps DIR's world")
    args = parser.parse_args(argv)
    if args.stage not in (None, RELEASE) and args.out:
        parser.error("--stage=%s stamps nothing: the stamp is of the whole world" % args.stage)
    if args.absent is not None and (args.stage is None or args.out):
        parser.error("--absent goes with a --stage and stamps nothing")
    if args.unwritten and args.absent is None:
        parser.error("--unwritten goes with --absent")
    if args.absent is not None:
        held = asked_present(args.folder, args.absent, args.unwritten, args.layout_exported, args.stage)
        return fault.NONE_JUDGED if held is None else 0 if held else 1
    if not verify(args.folder, args.layout_exported, args.stage):
        return 0 if args.stage not in (None, RELEASE) and fault.tell("the %s verify: its FAIL lines" % args.stage) else 1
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
