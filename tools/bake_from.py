#!/usr/bin/env python3
"""The topic landing's bake (the user, 2026-11-18: "run only them, in one branch ... bake like once"): tools/land.sh --bake-from=OUT
lands a branch on the release outputs of the preview bake it was checked with (tools/preview_bake.sh --steps=land, then --verify on
the same OUT), instead of baking again after the merge.

    python3 tools/bake_from.py check OUT --tip=SHA [--map=MAP]   may OUT's bake stand for this landing? exit 0 yes, 5 no (each reason said)
    python3 tools/bake_from.py adopt OUT [--world=data/world]    copy OUT's outputs (its manifest's) and manifest.json into the world
                                                                folder; every output's sum held against the manifest after the copy
    python3 tools/bake_from.py readings-sides [--map=MAP]        data/overlays/readings_sides.json built again on data/world's land: the
                                                                last step of a bake into data/world (world_bake.py rebuild_readings_sides(),
                                                                the same function), which a bake into OUT leaves out

check runs in the landing worktree on the merge result. OUT stands for the release only when ALL hold:
  1. OUT/preview.stamp is a full land bake (`steps=land`) made at the branch tip being landed (--tip), on a clean tracked tree
     (`tracked=`, the sum of `git diff HEAD` at the bake: the sum of nothing);
  2. OUT/preview.verified says tools/preview_bake.sh --verify passed on that same bake (its head and `built` are the stamp's) and ran
     world_bake.py --verify on its land;
  3. the tip is merged into HEAD, and OUT's manifest is FRESH against the tree here (bake/stale.py, the map held too): the merge with
     origin/main (and anything a package added: found.json refreshed, hand specs applied) moved no bake input, code or knob.
Anything else: tools/land.sh exits 5, nothing pushed, and the coordinator lands with --bake instead.

adopt writes each file by a temporary file and a rename (a link in the world folder is replaced, never written through). It also
copies the readings' facts the trial made (reading_facts.json, in its trial keep) where release.sh step 2 writes them, when the keep
still holds them. What follows it in tools/land.sh is the --bake route's own tail: bake/release.sh --from=10 (the verify, the store
push), the props layer when stale, one commit, the freshness check.
"""
from __future__ import annotations

import argparse
import json
import os
import shutil
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
PROJECT = os.path.dirname(HERE)
if PROJECT not in sys.path:
    sys.path.insert(0, PROJECT)

from bake import manifest, stale  # noqa: E402

STAMP = "preview.stamp"
VERIFIED = "preview.verified"
EMPTY = "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"   # sha256 of nothing: no tracked change at the bake


def read_fields(path):
    """KEY=VALUE lines of a stamp file as a dict, or None when the file is not there."""
    if not os.path.isfile(path):
        return None
    fields = {}
    with open(path, encoding="utf-8") as handle:
        for line in handle:
            key, sep, value = line.rstrip("\n").partition("=")
            if sep and key not in fields:
                fields[key] = value
    return fields


def git_merged(tip, cwd=None):
    """Whether commit `tip` is in HEAD's history here."""
    return subprocess.run(["git", "merge-base", "--is-ancestor", tip, "HEAD"], cwd=cwd or PROJECT, capture_output=True).returncode == 0


def git_descends(head, tip, cwd=None):
    """Whether the baked commit `head` is in the history of `tip` (the tip is the bake's commit or a later one on it)."""
    return subprocess.run(["git", "merge-base", "--is-ancestor", head, tip], cwd=cwd or PROJECT, capture_output=True).returncode == 0


def refusals(out, tip, map_path=None, status=stale.status, merged=git_merged, descends=git_descends):
    """Why OUT's bake may not stand for the landing of `tip` (an empty list: it may). `status` is bake/stale.py's answer for a bake
    folder (status(folder, arguments)); `merged(tip)` says whether the tip is in HEAD; `descends(head, tip)` whether the baked
    commit is in the tip's history. Commits after the bake (a test fixed after the look) are judged by the freshness check below:
    they may change no bake input."""
    said = []
    stamp = read_fields(os.path.join(out, STAMP))
    if stamp is None:
        return ["no %s in %s: bake there first (tools/preview_bake.sh --steps=land --out=%s)" % (STAMP, out, out)]
    head = stamp.get("head", "")
    if "land" not in stamp.get("steps", "").split(","):
        said.append("the preview was not a full land bake (steps=%s): tools/preview_bake.sh --steps=land" % (stamp.get("steps") or "?"))
    if head != tip and not (head and descends(head, tip)):
        said.append("the preview was baked at %s, which is not in the history of the branch tip being landed %s: bake again at the tip" % (
            head[:9] or "?", tip[:9]))
    if "tracked" not in stamp:
        said.append("the stamp records no tracked diff (a preview older than --bake-from): bake again")
    elif stamp["tracked"] != EMPTY:
        said.append("the preview was baked with uncommitted tracked changes (the stamp's tracked hash): commit them and bake again")
    verified = read_fields(os.path.join(out, VERIFIED))
    if verified is None:
        said.append("no %s: run tools/preview_bake.sh --verify --out=%s on this bake first" % (VERIFIED, out))
    elif verified.get("head") != head or verified.get("built") != stamp.get("built"):
        said.append("%s is of another bake (head %s, built %s; the stamp: %s, %s): run --verify again" % (
            VERIFIED, verified.get("head", "?")[:9], verified.get("built", "?"), head[:9], stamp.get("built", "?")))
    elif verified.get("world_verify") != "yes":
        said.append("the verify did not run world_bake.py --verify on a land bake there")
    if tip and not merged(tip):
        said.append("the tip %s is not in HEAD: it is not what is being landed" % tip[:9])
    result = status(out, {"map": map_path} if map_path else None)
    if result.get("key") is None:
        said.append("no manifest.json in %s" % out)
    elif not result.get("fresh"):
        hint = ""
        if "data/overlays/found.json" in (result.get("inputs") or []):
            hint = " (found.json differs: the preview refreshed it for a hand edit; land with land_package.sh, which refreshes it, or with --bake)"
        said.append("a bake input moved since the preview (the merge with main, or the package's own steps): %s%s" % (result.get("reason"), hint))
    return said


