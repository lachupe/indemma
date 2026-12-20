#!/usr/bin/env python3
"""Refuses a bad hand-over (docs/manual/landing.md). Run it in the worktree before reporting a branch:

    tools/handover_check.sh [--what=TEXT] [--left=TEXT] [--max-behind=N] [--no-fetch]

Fails (exit 1, every failed check named) unless:
  1. no tracked file is modified (the gate record is for a commit, not a dirty tree);
  2. the branch lands on origin/main as it is: at most N commits behind it (N = --max-behind, default 5) or, further behind
     (up to --max-behind-clean, default 60), a trial merge (git merge-tree, nothing written) is clean. A conflict with main
     is refused at any distance, the files named, but for those the landing resolves by script (generated task views,
     the hand layers). So a busy night's main no longer sends every worker back to merge and gate again
     (2026-11-15), and a branch the package would drop is caught here;
  3. `tools/store.sh check` passes;
  4. the Godot import is newer than the merge of main, when that merge changed importable files
     (`./run.sh --headless --import` after the merge);
  5. a gate record exists for HEAD (tools/quick_gate.sh leaves one), from a clean tree, passed, with no red beyond
     main's (new reds fail; reds main has too are named; reds with no stored main result fail: ask the coordinator to record main: tools/remote_gate.sh --record-main);
     a NEEDS BAKE branch's red in a test main does not have yet (its file is on the branch, not on origin/main) is the
     branch's own expected red, named in the line, never "beyond main's" (FIX.728);
  6. every script this branch adds or renames (*.gd, *.gdshader) has its .uid committed (tools/uid_check.py);
  7. this branch holds no file claim (tools/claim.sh --release);
  9. the branch carries no records (docs/tasks, docs/adr, docs/plan, docs/decisions, TODO.md): they live on the records
     branch (tools/records.py, ADR 0400);
  8. one fact, one writer (FIX.800, ADR 0212, tools/facts.py refusals()): the branch changes no side of a registered
     mirror alone (else a commit line `Mirror-checked: <fact id>: <why>`), and patches no `known` copy of an owned fact
     instead of deleting it (else `Duplicate-touched: <fact id>: <reason>`); either refusal names the owner;
 10. every ticket whose record names this branch (stage handed-over, package or baking) is named by a `Fixes:` or `Root:` trailer of
     one of its commits (FIX.1189, tools/land_stages.py untrailed): else the landing would leave it at its stage.
Says, without failing: the other unlanded branches this one contains (they land together or not at all), the checks
that wait for the package's bake (the gate's NEEDS BAKE: tools/quick_gate.sh), and the landing kind with its bake window
(tools/landing_kind.py, FEAT.666).
On success prints the coordinator handover: branch, SHA, gate line, reds
shared with main, what is left.
"""
from __future__ import annotations

import argparse
import json
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from bake.shared.paths import ROOT as REPO_ROOT  # noqa: E402

import gate_results  # noqa: E402
import status_store  # noqa: E402
import uid_check  # noqa: E402

ROOT = Path(REPO_ROOT)
IMPORTABLE = ("assets/", "project.godot")
IMPORTABLE_SUFFIXES = (".import", ".glb", ".gltf", ".png", ".jpg", ".ogg", ".wav", ".ttf", ".fbx", ".obj")


def run(*command: str, root: Path = ROOT) -> subprocess.CompletedProcess:
    return subprocess.run(command, cwd=root, capture_output=True, text=True)


def git(*args: str, root: Path = ROOT) -> str:
    done = run("git", *args, root=root)
    return done.stdout.strip() if done.returncode == 0 else ""


def check_clean(root: Path) -> str | None:
    dirty = git("status", "--porcelain", "--untracked-files=no", root=root)
    return f"tracked files are modified (commit them; the gate record is for a commit): {dirty.splitlines()[0]}" if dirty else None


def scripted(path: str) -> bool:
    """A conflict tools/land_package.sh resolves by itself: the fact registry, the hand layers."""
    try:
        import facts  # noqa: PLC0415  (the registry merges by row, its page is regenerated: FIX.800)
        by_facts = facts.merged_by_script(path)
    except ImportError:
        by_facts = False
    return by_facts or (path.startswith("data/overlays/") and path.endswith("_hand.json"))


def check_records(root: Path) -> str | None:
    """The records live on the records branch (ADR 0400): a branch for main adds or changes none; removing them is allowed."""
    import records  # noqa: PLC0415
    touched = git("diff", "--name-only", "--diff-filter=d", "origin/main...HEAD", "--", *records.LINKS, root=root).split()
    return (f"the branch carries records ({', '.join(touched[:5])}): they live on the records branch; publish them with "
            "tools/records.py commit and drop them from the branch") if touched else None


