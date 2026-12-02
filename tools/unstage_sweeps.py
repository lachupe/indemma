#!/usr/bin/env python3
"""FIX.791 step 4, once: the records at a landed stage (shots, live, user) without a landing's evidence go back to the pool.

    python3 tools/unstage_sweeps.py [--dry-run]

On 2026-12-02, 301 active records sat at shots, live or user and none carried evidence a tool wrote (no `Fixes:` trailer
existed; not one `branch` field named an ancestor of main): three sweeps and the old id-in-a-message landing rule had put
them there. The coordinator's decision, 2026-12-02, under the user's rule that only verified tickets reach the page:
- a record at `user` that a verifier passed by pictures ("verified by shots") keeps `user` with `verified_before:
  "2026-12-02"` (task_index.VERIFIED_BEFORE; the user judges it anyway);
- a record with `landed:` or `proven:` (tools/verify_tickets.py prove) stays as it is;
- every other one: the stage is cleared, needs-verification becomes open, and a section `## Unstaged 2026-12-02 (FIX.791)`
  keeps the old stage, note and branch; a `live` record's note is its live check, kept as still to do; a record the old
  landing rule staged ("landed DATE; next: ...") is marked a first candidate for the fingerprint check (step 4's next part).
Run `verify_tickets.py prove` for the tickets that are no map edit and name their tests BEFORE this, so they keep `user`.
Prints one line per changed record. Running it twice changes nothing the second time.
"""
from __future__ import annotations

import argparse
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import task_index  # noqa: E402

DAY = task_index.VERIFIED_BEFORE
OLD_LANDING = "landed 20"     # tools/land_stages.py's note before FIX.791: "landed DATE; next: tools/verify_tickets.py ..."


def section(row: dict) -> str:
    note = " ".join(str(row.get("stage_note", "")).split()) or "(none)"
    lines = [f"\n## Unstaged {DAY} (FIX.791)\n",
             f"It sat at stage `{row['stage']}` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test "
             "proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).\n",
             f"- the stage note was: {note}"]
    if row.get("branch"):
        lines.append(f"- the branch field was: {row['branch']}")
    if row["stage"] == "live":
        lines.append(f"- its live check is still to do: {note}")
    if note.startswith(OLD_LANDING):
        lines.append("- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint "
                     "check against the bake of its filing day (FIX.791 step 4)")
    return "\n".join(lines) + "\n"


def unstage(root: Path = task_index.ROOT, dry: bool = False) -> list[str]:
    changes = []
    for row in task_index.load(root):
        if row["status"] in task_index.FINAL or row.get("stage") not in task_index.LANDED_STAGES:
            continue
        if row.get("stage") == "user" and row.get("verified_before") == DAY:
            continue
        if task_index.landed_problem(root, row) is None:
            continue
        if row["stage"] == "user" and str(row.get("stage_note", "")).startswith("verified by shots"):
            changes.append(f"{row['id']}: keeps user, verified_before {DAY}")
            if not dry:
                task_index.set_field(root, row, "verified_before", DAY)
            continue
        changes.append(f"{row['id']}: unstaged from {row['stage']}")
        if dry:
            continue
        text = section(row)
        task_index.set_stage(root, row, "none")
        current = next(r for r in task_index.load(root) if r["id"] == row["id"])
        if current["status"] == "needs-verification":
            task_index.set_status(root, current, "open")
        with (root / row["path"]).open("a") as file:
            file.write(text)
    if changes and not dry:
        task_index.write_indexes(task_index.load(root), root, todo=task_index.on_main(root))
    return changes


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--root", default=str(task_index.ROOT), help=argparse.SUPPRESS)
    args = parser.parse_args(argv)
    changes = unstage(Path(args.root), args.dry_run)
    print("\n".join(changes) if changes else "Nothing to unstage.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