def put(source, target):
    """Copy `source` to `target` through a temporary file and a rename: a link at `target` is replaced, never written through."""
    if os.path.exists(target) and os.path.realpath(source) == os.path.realpath(target):
        return False
    part = "%s.%d.part" % (target, os.getpid())
    shutil.copyfile(source, part)
    shutil.copystat(source, part)
    os.replace(part, target)
    return True


def adopt(out, world, say=print, trials=None):
    """OUT's outputs (manifest.json's `outputs`) and manifest.json into `world`; the outputs then held by sum. Returns the problems."""
    record = stale.load(out)
    if record is None:
        return ["no manifest.json in %s" % out]
    missing = sorted(name for name in record["outputs"] if not os.path.isfile(os.path.join(out, name)))
    if missing:
        return ["%s lacks outputs its manifest names: %s" % (out, ", ".join(missing))]
    off = manifest.outputs_off(out, record["outputs"])
    if off:
        return ["%s does not hold its outputs as its manifest says: %s" % (out, ", ".join(off))]
    os.makedirs(world, exist_ok=True)
    copied = sum(put(os.path.join(out, name), os.path.join(world, name)) for name in sorted(record["outputs"]))
    put(os.path.join(out, "manifest.json"), os.path.join(world, "manifest.json"))
    off = manifest.outputs_off(world, record["outputs"])
    if off:
        return ["after the copy %s does not hold the outputs as the manifest says: %s" % (world, ", ".join(off))]
    say("bake_from: %d outputs and manifest.json from %s into %s (key %s)" % (copied, out, world, (record.get("key") or "?")[:12]))
    keep = stale.keep_for(record.get("key"), trials or stale.trials_root())
    facts = os.path.join(keep, "reading_facts.json") if keep else None
    if facts and os.path.isfile(facts):
        put(facts, os.path.join(world, "reading_facts.json"))
        say("bake_from: reading_facts.json from the trial keep %s" % keep)
    else:
        say("bake_from: no trial keep holds this bake's reading_facts.json; %s keeps its own" % world)
    return []


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    sub = parser.add_subparsers(dest="command", required=True)
    check = sub.add_parser("check", help="may OUT's bake stand for this landing")
    check.add_argument("out")
    check.add_argument("--tip", required=True, help="the branch tip being landed")
    check.add_argument("--map", default=None, help="the map the release bakes from (held against OUT's manifest)")
    take = sub.add_parser("adopt", help="OUT's outputs and manifest into the world folder")
    take.add_argument("out")
    take.add_argument("--world", default=os.path.join(PROJECT, "data", "world"))
    sides = sub.add_parser("readings-sides", help="readings_sides.json again on data/world's land")
    sides.add_argument("--map", default=None)
    args = parser.parse_args(argv)
    if args.command == "readings-sides":
        import world_bake     # tools/, beside this file: the release's own writer, not a copy of it
        world_bake.rebuild_readings_sides(args.map or world_bake.default_map())
        return 0
    out = os.path.realpath(args.out)
    if args.command == "check":
        tip = subprocess.run(["git", "rev-parse", "--verify", "-q", args.tip + "^{commit}"], capture_output=True, text=True).stdout.strip()
        said = refusals(out, tip or args.tip, args.map)
        for line in said:
            print("bake_from: refused: " + line, file=sys.stderr)
        if not said:
            print("bake_from: %s stands for the release: land bake at %s, verified, fresh against the merge result" % (out, tip[:9]))
        return 5 if said else 0
    problems = adopt(out, args.world)
    for line in problems:
        print("bake_from: " + line, file=sys.stderr)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