def check_main_merged(root: Path, max_behind: int, fetch: bool, max_clean: int = 60) -> tuple[str | None, str]:
    """(the fault, a note for the done line)."""
    if fetch:
        run("git", "fetch", "-q", "origin", "main", root=root)
    behind = git("rev-list", "--count", "HEAD..origin/main", root=root)
    if not behind:
        return "no origin/main to compare with", ""
    trial = run("git", "merge-tree", "--write-tree", "--name-only", "--no-messages", "HEAD", "origin/main", root=root)
    import records  # noqa: PLC0415
    absorbed = () if git("ls-tree", "-r", "--name-only", "HEAD", "--", *records.LINKS, root=root) else records.LINKS
    conflicts = [p for p in trial.stdout.splitlines()[1:] if p and not scripted(p)
                 and not p.startswith(tuple(f"{link}/" for link in absorbed)) and p not in absorbed] if trial.returncode == 1 else []
    if trial.returncode not in (0, 1):
        conflicts = ["(git merge-tree failed: " + (trial.stderr.strip().splitlines() or ["?"])[-1] + ")"]
    if conflicts:
        return (f"the branch conflicts with origin/main in {', '.join(conflicts[:8])}: a package would drop it. Merge origin/main, "
                "resolve, `tools/store.sh pull`, `./run.sh --headless --import` and gate again"), ""
    if int(behind) > max_clean:
        return f"origin/main is {behind} commits ahead (limit {max_clean} even for a clean merge): merge it, then `tools/store.sh pull`, `./run.sh --headless --import` and gate again", ""
    if int(behind) > max_behind:
        return None, f"{behind} behind main, merges cleanly"
    return None, ""


def contained(root: Path) -> list[str]:
    """Other branches of origin, not yet on main, that this branch holds whole: it cannot land without them."""
    branch = git("rev-parse", "--abbrev-ref", "HEAD", root=root)
    listed = git("branch", "-r", "--merged", "HEAD", "--no-merged", "origin/main", "--format=%(refname:short)", root=root)
    return sorted(name[len("origin/"):] for name in listed.splitlines()
                  if name.startswith("origin/") and name not in (f"origin/{branch}", "origin/HEAD", "origin/main")
                  and not name.startswith("origin/land/"))


def check_store(root: Path) -> str | None:
    script = root / "tools/store.sh"
    if not script.exists():
        return None
    done = run(str(script), "check", root=root)
    if done.returncode != 0:
        tail = (done.stdout + done.stderr).strip().splitlines()[-1:] or ["no output"]
        return f"tools/store.sh check fails (tools/store.sh pull): {tail[0]}"
    return None


def newest_merge_of_main(root: Path) -> tuple[str, int] | None:
    """The newest commit on HEAD, not on origin/main, with two parents: (sha, commit time)."""
    line = git("log", "--merges", "-1", "--format=%H %ct", "HEAD", "^origin/main", root=root)
    return (line.split()[0], int(line.split()[1])) if line else None


def check_import(root: Path) -> str | None:
    merge = newest_merge_of_main(root)
    if not merge:
        return None
    sha, when = merge
    changed = git("diff", "--name-only", f"{sha}^1", sha, root=root).splitlines()
    if not any(p.startswith(IMPORTABLE) or p.endswith(IMPORTABLE_SUFFIXES) for p in changed):
        return None
    stamps = [root / ".godot" / name for name in ("imported", "global_script_class_cache.cfg")]
    newest = max((p.stat().st_mtime for p in stamps if p.exists()), default=0)
    if newest < when:
        return f"the Godot import is older than the merge {sha[:9]} (it changed importable files): ./run.sh --headless --import"
    return None


def check_gate(root: Path) -> tuple[str | None, dict]:
    head = git("rev-parse", "HEAD", root=root)
    path = gate_results.record_path(head, root)
    if not path.is_file():
        return f"no gate record for HEAD {head[:9]}: run tools/quick_gate.sh on this commit", {}
    record = json.loads(path.read_text())
    ok, reasons = gate_results.accepted(record, handover=True)
    if not ok:
        return f"the gate for HEAD did not pass: {'; '.join(reasons)}", record
    return None, record


def check_uids(root: Path) -> str | None:
    missing = uid_check.untracked_uids(root, uid_check.merge_base(root), committed=True)
    if not missing:
        return None
    return ("new or renamed scripts without their .uid committed (run tools/quick_gate.sh, then): "
            + "; ".join(f"git add {u}" for u in missing[:10]))


