---
id: "PERF.93"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
landed: "ab896ab86059 2026-12-10"
closed: "2026-12-16"
---

# PERF.93 — A failed release bake resumes at its failed step
## Goal and scope

The user, verbatim: "when bake fails, are you resuming from exactly the same step, whenever possible?"; "manual resume, where you
analyse the failure and go and fix the bake manually to continue"; on 12-09, a MUST: "Every step is SINGLE, every step is RESUMABLE".

A failed `bake/release.sh --run` keeps its work folder and `bake/release.sh --run --resume=DIR [--from=TAG]` continues it at the failed
step (or an earlier one), never from the top, unless a code or input change makes that unsafe. Owned paths: bake/release.sh,
bake/release_resume.py (bake_failed, the kept-runs folder), bake/recipe.py (RELEASE_STEPS), tools/land.sh and tools/land_package.sh (the
pass-through), tests/test_bake_recipe.py. Linked: PERF.79 (the piece-store replay, whose code keys span whole graphs, so it does not
save a failed release's finished steps) and PERF.91 (per-step code folders and per-piece keys: makes this ticket's file-level
refusal exact). Docs: docs/current/bake-pipeline.md "Resume of a failed bake", docs/manual/landing.md "Resume".

Fact and owner: none (the bake's run mechanics, no map fact).

## Acceptance

- A failed run moves its work folder to `<scratch>/bake-failed/<when>-<target>/` (release_resume.bake_failed()) with failed.json: the failed
  step's tag and title, the commit, the argv, the steps done and left out, the sha256 of every code file of every step and of the
  inputs (data/ but data/world, and the map). It never places or pushes. A run that ends well removes its folder. Kept runs go after
  three days, beyond the newest three.
- Every step has one tag (bake/recipe.py RELEASE_STEPS, in run order, with the code its command runs); `--resume=DIR` skips the steps
  before the failed one (`--from=TAG` an earlier one) and runs the rest, the verify, the place and the push. A second failure
  updates failed.json in place.
- A resume is refused (exit 4), naming the earliest step to start from, when a code file of a step before its start changed or an
  input changed (the first step); a file changed only in later steps is fine.
- `land.sh --bake --bake-resume=DIR [--bake-from=TAG] [--bake-record=FILE]` passes it on; `land_package.sh` records the kept run in
  `<storage>/packages/NAME/bake-kept` and `--resume NAME [--bake-from=TAG]` continues it; a plain package start never resumes.
- release.sh has one cleanup path (one EXIT trap, `finish`).

## Validation

tests/test_bake_recipe.py (stub-project runs of the real release.sh: a failing step keeps its folder and failed.json; --resume skips
the steps before; a changed early file refuses naming its step; a changed later file is allowed; a changed input refuses naming the
first step; success removes the folder; no place or push from a failed run; one cleanup path), tests/test_landing.py (the
pass-through). tools/quick_gate.sh plain; tools/handover_check.sh. No bake run by the branch; the first real resume is the first
failed package bake after it lands.

## Decisions and evidence

- The kept folder sits under the scratch (not <storage>/bake-failed) so bake/reads.py treats a resumed folder's files as the run's
  own handed files, as it did the original scratch folder; keeping it is a rename.
- The inputs are summed at the failure, not at the start: found pass 1 writes data/overlays during the run.
- The land snapshot path stage 2 reads (step5.log) names the original scratch folder; release.sh rebases it onto the kept folder.
- File level, as asked: the Godot steps' reach holds the autoloads, so a change to a shared client script refuses a resume past the
  first Godot step (3l); PERF.91 makes it per piece.
- No automatic retry on a refusal (the coordinator, 2026-12-10, from the user's "manual resume, where you analyse the failure and go
  and fix the bake manually to continue"): land.sh stops and names the step; a person reruns with --bake-from.
- The kept-runs folder is owned by bake/release_resume.py (release tooling, in no step's code key), not bake/paths.py, which every step imports: the branch needs no bake (the coordinator, 2026-12-10).

## Handoff / resume

Updated: 2026-12-10 Europe
Commit: (branch feat/bake-resume)
Implemented: points 1-7 of the brief (keep, resume, refuse, pass-through, tests, docs, this ticket).
Validation: see the PLEASE LAND line.
Next action: land between packages (no bake); the first failed package bake is the live check of the resume.
Blockers / unverified: a resume on a real kept folder (the stage-2 snapshot context read from a moved folder) is not yet seen live.

## Closure on 2026-12-16

The real resume required by the handoff succeeded. Package queue791215a resumed the failed 20261215-202036-world folder at 6w, carried the earlier land snapshot through World, verified, pushed and landed at 26c9609cd4. See <storage>/packages/queue791215a/land.log. All 31 recipe and 57 landing tests passed on b6427c749a, including failed receipts, repeated failure, no failed push and explicit restart. Current restart semantics follow ADR 0362 and the bake pipeline manual. A successful folder moves to bake-kept for reuse. This does not prove a clean versus unchanged replay.
