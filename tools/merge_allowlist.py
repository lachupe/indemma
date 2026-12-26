#!/usr/bin/env python3
"""Finishes a merge that conflicts in tests/architecture_allowlist.json and tests/architecture_smoke.gd (AGT.2, FEAT.135;
the landing used to do it with a script outside git).

    tools/merge_allowlist.py        in a repository mid-merge: write the merged files, leave `git add` to the caller

The allowlist is a three-way merge by the index's stages (base :1, ours :2, theirs :3): every kind and file from both sides;
an entry only one side changed takes that side's; changed on both, the lower count (the allowlist only goes down); an entry
one side removed and the other left alone is removed. architecture_smoke.gd keeps both sides of each conflict block (two
branches each add their own kind's block). Exit 0 and prints `merge_allowlist: ...` when the allowlist was merged, 1 when it
could not be (not a JSON object, a side missing), 0 and prints nothing to do when neither file is unmerged."""
import json
import re
import subprocess
import sys

ALLOWLIST = "tests/architecture_allowlist.json"
SMOKE = "tests/architecture_smoke.gd"


def stage_text(stage: int, path: str) -> str | None:
    done = subprocess.run(["git", "show", f":{stage}:{path}"], capture_output=True, text=True)
    return done.stdout if done.returncode == 0 else None


def merge(base, ours, theirs):
    """Three-way merge of two JSON values against their base (`base` may be absent: None)."""
    if isinstance(ours, dict) and isinstance(theirs, dict):
        base = base if isinstance(base, dict) else {}
        out = {}
        for key in dict.fromkeys([*theirs, *ours]):
            if key in ours and key in theirs:
                out[key] = merge(base.get(key), ours[key], theirs[key])
            elif key in theirs:                      # ours lacks it: new in theirs, or ours removed it
                if key in base and base[key] == theirs[key]:
                    continue
                out[key] = theirs[key]
            else:                                    # theirs lacks it
                if key in base and base[key] == ours[key]:
                    continue
                out[key] = ours[key]
        return out
    if ours == theirs:
        return ours
    if ours == base:
        return theirs
    if theirs == base:
        return ours
    if isinstance(ours, (int, float)) and isinstance(theirs, (int, float)):
        return min(ours, theirs)
    return theirs


def unmerged() -> set[str]:
    done = subprocess.run(["git", "diff", "--name-only", "--diff-filter=U"], capture_output=True, text=True)
    return set(done.stdout.split())


def main() -> int:
    conflicted = unmerged()
    if ALLOWLIST in conflicted:
        raw_theirs, raw_ours = stage_text(3, ALLOWLIST), stage_text(2, ALLOWLIST)
        if raw_theirs is None or raw_ours is None:
            print(f"merge_allowlist: {ALLOWLIST} is deleted on one side; resolve it by hand", file=sys.stderr)
            return 1
        raw_base = stage_text(1, ALLOWLIST)
        try:
            merged = merge(json.loads(raw_base) if raw_base else {}, json.loads(raw_ours), json.loads(raw_theirs))
        except ValueError as error:
            print(f"merge_allowlist: {ALLOWLIST} is not JSON on a side ({error})", file=sys.stderr)
            return 1
        indent = "\t" if "\n\t" in raw_theirs else 2
        with open(ALLOWLIST, "w") as out:
            out.write(json.dumps(merged, indent=indent, ensure_ascii=False) + "\n")
        print(f"merge_allowlist: {ALLOWLIST} merged ({len(merged.get('counts', merged))} kinds)")
    if SMOKE in conflicted:
        stages = subprocess.check_output(
            ["git", "ls-files", "--unmerged", "--format=%(stage) %(objectmode)", "--", SMOKE], text=True
        )
        modes = dict(line.split() for line in stages.splitlines())
        if any(modes.get(stage) not in ("100644", "100755") for stage in ("2", "3")):
            print(f"merge_allowlist: {SMOKE} needs a regular file on both sides; resolve it by hand", file=sys.stderr)
            return 1
        text = open(SMOKE).read()
        text, blocks = re.subn(r"<<<<<<< [^\n]*\n(.*?)=======\n(.*?)>>>>>>> [^\n]*\n", lambda m: m.group(1) + m.group(2), text, flags=re.S)
        if not blocks or "\0" in text or "<<<<<<<" in text:
            print(f"merge_allowlist: {SMOKE} has no resolvable text conflict blocks; resolve it by hand", file=sys.stderr)
            return 1
        open(SMOKE, "w").write(text)
        print(f"merge_allowlist: {SMOKE} kept both sides")
    if not conflicted & {ALLOWLIST, SMOKE}:
        print("merge_allowlist: neither file is unmerged; nothing to do")
    return 0


if __name__ == "__main__":
    sys.exit(main())