def check_claims(root: Path) -> str | None:
    branch = git("rev-parse", "--abbrev-ref", "HEAD", root=root)
    common = Path(git("rev-parse", "--path-format=absolute", "--git-common-dir", root=root))
    claim = common / "claims" / branch.replace("/", "__")
    return f"{branch} still holds file claims: tools/claim.sh --release" if claim.is_file() else None


def check_facts(root: Path) -> str | None:
    if not (root / "docs" / "contracts" / "facts.json").is_file():
        return None
    import facts  # noqa: PLC0415
    base = git("merge-base", "origin/main", "HEAD", root=root)
    found = facts.refusals(facts.load(str(root)), git("diff", "-U0", base, "HEAD", root=root),
                           git("log", "--format=%B", f"{base}..HEAD", root=root), str(root))
    return "; ".join(found) if found else None


def landing_note(root: Path) -> str:
    import datetime
    import landing_kind  # noqa: PLC0415
    branch = git("rev-parse", "--abbrev-ref", "HEAD", root=root)
    one = landing_kind.of_branch(root, git("rev-parse", "HEAD", root=root), branch)
    alone = "; lands alone (R3)" if one["alone"] else ""
    window = f"; bake window {landing_kind.window(datetime.datetime.now(datetime.timezone.utc))['label']}" if one["bake"] else ""
    return f"LANDING: {one['label']}{alone}{window}"


def check_trailers(root: Path) -> str | None:
    if not (root / "tools" / "land_stages.py").is_file():
        return None
    import land_stages  # noqa: PLC0415
    import records  # noqa: PLC0415
    records.fresh(root)
    base = git("merge-base", "origin/main", "HEAD", root=root)
    if not base:
        return None
    missing = land_stages.untrailed(root, base, "HEAD", git("rev-parse", "--abbrev-ref", "HEAD", root=root))
    return land_stages.untrailed_line(missing) if missing else None


def done_line(root: Path, record: dict, what: str, left: str, notes: list[str] | None = None) -> str:
    branch = git("rev-parse", "--abbrev-ref", "HEAD", root=root)
    sha = git("rev-parse", "HEAD", root=root)
    shared = ", ".join(record.get("shared_reds", [])) or "none"
    return (f"PLEASE LAND {branch} @ {sha}{f' ({what})' if what else ''}; gate {record.get('line') or 'passed'}; "
            f"reds shared with main: {shared}.{''.join(f' {note}.' for note in notes or [])} Left: {left or 'nothing'}.")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--what", default="")
    parser.add_argument("--left", default="")
    parser.add_argument("--max-behind", type=int, default=5)
    parser.add_argument("--max-behind-clean", type=int, default=60)
    parser.add_argument("--no-fetch", action="store_true")
    parser.add_argument("--root", default=str(ROOT))
    args = parser.parse_args()
    root = Path(args.root)
    gate_fault, record = check_gate(root)
    main_fault, main_note = check_main_merged(root, args.max_behind, not args.no_fetch, args.max_behind_clean)
    faults = [f for f in (check_clean(root), main_fault, check_store(root), check_import(root), gate_fault, check_uids(root), check_claims(root), check_facts(root), check_records(root), check_trailers(root)) if f]
    if status_store.live(root) and status_store.ready(status_store.store_root()):
        import status_followup
        faults.extend(status_followup.review_holds(status_store.read_events(), status_store.place(root).get("branch")))
    notes = [main_note] if main_note else []
    if record.get("bake_reds") or record.get("needs_bake"):
        waiting = ", ".join(record.get("bake_reds") or []) or "none red"
        notes.append(f"NEEDS BAKE ({record.get('needs_bake') or 'data/world'}); waiting for the package's bake: {waiting}")
    if record.get("own_reds"):
        notes.append(f"the branch's own new test(s), red until the bake (main does not have them yet): {', '.join(record['own_reds'])}")
    try:
        notes.append(landing_note(root))
    except Exception as error:
        notes.append(f"LANDING: unknown ({error})")
    inside = contained(root)
    if inside:
        notes.append(f"CONTAINS {', '.join(inside)}: they land in the same package, or this branch not at all")
        print(f"handover_check: NOTE: this branch contains {', '.join(inside)} (unlanded): say so in the hand-over; merging one "
              "branch into another ties their landings together")
    status_store.append("handover", {**status_store.place(root), "result": "refused" if faults else "ok", "faults": len(faults)},
                        root=root)
    if faults:
        for fault in faults:
            print(f"handover_check: FAIL: {fault}")
        print(f"handover_check: REFUSED: {len(faults)} problem(s); fix them and run it again")
        return 1
    print("handover_check: ok. Push and verify the remote SHA before sending to the coordinator.")
    print(done_line(root, record, args.what, args.left, notes))
    return 0


if __name__ == "__main__":
    sys.exit(main())
