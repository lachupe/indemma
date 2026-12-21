# 0517 — A package is one record and one code, probed before its bake, resumed where it stopped
Status: accepted
Date: merged 2026-12-21; decisions 2026-12-04 to 2026-12-17   Decided by: the user (via the coordinator), on the adviser's review (0241) and design (0273)
Tags: landing, bake, process, tooling   Tickets: FIX.875, FIX.876, FIX.877, FEAT.517, FIX.1074

## Evidence
> Every step is SINGLE, every step is RESUMABLE (...) This is a MUST (2026-12-11, 0323)
> We have code in bake folder and shared folder. Any change to THIS code shall bake. (2026-12-06, 0273)
> a small map edit costs a small bake (0273)
> it is NOT HAPPENING IN TWO PLACES (0273, 0323)
> Steps start clean from clean inputs (0273, 0323)

## Context
One package took seven runs because old code ran over the merged tree, a reader deleted the live package's mark, and every
resume repeated finished phases (0323). A failed bake left a half-written `data/world` (0273). Reds that needed no bake to
show were found 13 and 33 minutes into one (0241).

## Decision
**Which code, and what a package is** (from 0323)
- The copy that is started fetches, merges and records the attempt. Once the merge exists, the landing worktree's own
  `tools/land_package.sh` goes on in the same process, so every later step and module is the merged tree's.
- A package is live while the lock on `godot-slots/package.live` is held, whoever asks and from wherever. No reader judges it
  by a pid and none removes it; `godot-slots/package` beside it only names the package. The lock is not handed to the package's command. `--package-status`, `--package-wait`, the
  slot rules, the `tools/job.sh` queue and `tools/package_status.py` all read that lock.

**Does it need a bake** (from 0273)
- `bake/needs.py` alone answers: the bake's manifest against the tree, as the steps a change wakes and why. A change to bake
  code, or in the reach of its Godot steps, always bakes.
- A branch that changes bake code but proves its output unchanged still rides a bake package. `tools/land.sh --defer-bake` is
  not a hand-over path (the user, 2026-12-17: "No, might be expensive. Better hand over and build a bake batch").

**Before the bake: the preflight** (`tools/preflight.sh`, after the found refresh; from 0241)
- `python3 tools/input_guards.py` runs every bake stage's input guard at once. Every module under `bake/` that raises a refusal
  class has a guard in that list (`tests/test_input_guards.py`). The list is a tool, so a new guard stales no bake.
- `tools/preflight.py sides` runs the bake's one side path with the package's code on the shipped world, completed from the
  probe's own copy `<storage>/preflight-sides/<key>/`, written after each verified release (the last two keys). Its line
  names the world it ran on. A rule failure or a crash is a red.
- Where the probe cannot run, the last line and steps.log say `SIDES PROBE NOT RUN (why)`: the bake is unprobed.
- When this code's bake outputs (check-only files aside) or the edge table's schema differ from the kept world's, the probe says
  `sides: LAYOUT CHANGED: the kept world predates X; the side rules run in the bake` and the preflight passes (from 0323).
- Any other false red (new rooms, a frame whose land comes with the package) has one way out, the reason recorded in
  steps.log: the coordinator's `tools/land_package.sh --sides-probe=warn:REASON`. Nothing downgrades a red automatically.

**The bake's place** (from 0273)
- `bake/release.sh` bakes into a scratch folder. `bake/place.py` puts the verified release into `data/world` (or `--out`),
  `manifest.json` and `verified.json` last. Nothing under `data/world` is written while the bake runs.
- There is no second change planner and there are no release keep folders. An unchanged step is kept or replayed from the
  piece store, and a broken bake resumes from its failed step (0346, which replaced "every step runs, no `--from`").

**Resume and waits** (from 0323)
- The phases after the merge (sync, specs, found, preflight, props, bands, land) are each recorded in
  `<storage>/packages/NAME/phases` when done. `--resume` starts at the first one not done.
- When the resume merges new commits, every phase after the merge runs again: a phase already done looks only at the new
  commits, the others at the whole package. Dropping a branch for a gate red clears the record.
- `land.sh --after-package=MIN` waits until MIN minutes from its start have passed, through packages that follow each other,
  leaving the landing queue to them and taking its place again after.

## Why
A red found in the bake costs about 50 minutes; both probes together cost about 90 s (0241). Every tool fault cost a run of
10-40 minutes (0323).

## Consequences
A branch that changes the land itself can still fail only in the bake, and the release verify's other rules are not probed
(0241). 0273 left open that both land stages read the previous release's desolation record; the option it named
(`--desolation-of`) is no longer in `bake/`.

## Replaces
- 0241: carried, except the release keep as a fallback world and the probe through `bake/stale.py --decide` (its remembered,
  unknown and failed answers): both deleted by 0273. Follow-ups FIX.875-877 are ticket work.
- 0273: carried, except "Every step runs in every release", "no `--from=N`" and no kept folders: replaced by 0346. Dropped as
  finished work: the deletions and the one warm trial bake at the end of the bake-floor work.
- 0323: carried whole. Dropped as finished work: the fault list and landing the change between packages. Its follow-up (slot
  charges, slot queue and job queue entries are still cleaned up by pid) is ticket work.

## Sources
ADRs 0241, 0273, 0323, read with 0346; docs/manual/landing.md, "Packages".
